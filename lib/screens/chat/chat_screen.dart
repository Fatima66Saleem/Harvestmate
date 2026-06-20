import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/firestore_chat_service.dart';
import '../../services/firebase_storage_service.dart';
import '../../widgets/voice_note_player.dart';
import '../../widgets/voice_note_recorder.dart';
import '../../utils/language_manager.dart';

class ChatScreen extends StatefulWidget {
  final String currentPhone;
  final String otherPhone;
  final String otherName;

  const ChatScreen({
    super.key,
    required this.currentPhone,
    required this.otherPhone,
    required this.otherName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isUploading = false;
  String? _recordedAudioPath;

  String _t(String en, String ur, String roman) {
    final lang = languageNotifier.value;
    if (lang == 'ur') return ur;
    if (lang == 'roman') return roman;
    return en;
  }

  bool get _isUrdu => languageNotifier.value == 'ur';

  Future<void> _sendMessage() async {
    final msg = _msgController.text.trim();
    if (msg.isEmpty && _recordedAudioPath == null) return;

    setState(() => _isUploading = true);

    String? audioUrl;
    if (_recordedAudioPath != null) {
      audioUrl = await FirebaseStorageService.uploadPhoto(
        _recordedAudioPath!,
        'chats/${widget.currentPhone}_${widget.otherPhone}/${DateTime.now().millisecondsSinceEpoch}.m4a',
      );
    }

    await FirestoreChatService.sendMessage(
      myPhone: widget.currentPhone,
      otherPhone: widget.otherPhone,
      message: msg,
      voiceNotePath: audioUrl,
    );

    _msgController.clear();
    setState(() {
      _recordedAudioPath = null;
      _isUploading = false;
    });
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _isUploading = true);
    final imageUrl = await FirebaseStorageService.uploadPhoto(
      picked.path,
      'chats/${widget.currentPhone}_${widget.otherPhone}/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );

    if (imageUrl != null) {
      await FirestoreChatService.sendMessage(
        myPhone: widget.currentPhone,
        otherPhone: widget.otherPhone,
        message: '',
        photoPath: imageUrl,
      );
    }
    setState(() => _isUploading = false);
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildMessageBubble(ChatMessage data, bool isMe, bool isDark) {
    final msg = data.message;
    final photo = data.photoPath;
    final voice = data.voiceNotePath;
    final time = _formatTime(data.createdAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe 
              ? (isDark ? const Color(0xFF1B5E20) : const Color(0xFFD7F8C4))
              : (isDark ? const Color(0xFF333333) : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(photo, fit: BoxFit.cover),
              ),
              const SizedBox(height: 6),
            ],
            if (voice != null) ...[
              VoiceNotePlayer(audioPath: voice, isDark: isDark),
              const SizedBox(height: 6),
            ],
            if (msg.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  msg,
                  style: TextStyle(
                    fontSize: 15,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                fontSize: 10,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFE5DDD5),
        appBar: AppBar(
          backgroundColor: const Color(0xFF2E7D32),
          foregroundColor: Colors.white,
          title: Text(
            widget.otherName,
            style: TextStyle(fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<ChatMessage>>(
                stream: FirestoreChatService.getChatStream(widget.currentPhone, widget.otherPhone),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  
                  final msgs = snapshot.data ?? [];
                  if (msgs.isEmpty) {
                    return Center(
                      child: Text(
                        _t('No messages yet', 'ابھی تک کوئی پیغام نہیں', 'Abhi tak koi paigham nahi'),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    itemCount: msgs.length,
                    itemBuilder: (context, index) {
                      final data = msgs[index];
                      final isMe = data.senderPhone == widget.currentPhone;
                      
                      // Mark as read if received
                      if (!isMe && data.isRead == false) {
                        FirestoreChatService.markAsRead(widget.currentPhone, widget.otherPhone, data.id);
                      }

                      return _buildMessageBubble(data, isMe, isDark);
                    },
                  );
                },
              ),
            ),
            
            if (_isUploading)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: LinearProgressIndicator(color: Color(0xFF2E7D32)),
              ),
              
            // Input Area
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.photo_rounded, color: Colors.grey),
                    onPressed: _pickAndSendImage,
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2A2A2D) : Colors.grey[200],
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _msgController,
                        textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
                        decoration: InputDecoration(
                          hintText: _t('Type a message...', 'پیغام لکھیں...', 'Message likhein...'),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        style: TextStyle(fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _msgController,
                    builder: (context, value, child) {
                      if (value.text.trim().isEmpty) {
                        // Show voice recorder when no text is typed
                        return VoiceNoteRecorder(
                          onStop: (path) {
                            setState(() {
                              _recordedAudioPath = path;
                            });
                            _sendMessage();
                          },
                        );
                      }
                      return FloatingActionButton(
                        mini: true,
                        backgroundColor: const Color(0xFF2E7D32),
                        elevation: 0,
                        onPressed: _sendMessage,
                        child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
