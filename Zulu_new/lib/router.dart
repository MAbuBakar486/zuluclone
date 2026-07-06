import 'package:go_router/go_router.dart';

import 'models/status_model.dart';
import 'views/onboarding/splash_screen.dart';
import 'views/onboarding/phone_entry_screen.dart';
import 'views/onboarding/otp_verification_screen.dart';
import 'views/onboarding/profile_setup_screen.dart';
import 'views/home/home_layout.dart';
import 'views/home/tabs/status_viewer.dart';
import 'views/chat/chat_detail_screen.dart';
import 'views/chat/chat_info_screen.dart';
import 'views/chat/new_chat_screen.dart';
import 'views/chat/new_group_screen.dart';
import 'views/chat/add_unsaved_contact_screen.dart';
import 'views/chat/active_call_screen.dart';
import 'views/settings/profile_screen.dart';

// GoRouter configuration mapping all screens
final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/phone',
      builder: (context, state) => const PhoneEntryScreen(),
    ),
    GoRoute(
      path: '/otp',
      builder: (context, state) => const OtpVerificationScreen(),
    ),
    GoRoute(
      path: '/setup-profile',
      builder: (context, state) => const ProfileSetupScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeLayout(),
    ),
    GoRoute(
      path: '/chat/:chatId',
      builder: (context, state) => ChatDetailScreen(
        chatId: state.pathParameters['chatId']!,
      ),
    ),
    GoRoute(
      path: '/chat-info/:chatId',
      builder: (context, state) => ChatInfoScreen(
        chatId: state.pathParameters['chatId']!,
      ),
    ),
    GoRoute(
      path: '/new-chat',
      builder: (context, state) => const NewChatScreen(),
    ),
    GoRoute(
      path: '/new-group',
      builder: (context, state) => const NewGroupScreen(isBroadcast: false),
    ),
    GoRoute(
      path: '/new-broadcast',
      builder: (context, state) => const NewGroupScreen(isBroadcast: true),
    ),
    GoRoute(
      path: '/add-unsaved-contact',
      builder: (context, state) {
        final phoneNumber = state.extra as String?;
        return AddUnsavedContactScreen(
          currentUserPhoneNumber: phoneNumber ?? '+1234567890',
        );
      },
    ),
    GoRoute(
      path: '/call-active',
      builder: (context, state) => const ActiveCallScreen(),
    ),
    GoRoute(
      path: '/profile-detail',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/status-view',
      builder: (context, state) {
        final userStatus = state.extra as UserStatusModel;
        return StatusViewerScreen(userStatus: userStatus);
      },
    ),
  ],
);
