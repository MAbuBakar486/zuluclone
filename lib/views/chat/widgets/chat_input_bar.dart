import 'dart:async';
import 'package:flutter/material.dart';
import '../../../app_constants.dart';
import '../../../models/message_model.dart';

class ChatInputBar extends StatefulWidget {
  final Function(String, MessageType, {String? fileName, String? mediaSize, Duration? mediaDuration, String? contactName, String? contactPhone}) onSend;
  final Widget? replyQuoteWidget;
  final VoidCallback? onCancelReply;

  const ChatInputBar({
    super.key,
    required this.onSend,
    this.replyQuoteWidget,
    this.onCancelReply,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _controller = TextEditingController();
  bool _isTyping = false;

  // Recording states
  bool _isRecording = false;
  bool _isRecordLocked = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void dispose() {
    _controller.dispose();
    _recordTimer?.cancel();
    super.dispose();
  }

  void _onTextChanged(String val) {
    setState(() {
      _isTyping = val.trim().isNotEmpty;
    });
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text, MessageType.text);
    _controller.clear();
    setState(() {
      _isTyping = false;
    });
    if (widget.onCancelReply != null) widget.onCancelReply!();
  }

  // Recording Simulation Actions
  void _startRecording() {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = true;
      _isRecordLocked = false;
      _recordSeconds = 0;
    });

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordSeconds++;
      });
    });
  }

  void _stopAndSendRecording() {
    _recordTimer?.cancel();
    if (_recordSeconds > 0) {
      widget.onSend(
        '🎙️ Audio Recording',
        MessageType.audio,
        mediaDuration: Duration(seconds: _recordSeconds),
      );
    }
    setState(() {
      _isRecording = false;
      _isRecordLocked = false;
      _recordSeconds = 0;
    });
  }

  void _cancelRecording() {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      _isRecordLocked = false;
      _recordSeconds = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recording cancelled'), duration: Duration(seconds: 1)),
    );
  }

  void _lockRecording() {
    setState(() {
      _isRecordLocked = true;
    });
  }

  String _formatRecordTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _showAttachmentSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildAttachmentItem(Icons.insert_drive_file, 'Document', Colors.deepPurple, () {
                    Navigator.pop(context);
                    widget.onSend('Document.pdf', MessageType.document, fileName: 'Document.pdf', mediaSize: '3.5 MB');
                  }),
                  _buildAttachmentItem(Icons.camera_alt, 'Camera', Colors.pink, () {
                    Navigator.pop(context);
                    widget.onSend('📷 Captured Image', MessageType.image);
                  }),
                  _buildAttachmentItem(Icons.photo, 'Gallery', Colors.purple, () {
                    Navigator.pop(context);
                    widget.onSend('📷 Selected Image', MessageType.image);
                  }),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildAttachmentItem(Icons.headphones, 'Audio', Colors.orange, () {
                    Navigator.pop(context);
                    widget.onSend('Audio File', MessageType.audio, mediaDuration: const Duration(seconds: 180));
                  }),
                  _buildAttachmentItem(Icons.location_on, 'Location', Colors.green, () {
                    Navigator.pop(context);
                    widget.onSend('Shared Location', MessageType.location);
                  }),
                  _buildAttachmentItem(Icons.person, 'Contact', Colors.blue, () {
                    Navigator.pop(context);
                    widget.onSend('Contact Card', MessageType.contact, contactName: 'John Doe', contactPhone: '+44 7911 889900');
                  }),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildAttachmentItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isRecording) {
      return _buildRecordingOverlay(isDark);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.replyQuoteWidget != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
              border: Border(top: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
            ),
            child: Row(
              children: [
                Expanded(child: widget.replyQuoteWidget!),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: widget.onCancelReply,
                )
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(8.0),
          color: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.sentiment_satisfied_alt_outlined, color: zuluappGrey),
                        onPressed: () {},
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: _onTextChanged,
                          maxLines: 5,
                          minLines: 1,
                          style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                          decoration: InputDecoration(
                            hintText: 'Message',
                            hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.add, color: zuluappGrey),
                        onPressed: _showAttachmentSheet,
                      ),
                      if (!_isTyping)
                        IconButton(
                          icon: Icon(Icons.camera_alt, color: zuluappGrey),
                          onPressed: () {
                            widget.onSend('📷 Quick Photo', MessageType.image);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _isTyping
                  ? GestureDetector(
                      onTap: _sendMessage,
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: zuluappPRIMARYcolor,
                        child: const Icon(Icons.send, color: Colors.white),
                      ),
                    )
                  : GestureDetector(
                      onLongPressStart: (_) => _startRecording(),
                      onLongPressMoveUpdate: (details) {
                        // Check upward/leftward drag to cancel/lock
                        final dy = details.localOffsetFromOrigin.dy;
                        final dx = details.localOffsetFromOrigin.dx;
                        if (dy < -60) {
                          _lockRecording();
                        } else if (dx < -60) {
                          _cancelRecording();
                        }
                      },
                      onLongPressEnd: (_) {
                        if (!_isRecordLocked) {
                          _stopAndSendRecording();
                        }
                      },
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: zuluappPRIMARYcolor,
                        child: const Icon(Icons.mic, color: Colors.white),
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecordingOverlay(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: isDark ? zuluappCONTAINERboxColorDarkMode : Colors.white,
      child: Row(
        children: [
          Icon(Icons.mic, color: zuluappREDbuttonColor),
          const SizedBox(width: 8),
          Text(
            _formatRecordTime(_recordSeconds),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(width: 12),
          // Waveform
          Expanded(
            child: SizedBox(
              height: 20,
              child: Row(
                children: List.generate(10, (index) {
                  final h = 4.0 + (index % 3) * 6.0;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    width: 2,
                    height: h,
                    color: zuluappPRIMARYcolor,
                  );
                }),
              ),
            ),
          ),
          if (!_isRecordLocked) ...[
            Text(
              '⬅️ Swipe to cancel',
              style: TextStyle(color: zuluappGrey, fontSize: 12),
            ),
            IconButton(
              icon: Icon(Icons.lock_open, color: zuluappGrey),
              onPressed: _lockRecording,
            ),
          ] else ...[
            IconButton(
              icon: Icon(Icons.delete, color: zuluappREDbuttonColor),
              onPressed: _cancelRecording,
            ),
            GestureDetector(
              onTap: _stopAndSendRecording,
              child: CircleAvatar(
                radius: 20,
                backgroundColor: zuluappPRIMARYcolor,
                child: const Icon(Icons.send, color: Colors.white, size: 18),
              ),
            )
          ]
        ],
      ),
    );
  }
}
