import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Round profile picture; shows a person icon when there is no photo.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.bytes, this.radius = 28});
  final Uint8List? bytes;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundImage: bytes == null ? null : MemoryImage(bytes!),
      child: bytes == null ? Icon(Icons.person, size: radius) : null,
    );
  }
}
