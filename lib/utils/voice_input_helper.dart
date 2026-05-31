import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'l10n_helper.dart';
import 'language_manager.dart';

/// Shared speech-to-text service for the app.
class VoiceInputHelper {
  VoiceInputHelper._();

  static final SpeechToText _speech = SpeechToText();
  static bool _initialized = false;
  static final ValueNotifier<bool> listeningNotifier = ValueNotifier(false);

  static Future<bool> initialize() async {
    if (_initialized) return _speech.isAvailable;
    _initialized = true;
    return _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          listeningNotifier.value = false;
        }
      },
      onError: (_) => listeningNotifier.value = false,
    );
  }

  static String localeId() {
    if (languageNotifier.value == 'ur') return 'ur_PK';
    return 'en_US';
  }

  static String processRecognizedText(String text, TextInputType? keyboardType) {
    if (keyboardType == TextInputType.phone ||
        keyboardType == const TextInputType.numberWithOptions(decimal: true) ||
        keyboardType == TextInputType.number) {
      final digitsOnly = text.replaceAll(RegExp(r'[^0-9.]'), '');
      if (keyboardType == TextInputType.phone) {
        return digitsOnly.replaceAll('.', '');
      }
      return digitsOnly;
    }
    return text.trim();
  }

  static Future<void> startListening({
    required BuildContext context,
    required TextEditingController controller,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) async {
    if (listeningNotifier.value) {
      await _speech.stop();
      listeningNotifier.value = false;
      return;
    }

    final permission = await Permission.microphone.request();
    if (!permission.isGranted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Microphone permission is required for voice input',
                'وائس ان پٹ کے لیے مائیکروفون کی اجازت درکار ہے',
                'Voice input ke liye microphone ki ijazat chahiye',
              ),
            ),
          ),
        );
      }
      return;
    }

    if (!await initialize()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Voice input is not available on this device',
                'اس آلہ پر وائس ان پٹ دستیاب نہیں',
                'Is device par voice input available nahi hai',
              ),
            ),
          ),
        );
      }
      return;
    }

    listeningNotifier.value = true;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            appTr('Listening…', 'سن رہے ہیں…', 'Sun rahe hain…'),
          ),
        ),
      );
    }

    await _speech.listen(
      onResult: (result) {
        final processed = processRecognizedText(
          result.recognizedWords,
          keyboardType,
        );
        if (processed.isEmpty) return;

        controller.text = processed;
        controller.selection = TextSelection.fromPosition(
          TextPosition(offset: controller.text.length),
        );
        onChanged?.call(processed);

        if (result.finalResult) {
          _speech.stop();
          listeningNotifier.value = false;
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: localeId(),
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  static InputDecoration enrichDecoration(
    InputDecoration decoration, {
    required BuildContext context,
    required TextEditingController controller,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    bool enabled = true,
  }) {
    if (!enabled) return decoration;

    return decoration.copyWith(
      suffixIcon: VoiceInputSuffixIcon(
        existingSuffix: decoration.suffixIcon,
        onMicTap: () => startListening(
          context: context,
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Mic button shown inside text fields; keeps any existing suffix icon.
class VoiceInputSuffixIcon extends StatelessWidget {
  final Widget? existingSuffix;
  final VoidCallback onMicTap;

  const VoiceInputSuffixIcon({
    super.key,
    this.existingSuffix,
    required this.onMicTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: VoiceInputHelper.listeningNotifier,
      builder: (context, isListening, _) {
        final mic = IconButton(
          tooltip: appTr('Voice input', 'وائس ان پٹ', 'Voice input'),
          onPressed: onMicTap,
          icon: Icon(
            isListening ? Icons.mic : Icons.mic_none_outlined,
            color: isListening ? Colors.red : null,
          ),
        );

        if (existingSuffix == null) return mic;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            mic,
            existingSuffix!,
          ],
        );
      },
    );
  }
}
