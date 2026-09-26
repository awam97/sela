import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/api_client.dart';

/// Shows the account/student photo when there is one and falls back to the
/// name's first letter (mirroring the web's avatar behaviour).
///
/// [photoUrl] is a path returned by the API (relative to the app's API base,
/// e.g. "files/person/type/id") that is only readable with the bearer
/// token; when it is empty no picture exists and the initial is drawn.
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
    if (photo.isEmpty || ApiClient.shared == null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(initial, style: style),
      );
    }
    return _PhotoAvatar(
      photoKey: photo,
      radius: radius,
      style: style,
      initial: initial,
    );
  }
}

class _PhotoAvatar extends StatelessWidget {
  const _PhotoAvatar({
    required this.photoKey,
    required this.radius,
    required this.style,
    required this.initial,
  });

  final String photoKey;
  final double radius;
  final TextStyle style;
  final String initial;

  @override
  Widget build(BuildContext context) {
    final api = ApiClient.shared!;
    return FutureBuilder<Uint8List>(
      future: api.fetchPhoto(photoKey),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError || bytes == null || bytes.isEmpty) {
          return CircleAvatar(
            radius: radius,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(initial, style: style),
          );
        }
        return CircleAvatar(
          radius: radius,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundImage: MemoryImage(bytes),
          onForegroundImageError: (_, _) {},
          child: Text(initial, style: style),
        );
      },
    );
  }
}