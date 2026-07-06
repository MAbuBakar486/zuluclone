import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../models/user_model.dart';
import '../../viewmodels/call_viewmodel.dart';
import '../../services/localization_service.dart';

class ActiveCallScreen extends ConsumerWidget {
  const ActiveCallScreen({super.key});

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final callState = ref.watch(callProvider);
    final callNotifier = ref.read(callProvider.notifier);
    final localization = ref.watch(localizationProvider);

    // Auto navigate back if call goes idle or ended
    if (callState.status == CallStatus.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && GoRouterState.of(context).matchedLocation == '/call-active') {
          context.pop();
        }
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final contact = callState.activeContact ??
        const UserModel(id: 'dummy', name: 'Contact', username: '', about: '', phoneNumber: '');

    return Scaffold(
      backgroundColor: zuluappBACKGROUNDcolorDarkMode,
      body: SafeArea(
        child: Stack(
          children: [
            // Screen states
            if (callState.status == CallStatus.dialing)
              _buildOutgoingScreen(contact, callNotifier)
            else if (callState.status == CallStatus.ringing)
              _buildIncomingScreen(context, contact, callNotifier)
            else if (callState.status == CallStatus.active)
              _buildActiveCallScreen(context, callState, callNotifier)
            else if (callState.status == CallStatus.ended)
              _buildEndedScreen(contact),
          ],
        ),
      ),
    );
  }

  Widget _buildOutgoingScreen(UserModel contact, CallNotifier notifier) {
    return Positioned.fill(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 60,
            backgroundImage: contact.avatarUrl != null ? NetworkImage(contact.avatarUrl!) : null,
            child: contact.avatarUrl == null ? Text(contact.name[0], style: const TextStyle(fontSize: 32)) : null,
          ),
          const SizedBox(height: 24),
          Text(
            contact.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 12),
          const Text(
            'Calling...',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const Spacer(),
          _buildEndCallButton(notifier),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildIncomingScreen(BuildContext context, UserModel contact, CallNotifier notifier) {
    return Positioned.fill(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 60,
            backgroundImage: contact.avatarUrl != null ? NetworkImage(contact.avatarUrl!) : null,
            child: contact.avatarUrl == null ? Text(contact.name[0], style: const TextStyle(fontSize: 32)) : null,
          ),
          const SizedBox(height: 24),
          Text(
            contact.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 12),
          const Text(
            'Incoming Call...',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const Spacer(),
          // Accept & Decline Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Decline
              GestureDetector(
                onTap: () => notifier.declineCall(missed: true),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: zuluappREDbuttonColor,
                  child: const Icon(Icons.call_end, color: Colors.white, size: 28),
                ),
              ),
              // Accept
              GestureDetector(
                onTap: () => notifier.acceptCall(),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: zuluappGreenColor500,
                  child: const Icon(Icons.call, color: Colors.white, size: 28),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Quick reply option
          TextButton.icon(
            icon: const Icon(Icons.message, color: Colors.white70),
            label: const Text('Reply with message', style: TextStyle(color: Colors.white70)),
            onPressed: () {
              notifier.declineCall(missed: true);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Quick reply sent: "Can\'t talk right now."')),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildActiveCallScreen(BuildContext context, CallState state, CallNotifier notifier) {
    final contact = state.activeContact!;

    if (state.isVideo) {
      // VIDEO CALL SCREEN WITH PiP
      return Positioned.fill(
        child: Stack(
          children: [
            // Remote Video (Full Screen Network Image)
            Positioned.fill(
              child: Image.network(
                contact.avatarUrl ?? 'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=500',
                fit: BoxFit.cover,
              ),
            ),

            // Draggable local PiP (Self view)
            Positioned(
              left: state.pipPosition.dx,
              top: state.pipPosition.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  final newOffset = Offset(
                    state.pipPosition.dx + details.delta.dx,
                    state.pipPosition.dy + details.delta.dy,
                  );
                  notifier.updatePipPosition(newOffset);
                },
                child: Container(
                  width: 110,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24, width: 2),
                    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4)],
                  ),
                  child: state.isCameraEnabled
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150',
                                fit: BoxFit.cover,
                              ),
                              if (state.isCameraFlipped)
                                Container(
                                  color: Colors.black26,
                                  alignment: Alignment.center,
                                  child: const Icon(Icons.flip_camera_ios, color: Colors.white24),
                                )
                            ],
                          ),
                        )
                      : const Center(
                          child: Icon(Icons.videocam_off, color: Colors.white54),
                        ),
                ),
              ),
            ),

            // Control Overlays
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: _buildControlsRow(state, notifier),
            ),

            // Timer display at top
            Positioned(
              top: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _formatDuration(state.durationSeconds),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // AUDIO CALL SCREEN
    return Positioned.fill(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          CircleAvatar(
            radius: 60,
            backgroundImage: contact.avatarUrl != null ? NetworkImage(contact.avatarUrl!) : null,
            child: contact.avatarUrl == null ? Text(contact.name[0], style: const TextStyle(fontSize: 32)) : null,
          ),
          const SizedBox(height: 24),
          Text(
            contact.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            _formatDuration(state.durationSeconds),
            style: const TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          _buildControlsRow(state, notifier),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildEndedScreen(UserModel contact) {
    return Positioned.fill(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              contact.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Call Ended',
              style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsRow(CallState state, CallNotifier notifier) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Mute toggle
        _buildCircleButton(
          icon: state.isMuted ? Icons.mic_off : Icons.mic,
          color: state.isMuted ? Colors.white24 : Colors.white12,
          onTap: notifier.toggleMute,
        ),
        // Speaker toggle
        _buildCircleButton(
          icon: state.isSpeaker ? Icons.volume_up : Icons.volume_down,
          color: state.isSpeaker ? Colors.white24 : Colors.white12,
          onTap: notifier.toggleSpeaker,
        ),
        if (state.isVideo) ...[
          // Camera On/Off Toggle
          _buildCircleButton(
            icon: state.isCameraEnabled ? Icons.videocam : Icons.videocam_off,
            color: state.isCameraEnabled ? Colors.white24 : Colors.white12,
            onTap: notifier.toggleCamera,
          ),
          // Flip camera
          _buildCircleButton(
            icon: Icons.flip_camera_ios,
            color: Colors.white12,
            onTap: notifier.flipCamera,
          ),
        ],
        // End call button
        _buildCircleButton(
          icon: Icons.call_end,
          color: zuluappREDbuttonColor,
          iconColor: Colors.white,
          onTap: notifier.endCall,
        ),
      ],
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Color iconColor = Colors.white,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: CircleAvatar(
        radius: 26,
        backgroundColor: color,
        child: Icon(icon, color: iconColor, size: 24),
      ),
    );
  }

  Widget _buildEndCallButton(CallNotifier notifier) {
    return GestureDetector(
      onTap: notifier.endCall,
      child: CircleAvatar(
        radius: 30,
        backgroundColor: zuluappREDbuttonColor,
        child: const Icon(Icons.call_end, color: Colors.white, size: 28),
      ),
    );
  }
}
