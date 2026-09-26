import 'package:flutter/material.dart';

/// Shows the account/student photo when there is one and falls back to the
/// name's first letter (mirroring the web's avatar behaviour).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.name,
    this.photoUrl,
    this.radius = 20,
    super.key,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'س' : name.trim()[0];
    final photo = photoUrl?.trim() ?? '';
    final style = TextStyle(
      fontSize: radius * 0.9,
      fontWeight: FontWeight.w800,
      color: Theme.of(context).colorScheme.onPrimaryContainer,
    );
    if (photo.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(initial, style: style),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      foregroundImage: NetworkImage(photo),
      onForegroundImageError: (_, _) {},
      child: Text(initial, style: style),
    );
  }
}
