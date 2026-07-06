import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../app_constants.dart';
import '../../../models/message_model.dart';
import '../../../models/user_model.dart';
import '../media_editor_screen.dart';
import '../location_sharing_screen.dart';
import '../contact_picker_screen.dart';

class ChatInputBar extends StatefulWidget {
  final Function(
    String,
    MessageType, {
    String? fileName,
    String? mediaSize,
    Duration? mediaDuration,
    String? mediaUrl,
    double? latitude,
    double? longitude,
    bool? isLiveLocation,
    DateTime? liveLocationUntil,
    String? contactName,
    String? contactPhone,
  }) onSend;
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

  final ImagePicker _picker = ImagePicker();

  Future<void> _handleImageVideoSelection({required bool isCamera, required bool isVideo}) async {
    try {
      XFile? file;
      if (isVideo) {
        file = await _picker.pickVideo(
          source: isCamera ? ImageSource.camera : ImageSource.gallery,
        );
      } else {
        file = await _picker.pickImage(
          source: isCamera ? ImageSource.camera : ImageSource.gallery,
        );
      }

      if (file == null) return;

      if (!mounted) return;

      final editResult = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MediaEditorScreen(
            filePath: file!.path,
            isVideo: isVideo,
          ),
        ),
      );

      if (editResult != null && editResult is Map<String, dynamic>) {
        final path = editResult['path'] as String;
        final caption = editResult['caption'] as String;
        
        widget.onSend(
          caption,
          isVideo ? MessageType.video : MessageType.image,
          mediaUrl: path,
          fileName: path.split('/').last,
          mediaSize: _formatFileSize(File(path).lengthSync()),
          mediaDuration: isVideo ? const Duration(seconds: 15) : null,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting media: $e')),
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _handleDocumentSelection() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      final fileName = result.files.single.name;
      final sizeString = _formatFileSize(file.lengthSync());

      widget.onSend(
        fileName,
        MessageType.document,
        fileName: fileName,
        mediaSize: sizeString,
        mediaUrl: file.path,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting document: $e')),
      );
    }
  }

  Future<void> _handleLocationSelection() async {
    try {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const LocationSharingScreen(),
        ),
      );

      if (result != null && result is Map<String, dynamic>) {
        final double? lat = result['latitude'];
        final double? lng = result['longitude'];
        final bool isLive = result['isLive'] ?? false;
        final Duration? duration = result['duration'];
        final String name = result['name'] ?? 'Shared Location';

        widget.onSend(
          name,
          MessageType.location,
          latitude: lat,
          longitude: lng,
          isLiveLocation: isLive,
          liveLocationUntil: isLive && duration != null ? DateTime.now().add(duration) : null,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error sharing location: $e')),
      );
    }
  }

  Future<void> _handleContactSelection() async {
    try {
      final List<UserModel>? selectedContacts = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ContactPickerScreen(),
        ),
      );

      if (selectedContacts == null || selectedContacts.isEmpty) return;

      for (var contact in selectedContacts) {
        widget.onSend(
          contact.name,
          MessageType.contact,
          contactName: contact.name,
          contactPhone: contact.phoneNumber,
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking contact: $e')),
      );
    }
  }

  void _showCameraSourceChooser() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text('Take Photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _handleImageVideoSelection(isCamera: true, isVideo: false);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.videocam),
                  title: const Text('Record Video'),
                  onTap: () {
                    Navigator.pop(context);
                    _handleImageVideoSelection(isCamera: true, isVideo: true);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGallerySourceChooser() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo),
                  title: const Text('Choose Photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _handleImageVideoSelection(isCamera: false, isVideo: false);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.movie),
                  title: const Text('Choose Video'),
                  onTap: () {
                    Navigator.pop(context);
                    _handleImageVideoSelection(isCamera: false, isVideo: true);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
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
                    _handleDocumentSelection();
                  }),
                  _buildAttachmentItem(Icons.camera_alt, 'Camera', Colors.pink, () {
                    Navigator.pop(context);
                    _showCameraSourceChooser();
                  }),
                  _buildAttachmentItem(Icons.photo, 'Gallery', Colors.purple, () {
                    Navigator.pop(context);
                    _showGallerySourceChooser();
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
                    _handleLocationSelection();
                  }),
                  _buildAttachmentItem(Icons.person, 'Contact', Colors.blue, () {
                    Navigator.pop(context);
                    _handleContactSelection();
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
                            _handleImageVideoSelection(isCamera: true, isVideo: false);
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
