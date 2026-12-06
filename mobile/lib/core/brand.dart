import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// AstroGaze brand assets, mirrored from `web/public/brand/` by
/// `web/scripts/brand-logo.py`. See DESIGN.md, "Brand mark".
///
/// The mark and lockup follow the surrounding text color, so night-vision mode
/// tints them red automatically.

/// Mark plus ASTROGAZE wordmark. Use in headers, the sign-in screen and
/// splash states. Keep it at least 96 logical pixels wide.
class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.height = 22, this.color});
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/astrogaze-lockup.svg',
    height: height,
    semanticsLabel: 'AstroGaze',
    colorFilter: ColorFilter.mode(
      color ?? DefaultTextStyle.of(context).style.color ?? Colors.white,
      BlendMode.srcIn,
    ),
  );
}

/// The eye-and-star mark on its own. Below 24 logical pixels it switches to the
/// small variant without the iris ring and sparkles, so it stays legible.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 24, this.color});
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    height < 24
        ? 'assets/brand/astrogaze-mark-small.svg'
        : 'assets/brand/astrogaze-mark.svg',
    height: height,
    semanticsLabel: 'AstroGaze',
    colorFilter: ColorFilter.mode(
      color ?? IconTheme.of(context).color ?? Colors.white,
      BlendMode.srcIn,
    ),
  );
}
