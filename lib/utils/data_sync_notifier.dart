import 'package:flutter/foundation.dart';
import '../services/firestore_sync_service.dart';
import 'auth_session.dart';
import 'phone_session.dart';
import 'l10n_helper.dart';

class DataSyncNotifier extends ChangeNotifier {
  static final DataSyncNotifier _instance = DataSyncNotifier._internal();
  factory DataSyncNotifier() => _instance;
  DataSyncNotifier._internal();

  int _refreshCounter = 0;
  String? _lastUpdatedScreen;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;
  String? _syncError;

  int get refreshCounter => _refreshCounter;
  String? get lastUpdatedScreen => _lastUpdatedScreen;
  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncTime => _lastSyncTime;
  String? get syncError => _syncError;

  void notifyDataChanged({required String screenName}) {
    _refreshCounter++;
    _lastUpdatedScreen = screenName;
    notifyListeners();
    _triggerAutoSync();
  }

  void refreshScreen(String screenName) {
    notifyDataChanged(screenName: screenName);
  }

  Future<void> _triggerAutoSync() async {
    if (_isSyncing) return;
    try {
      final phone = await AuthSession.operatorPhoneKey();
      if (phone.isEmpty) return;

      _isSyncing = true;
      _syncError = null;
      notifyListeners();

      final isDemo = await PhoneSession.isDemoSession();
      if (isDemo) {
        throw StateError(
          appTr(
            'Sync not supported in demo mode',
            'ڈیمو موڈ میں مطابقت پذیری کی اجازت نہیں ہے',
            'Demo mode mein sync support nahi hai',
          ),
        );
      }

      await FirestoreSyncService.syncOperator(phone);
      _lastSyncTime = DateTime.now();
    } catch (e) {
      debugPrint('Auto sync failed: $e');
      if (e is StateError) {
        _syncError = e.message;
      } else {
        _syncError = appTr(
          'Sync failed. Check connection.',
          'مطابقت پذیری ناکام۔ کنکشن چیک کریں۔',
          'Sync fail ho gaya. Connection check karein.',
        );
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> manualSync() async {
    await _triggerAutoSync();
  }
}

final dataSyncNotifier = DataSyncNotifier();
