import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/voice_input_helper.dart';

/// Drop-in [TextField] with a microphone suffix for speech input.
class VoiceTextField extends StatelessWidget {
  final TextEditingController? controller;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextAlign textAlign;
  final TextDirection? textDirection;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final bool enableVoiceInput;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final TextCapitalization textCapitalization;

  const VoiceTextField({
    super.key,
    this.controller,
    this.decoration,
    this.keyboardType,
    this.textInputAction,
    this.textAlign = TextAlign.start,
    this.textDirection,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.enableVoiceInput = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.focusNode,
    this.onChanged,
    this.onEditingComplete,
    this.onSubmitted,
    this.inputFormatters,
    this.style,
    this.textCapitalization = TextCapitalization.sentences,
  });

  @override
  Widget build(BuildContext context) {
    final baseDecoration = decoration ?? const InputDecoration();
    final effectiveDecoration = enableVoiceInput && controller != null && enabled
        ? VoiceInputHelper.enrichDecoration(
            baseDecoration,
            context: context,
            controller: controller!,
            keyboardType: keyboardType,
            onChanged: onChanged,
            enabled: !readOnly,
          )
        : baseDecoration;

    return TextField(
      controller: controller,
      decoration: effectiveDecoration,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textAlign: textAlign,
      textDirection: textDirection,
      obscureText: obscureText,
      readOnly: readOnly,
      enabled: enabled,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      focusNode: focusNode,
      onChanged: onChanged,
      onEditingComplete: onEditingComplete,
      onSubmitted: onSubmitted,
      inputFormatters: inputFormatters,
      style: style,
      textCapitalization: textCapitalization,
    );
  }
}
