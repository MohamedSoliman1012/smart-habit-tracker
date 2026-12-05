import 'dart:ui';

import 'package:flutter/material.dart';

/// A frosted app bar.
///
/// The app bars are transparent so the background gradient shows through.
/// Without a backdrop that meant scrolled content slid visibly under the
/// title. A soft blur behind a translucent tint keeps the glass look and
/// keeps the title readable.
PreferredSizeWidget glassAppBar(
  BuildContext context, {
  Widget? title,
  Widget? leading,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
  bool automaticallyImplyLeading = true,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return AppBar(
    title: title,
    leading: leading,
    actions: actions,
    bottom: bottom,
    automaticallyImplyLeading: automaticallyImplyLeading,
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    flexibleSpace: ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: ColoredBox(
          color: dark ? const Color(0x99101820) : const Color(0x99FFFFFF),
        ),
      ),
    ),
  );
}
