import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../models/status_model.dart';
import '../../../viewmodels/status_viewmodel.dart';
import '../../../app_constants.dart';

class StatusViewerScreen extends ConsumerStatefulWidget {
  final UserStatusModel userStatus;

  const StatusViewerScreen({super.key, required this.userStatus});

  @override
  ConsumerState<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends ConsumerState<StatusViewerScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this);
    _showStory();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _showStory() {
    _animController.stop();
    _animController.reset();

    if (widget.userStatus.statuses.isEmpty) return;

    final currentItem = widget.userStatus.statuses[_currentIndex];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(statusProvider.notifier).markStatusItemAsViewed(widget.userStatus.id, currentItem.id);
    });

    _animController.duration = const Duration(seconds: 5);
    _animController.forward().whenComplete(() {
      _nextStory();
    });
  }

  void _nextStory() {
    if (_currentIndex < widget.userStatus.statuses.length - 1) {
      setState(() {
        _currentIndex++;
      });
      _showStory();
    } else {
      context.pop();
    }
  }

  void _prevStory() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      _showStory();
    } else {
      context.pop();
    }
  }

  void _onTapDown(TapDownDetails details) {
    final double width = MediaQuery.of(context).size.width;
    final double dx = details.globalPosition.dx;

    if (dx < width / 3) {
      _prevStory();
    } else {
      _nextStory();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userStatus.statuses.isEmpty) {
      return const Scaffold(body: Center(child: Text('No statuses')));
    }

    final item = widget.userStatus.statuses[_currentIndex];
    final isText = item.mediaUrl == null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTapDown: _onTapDown,
          onLongPressStart: (_) => _animController.stop(),
          onLongPressEnd: (_) => _animController.forward(),
          child: Stack(
            children: [
              Positioned.fill(
                child: isText
                    ? Container(
                        color: Color(item.backgroundColorCode ?? 0xFF009688),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          item.text ?? '',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      )
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          Image.network(
                            item.mediaUrl!,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                          ),
                          if (item.text != null && item.text!.isNotEmpty)
                            Positioned(
                              bottom: 80,
                              left: 32,
                              right: 32,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  item.text!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 16, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              Positioned(
                top: 15,
                left: 10,
                right: 10,
                child: Column(
                  children: [
                    Row(
                      children: List.generate(widget.userStatus.statuses.length, (index) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2.0),
                            child: AnimatedBuilder(
                              animation: _animController,
                              builder: (context, child) {
                                double val = 0.0;
                                if (index < _currentIndex) {
                                  val = 1.0;
                                } else if (index == _currentIndex) {
                                  val = _animController.value;
                                }
                                return LinearProgressIndicator(
                                  value: val,
                                  backgroundColor: Colors.white30,
                                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                  minHeight: 3,
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundImage: widget.userStatus.user.avatarUrl != null
                              ? NetworkImage(widget.userStatus.user.avatarUrl!)
                              : null,
                          child: widget.userStatus.user.avatarUrl == null
                              ? Text(widget.userStatus.user.name[0].toUpperCase())
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.userStatus.user.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Today, ${DateFormat('hh:mm a').format(item.timestamp)}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => context.pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 10,
                left: 10,
                right: 10,
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: const TextField(
                          style: TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Reply...',
                            hintStyle: TextStyle(color: Colors.white60),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      backgroundColor: zuluappPRIMARYcolor,
                      child: const Icon(Icons.send, color: Colors.white, size: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
