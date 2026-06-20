import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'firebase_bootstrap.dart';

class OtpSendResult {
  final String verificationId;
  final int? resendToken;
  final bool usedDemoMode;

  const OtpSendResult({
    required this.verificationId,
    this.resendToken,
    this.usedDemoMode = false,
  });
}

/// Pakistan phone OTP via Firebase Auth (with debug demo fallback).
class FirebaseAuthService {
  FirebaseAuthService._();

  static FirebaseAuth? get _auth =>
      FirebaseBootstrap.isReady ? FirebaseAuth.instance : null;

  static bool get isSignedIn => _auth?.currentUser != null;

  static String? get currentUid => _auth?.currentUser?.uid;

  static String? get currentPhone =>
      _auth?.currentUser?.phoneNumber ?? _auth?.currentUser?.uid;

  /// E.164: +923001234567
  static String normalizePakistanPhone(String input) {
    var digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('92') && digits.length >= 12) {
      digits = digits.substring(2);
    }
    if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (digits.length == 10) {
      return '+92$digits';
    }
    if (input.trim().startsWith('+')) {
      return input.trim();
    }
    return '+92$digits';
  }

  static String displayPhone(String e164) {
    final digits = e164.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 10) {
      final local = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      return local;
    }
    return e164;
  }

  static bool isNetworkError(FirebaseAuthException e) {
    final msg = (e.message ?? '').toLowerCase();
    return e.code == 'network-request-failed' ||
        msg.contains('network error') ||
        msg.contains('unreachable host') ||
        msg.contains('unable to resolve host') ||
        msg.contains('timeout');
  }

  /// User-facing message (English + Urdu hint in roman).
  static String friendlyErrorMessage(FirebaseAuthException e) {
    if (isNetworkError(e)) {
      return 'Internet ya Firebase server nahi mil raha. Wi‑Fi/mobile data check karein, phir dubara try karein — ya neeche Demo OTP use karein.';
    }
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Galat phone number. 03XX XXXXXXX (10 digit) likhein.';
      case 'too-many-requests':
        return 'Bahut zyada tries. Thori dair baad dubara koshish karein.';
      case 'quota-exceeded':
        return 'SMS limit khatam. Firebase Console mein test number add karein.';
      case 'firebase-not-ready':
        return 'Firebase start nahi hua. App band karke dubara kholen.';
      case 'captcha-check-failed':
      case 'missing-client-identifier':
        return 'Firebase Android setup incomplete. Sir se SHA-1 fingerprint add karwain.';
      case 'operation-not-allowed':
        return 'HarvestMate login abhi setup mein hai. Neeche "Demo Login" dabayein — code 123456.';
      case 'billing-not-enabled':
        return 'Asli SMS ke liye Firebase billing chahiye. Abhi demo use karein: neeche "Demo Login" → 123456.';
      default:
        if ((e.message ?? '').toLowerCase().contains('billing_not_enabled')) {
          return 'Asli SMS ke liye billing chahiye. Demo login try karein (123456).';
        }
        return e.message ?? e.code;
    }
  }

  static const demoVerificationId = 'demo-verification';

  /// Offline / university demo — OTP screen without SMS.
  static OtpSendResult demoOtpResult() => const OtpSendResult(
        verificationId: demoVerificationId,
        usedDemoMode: true,
      );

  /// Sends SMS OTP. In debug without Firebase, returns demo verification id.
  static Future<OtpSendResult> sendOtp(
    String e164Phone, {
    int? forceResendingToken,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final auth = _auth;
    if (auth == null) {
      if (kDebugMode) {
        return demoOtpResult();
      }
      throw FirebaseAuthException(
        code: 'firebase-not-ready',
        message: 'Firebase is not initialized. Check google-services.json.',
      );
    }

    final completer = Completer<OtpSendResult>();

    await auth.verifyPhoneNumber(
      phoneNumber: e164Phone,
      timeout: timeout,
      forceResendingToken: forceResendingToken,
      verificationCompleted: (credential) async {
        // Auto-retrieval on Android — sign in immediately.
        if (!completer.isCompleted) {
          await auth.signInWithCredential(credential);
          completer.complete(
            const OtpSendResult(verificationId: 'auto-verified'),
          );
        }
      },
      verificationFailed: (e) {
        if (!completer.isCompleted) {
          // Debug: still open OTP screen when phone has no internet to Google.
          if (kDebugMode && isNetworkError(e)) {
            completer.complete(demoOtpResult());
            return;
          }
          completer.completeError(e);
        }
      },
      codeSent: (verificationId, resendToken) {
        if (!completer.isCompleted) {
          completer.complete(
            OtpSendResult(
              verificationId: verificationId,
              resendToken: resendToken,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            OtpSendResult(verificationId: verificationId),
          );
        }
      },
    );

    return completer.future;
  }

  /// Verifies 6-digit SMS code (or demo 123456 in demo mode).
  static Future<UserCredential> verifyOtp({
    required String verificationId,
    required String smsCode,
    bool demoMode = false,
  }) async {
    if (demoMode || verificationId == 'demo-verification') {
      if (smsCode == '123456' || smsCode == '1234') {
        if (_auth != null) {
          try {
            final cred = await _auth!.signInAnonymously();
            return cred;
          } catch (e) {
            // Keep local offline login working if anonymous sign-in fails
          }
        }
        throw FirebaseAuthException(
          code: 'offline-demo',
          message: 'Offline demo login',
        );
      }
      throw FirebaseAuthException(
        code: 'invalid-demo-otp',
        message: 'Demo OTP is 123456',
      );
    }

    if (verificationId == 'auto-verified') {
      if (_auth?.currentUser != null) {
        throw FirebaseAuthException(
          code: 'already-signed-in',
          message: 'Already verified',
        );
      }
    }

    final auth = _auth;
    if (auth == null) {
      throw FirebaseAuthException(
        code: 'firebase-not-ready',
        message: 'Firebase not available',
      );
    }

    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return auth.signInWithCredential(credential);
  }

  static Future<void> signOut() async {
    await _auth?.signOut();
  }
}
