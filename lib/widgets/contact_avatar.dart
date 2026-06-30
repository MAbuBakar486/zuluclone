import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/user_model.dart';
import '../app_constants.dart';

class ContactAvatar extends StatelessWidget {
  final UserModel user;
  final double radius;
  final bool showBadge;
  final String? heroTag;
  final VoidCallback? onTap;

  const ContactAvatar({
    super.key,
    required this.user,
    this.radius = 24.0,
    this.showBadge = false,
    this.heroTag,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatarWidget = CircleAvatar(
      radius: radius,
      backgroundColor: zuluappSECONDARYolor.withOpacity(0.2),
      child: ClipOval(
        child: user.avatarUrl != null && user.avatarUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: user.avatarUrl!,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                placeholder: (context, url) => const CircularProgressIndicator(strokeWidth: 2),
                errorWidget: (context, url, error) => _buildInitials(),
              )
            : _buildInitials(),
      ),
    );

    Widget content = heroTag != null
        ? Hero(
            tag: heroTag!,
            child: avatarWidget,
          )
        : avatarWidget;

    if (showBadge && user.isOnline) {
      content = Stack(
        children: [
          content,
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: radius * 0.6,
              height: radius * 0.6,
              decoration: BoxDecoration(
                color: zuluappGreenColorAccent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: content,
      );
    }

    return content;
  }

  Widget _buildInitials() {
    final initials = user.name.isNotEmpty ? user.name.substring(0, 1).toUpperCase() : '?';
    return Center(
      child: Text(
        initials,
        style: TextStyle(
          color: zuluappPRIMARYcolor,
          fontWeight: FontWeight.bold,
          fontSize: radius * 0.9,
        ),
      ),
    );
  }
}
