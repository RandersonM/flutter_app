import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
// Developed by Randerson Mayllon
// Copyright © 2022.

import 'package:flutter/material.dart';
import 'package:opfan/shared/widgets/atoms/universal_image.dart';

class CircleAvatarAtom extends StatelessWidget {
  final String? imageUrl;
  final double radius;
  final IconData? fallbackIcon;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const CircleAvatarAtom({
    super.key,
    this.imageUrl,
    this.radius = 20.0,
    this.fallbackIcon = PhosphorIconsRegular.user,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = isLoadableImageUrl(imageUrl);
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Theme.of(context).colorScheme.primary,
      foregroundColor:
          foregroundColor ?? Theme.of(context).colorScheme.onPrimary,
      backgroundImage: hasImage ? NetworkImage(imageUrl!.trim()) : null,
      child: hasImage ? null : Icon(fallbackIcon),
    );
  }
}
