import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:video_player/video_player.dart';
import '../../../app_constants.dart';

class DrawingPath {
  List<Offset> points;
  Color color;
  double strokeWidth;

  DrawingPath({
    required this.points,
    required this.color,
    this.strokeWidth = 4.0,
  });
}

class TextOverlay {
  String id;
  String text;
  Offset position;
  Color color;
  double scale;

  TextOverlay({
    required this.id,
    required this.text,
    required this.position,
    required this.color,
    this.scale = 1.0,
  });
}

class EmojiOverlay {
  String id;
  String emoji;
  Offset position;
  double scale;

  EmojiOverlay({
    required this.id,
    required this.emoji,
    required this.position,
    this.scale = 1.0,
  });
}

class MediaEditorScreen extends StatefulWidget {
  final String filePath;
  final bool isVideo;

  const MediaEditorScreen({
    super.key,
    required this.filePath,
    required this.isVideo,
  });

  @override
  State<MediaEditorScreen> createState() => _MediaEditorScreenState();
}

class _MediaEditorScreenState extends State<MediaEditorScreen> {
  final GlobalKey _repaintKey = GlobalKey();
  final TextEditingController _captionController = TextEditingController();

  // Video controller (only for video)
  VideoPlayerController? _videoController;
  bool _isMuted = false;

  // Editor states
  int _rotationAngle = 0; // 0, 90, 180, 270
  String _activeTool = 'none'; // 'none', 'draw', 'text', 'emoji'
  
  // Drawing states
  List<DrawingPath> _paths = [];
  Color _currentColor = Colors.red;
  List<Offset> _currentPoints = [];

  // Overlays
  List<TextOverlay> _textOverlays = [];
  List<EmojiOverlay> _emojiOverlays = [];

  @override
  void initState() {
    super.initState();
    if (widget.isVideo) {
      _initVideoPlayer();
    }
  }

  void _initVideoPlayer() {
    _videoController = VideoPlayerController.file(File(widget.filePath))
      ..initialize().then((_) {
        setState(() {});
        _videoController?.setLooping(true);
        _videoController?.play();
      });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _captionController.dispose();
    super.dispose();
  }

  void _rotateImage() {
    setState(() {
      _rotationAngle = (_rotationAngle + 90) % 360;
    });
  }

  void _addTextOverlay() {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Text'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Enter text here'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (textController.text.trim().isNotEmpty) {
                setState(() {
                  _textOverlays.add(
                    TextOverlay(
                      id: 'txt_${DateTime.now().millisecondsSinceEpoch}',
                      text: textController.text.trim(),
                      position: const Offset(100, 150),
                      color: _currentColor,
                    ),
                  );
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showEmojiPicker() {
    final List<String> commonEmojis = [
      '😀', '😂', '😍', '👍', '❤️', '🔥', '🎉', '🌟', 
      '💡', '🙌', '👏', '💔', '🤔', '😎', '😜', '🚀'
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 250,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Emoji',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: commonEmojis.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _emojiOverlays.add(
                            EmojiOverlay(
                              id: 'emj_${DateTime.now().millisecondsSinceEpoch}',
                              emoji: commonEmojis[index],
                              position: const Offset(150, 150),
                            ),
                          );
                        });
                        Navigator.pop(context);
                      },
                      child: Center(
                        child: Text(
                          commonEmojis[index],
                          style: const TextStyle(fontSize: 32),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendMedia() async {
    if (widget.isVideo) {
      // For video, we pass the original/trimmed video path
      Navigator.pop(context, {
        'path': widget.filePath,
        'caption': _captionController.text.trim(),
      });
      return;
    }

    // For image, we compile the RepaintBoundary into an actual image file
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        Navigator.pop(context, {
          'path': widget.filePath,
          'caption': _captionController.text.trim(),
        });
        return;
      }

      // Briefly wait to ensure everything is painted
      await Future.delayed(const Duration(milliseconds: 100));

      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        Navigator.pop(context, {
          'path': widget.filePath,
          'caption': _captionController.text.trim(),
        });
        return;
      }

      final buffer = byteData.buffer.asUint8List();
      final tempDir = Directory.systemTemp;
      final editedFile = File('${tempDir.path}/edited_${DateTime.now().millisecondsSinceEpoch}.png');
      await editedFile.writeAsBytes(buffer);

      Navigator.pop(context, {
        'path': editedFile.path,
        'caption': _captionController.text.trim(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error exporting edited image: $e');
      }
      Navigator.pop(context, {
        'path': widget.filePath,
        'caption': _captionController.text.trim(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!widget.isVideo) ...[
            IconButton(
              icon: const Icon(Icons.rotate_right),
              onPressed: _rotateImage,
              tooltip: 'Rotate',
            ),
            IconButton(
              icon: Icon(Icons.edit, color: _activeTool == 'draw' ? zuluappPRIMARYcolor : Colors.white),
              onPressed: () {
                setState(() {
                  _activeTool = _activeTool == 'draw' ? 'none' : 'draw';
                });
              },
              tooltip: 'Draw',
            ),
            IconButton(
              icon: const Icon(Icons.text_fields),
              onPressed: _addTextOverlay,
              tooltip: 'Add Text',
            ),
            IconButton(
              icon: const Icon(Icons.sentiment_satisfied_alt),
              onPressed: _showEmojiPicker,
              tooltip: 'Add Sticker/Emoji',
            ),
            IconButton(
              icon: const Icon(Icons.restore),
              onPressed: () {
                setState(() {
                  _paths.clear();
                  _textOverlays.clear();
                  _emojiOverlays.clear();
                  _rotationAngle = 0;
                  _activeTool = 'none';
                });
              },
              tooltip: 'Reset Edits',
            ),
          ] else ...[
            IconButton(
              icon: Icon(_isMuted ? Icons.volume_off : Icons.volume_up),
              onPressed: () {
                setState(() {
                  _isMuted = !_isMuted;
                  _videoController?.setVolume(_isMuted ? 0 : 1);
                });
              },
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Color Palette selector shown if drawing tool is active
          if (_activeTool == 'draw')
            Container(
              color: Colors.black,
              height: 50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Colors.red,
                  Colors.blue,
                  Colors.green,
                  Colors.yellow,
                  Colors.orange,
                  Colors.purple,
                  Colors.white,
                ].map((color) {
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentColor = color;
                      });
                    },
                    child: CircleAvatar(
                      radius: _currentColor == color ? 16 : 12,
                      backgroundColor: color,
                      child: _currentColor == color
                          ? const Icon(Icons.check, size: 14, color: Colors.black)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),

          // Main editor workspace
          Expanded(
            child: Center(
              child: widget.isVideo
                  ? _buildVideoWorkspace()
                  : _buildImageWorkspace(),
            ),
          ),

          // Bottom Caption & Send Bar
          _buildBottomInputBar(),
        ],
      ),
    );
  }

  Widget _buildVideoWorkspace() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return const CircularProgressIndicator(color: Colors.white);
    }
    return AspectRatio(
      aspectRatio: _videoController!.value.aspectRatio,
      child: Stack(
        alignment: Alignment.center,
        children: [
          VideoPlayer(_videoController!),
          GestureDetector(
            onTap: () {
              setState(() {
                if (_videoController!.value.isPlaying) {
                  _videoController?.pause();
                } else {
                  _videoController?.play();
                }
              });
            },
            child: CircleAvatar(
              backgroundColor: Colors.black45,
              radius: 30,
              child: Icon(
                _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 36,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageWorkspace() {
    return RepaintBoundary(
      key: _repaintKey,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Rotated main image
            RotatedBox(
              quarterTurns: _rotationAngle ~/ 90,
              child: Image.file(
                File(widget.filePath),
                fit: BoxFit.contain,
              ),
            ),

            // Drawing canvas layer
            Positioned.fill(
              child: GestureDetector(
                onPanStart: _activeTool == 'draw'
                    ? (details) {
                        setState(() {
                          _currentPoints = [details.localPosition];
                          _paths.add(
                            DrawingPath(
                              points: _currentPoints,
                              color: _currentColor,
                            ),
                          );
                        });
                      }
                    : null,
                onPanUpdate: _activeTool == 'draw'
                    ? (details) {
                        setState(() {
                          _currentPoints.add(details.localPosition);
                        });
                      }
                    : null,
                onPanEnd: _activeTool == 'draw'
                    ? (details) {
                        _currentPoints = [];
                      }
                    : null,
                child: CustomPaint(
                  painter: CanvasPainter(paths: _paths),
                ),
              ),
            ),

            // Text Overlays layer
            ..._textOverlays.map((overlay) {
              return Positioned(
                left: overlay.position.dx,
                top: overlay.position.dy,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      overlay.position += details.delta;
                    });
                  },
                  onLongPress: () {
                    // Double tap/long press to remove text
                    setState(() {
                      _textOverlays.remove(overlay);
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      overlay.text,
                      style: TextStyle(
                        color: overlay.color,
                        fontSize: 22 * overlay.scale,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }),

            // Emoji Overlays layer
            ..._emojiOverlays.map((overlay) {
              return Positioned(
                left: overlay.position.dx,
                top: overlay.position.dy,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      overlay.position += details.delta;
                    });
                  },
                  onLongPress: () {
                    setState(() {
                      _emojiOverlays.remove(overlay);
                    });
                  },
                  child: Text(
                    overlay.emoji,
                    style: TextStyle(
                      fontSize: 40 * overlay.scale,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomInputBar() {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _captionController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Add a caption...',
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _sendMedia,
            child: CircleAvatar(
              backgroundColor: zuluappPRIMARYcolor,
              radius: 24,
              child: const Icon(Icons.send, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class CanvasPainter extends CustomPainter {
  final List<DrawingPath> paths;

  CanvasPainter({required this.paths});

  @override
  void paint(Canvas canvas, Size size) {
    for (var path in paths) {
      final paint = Paint()
        ..color = path.color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = path.strokeWidth
        ..style = PaintingStyle.stroke;

      for (int i = 0; i < path.points.length - 1; i++) {
        canvas.drawLine(path.points[i], path.points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CanvasPainter oldDelegate) => true;
}
