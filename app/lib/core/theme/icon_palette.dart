import 'package:flutter/material.dart';

/// The colours action icons wear (27 Oct 2026, "more colourful icons").
///
/// A FIXED palette, like the status and chart colours - never the salon's
/// brand: every action keeps its colour in every salon's app, so Book is
/// always indigo and Add money always green, and a white-label brand never
/// clashes with them. Each tone has a deep shade for light mode and a light
/// one for dark, both asserted at 3:1 (WCAG 1.4.11, an icon) on the tinted key
/// or well they sit on - test/button_contrast_test.dart.
enum IconTone { indigo, emerald, orange, teal, pink, violet, blue, slate, amber, rose }

Color toneColor(IconTone tone, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (tone) {
    IconTone.indigo => dark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
    IconTone.emerald => dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
    IconTone.orange => dark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C),
    IconTone.teal => dark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
    IconTone.pink => dark ? const Color(0xFFF9A8D4) : const Color(0xFFBE185D),
    IconTone.violet => dark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
    IconTone.blue => dark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
    IconTone.slate => dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
    IconTone.amber => dark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
    IconTone.rose => dark ? const Color(0xFFFDA4AF) : const Color(0xFFBE123C),
  };
}

/// How much of the tone washes into the key or well behind its icon.
const kToneWash = 0.14;

/// A surface washed with a tone - the soft colour behind a coloured icon.
Color toneWash(Color surface, Color tone) => Color.lerp(surface, tone, kToneWash)!;
