import 'package:flutter/material.dart';

import 'glass.dart';

/// A small 3D illustration for the places where DESIGN 2.7 puts delight:
/// empty states (always beside words and the action that fills them - never
/// an illustration with no next step, DESIGN 6.8) and the referral screen.
///
/// Never on money, consent or confirmation screens, never behind text, and
/// never in place of an icon: the app's icon set stays one outline family
/// (DESIGN 10). The art is fixed across salons, like the icon palette - it is
/// not themed, and the brand colour never tints it.
///
/// Icons8, 3D Fluency; licence and source in assets/illustrations/CREDITS.md.
enum Spot {
  calendar,
  search,
  qr,
  allClear,
  receipts,
  gift;

  String get asset => switch (this) {
        Spot.calendar => 'assets/illustrations/calendar.webp',
        Spot.search => 'assets/illustrations/search.webp',
        Spot.qr => 'assets/illustrations/qr.webp',
        Spot.allClear => 'assets/illustrations/inspection.webp',
        Spot.receipts => 'assets/illustrations/clipboard.webp',
        Spot.gift => 'assets/illustrations/gift.webp',
      };
}

class SpotArt extends StatelessWidget {
  const SpotArt(this.spot, {this.size = 112, this.alignment = AlignmentDirectional.centerStart, super.key});

  final Spot spot;
  final double size;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    // Decorative: the words beside it say everything, so a screen reader
    // skips it.
    return ExcludeSemantics(
      child: Align(
        alignment: alignment,
        child: Appear(
          child: Image.asset(
            spot.asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            // A missing file must never break an empty state.
            errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
          ),
        ),
      ),
    );
  }
}
