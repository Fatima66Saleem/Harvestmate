import 'dart:async';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

class VoiceNoteRecorder extends StatefulWidget {
  final Function(String path) onStop;
  final VoidCallback? onStart;

  const VoiceNoteRecorder({super.key, required this.onStop, this.onStart});

  @override
  State<VoiceNoteRecorder> createState() => _VoiceNoteRecorderState();
}

class _VoiceNoteRecorderState extends State<VoiceNoteRecorder> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  int _recordDuration = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (mounted) {
        setState(() => _recordDuration++);
      }
    });
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      // Stop
      _timer?.cancel();
      final path = await _audioRecorder.stop();
      if (mounted) {
        setState(() {
          _isRecording = false;
          _recordDuration = 0;
        });
      }
      if (path != null) widget.onStop(path);
    } else {
      // Start
      if (await _audioRecorder.hasPermission()) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(), path: path);
        if (mounted) {
          setState(() {
            _isRecording = true;
            _recordDuration = 0;
          });
          _startTimer();
          if (widget.onStart != null) widget.onStart!();
        }
      }
    }
  }

  String _formatNumber(int number) {
    String numberStr = number.toString();
    if (number < 10) return '0$numberStr';
    return numberStr;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isRecording)
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Row(
              children: [
                const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${_formatNumber(_recordDuration ~/ 60)}:${_formatNumber(_recordDuration % 60)}',
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        InkWell(
          onTap: _toggleRecording,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isRecording ? Colors.red[50] : Colors.blue[50],
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
              color: _isRecording ? Colors.red : Colors.blue[800],
              size: 28,
            ),
          ),
        ),
      ],
    );
  }
}
