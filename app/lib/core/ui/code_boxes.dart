import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/join/join_code.dart';
import '../theme/cray_glass.dart';
import '../theme/motion.dart';

/// What a code box accepts.
enum CodeKind {
  /// An SMS code: digits only.
  digits,

  /// The six characters of a salon code, from the join alphabet (no 0/O,
  /// 1/I/L). A pasted "CRAY-AB2C3D" lands as "AB2C3D".
  joinCode,
}

/// One box per character - the code as people see it on the SMS or the QR
/// poster. One real text field sits over the boxes, invisible, so typing,
/// pasting, the keyboard's own code suggestion and a screen reader all work as
/// on any field; the boxes only draw what it holds. Six separate fields would
/// break every one of those.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({
    required this.controller,
    required this.label,
    this.onChanged,
    this.onComplete,
    this.kind = CodeKind.digits,
    this.length = 6,
    this.prefix,
    this.error = false,
    this.autofocus = false,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;

  /// Read by a screen reader, since the boxes themselves are pictures.
  final String label;
  final ValueChanged<String>? onChanged;

  /// Called once the last box is filled, and on the keyboard's done key.
  final ValueChanged<String>? onComplete;
  final CodeKind kind;
  final int length;

  /// Printed before the boxes and never typed - "CRAY-" for a salon code.
  final String? prefix;
  final bool error;
  final bool autofocus;
  final bool enabled;

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_redraw);
    _focus.addListener(_redraw);
  }

  @override
  void didUpdateWidget(CodeBoxes old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_redraw);
      widget.controller.addListener(_redraw);
    }
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final g = CrayGlass.of(context);
    final value = widget.controller.text;
    final n = widget.length;
    final glyph = text.headlineSmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final boxes = LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final box = math.min(56.0, (constraints.maxWidth - gap * (n - 1)) / n);
        final height = math.max(
          56.0,
          MediaQuery.textScalerOf(context).scale(32) + 16,
        );
        final at = math.min(value.length, n - 1);
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < n; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    // The size is set here, NOT on the AnimatedContainer: that
                    // would animate the width too, and when the space narrows
                    // (the keyboard opening) the boxes briefly keep their old,
                    // wider size and overflow the row (Sentry CRAYSALON-APP-2,
                    // 5px on a Galaxy A35). Only the border animates.
                    SizedBox(
                      width: box,
                      height: height,
                      child: AnimatedContainer(
                        duration: Motion.of(context, Motion.micro),
                        alignment: Alignment.center,
                        // Each character sits in a recessed well.
                        decoration: BoxDecoration(
                          color: g.sunken,
                          borderRadius: BorderRadius.circular(g.radius),
                          border: Border.all(
                            color: widget.error
                                ? scheme.error
                                : _focus.hasFocus && i == at
                                ? g.ink
                                : i < value.length
                                ? scheme.outline
                                : g.line,
                            width: _focus.hasFocus && i == at ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          i < value.length ? value[i] : '',
                          style: glyph,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Positioned.fill(
                child: Semantics(
                  label: widget.label,
                  child: Opacity(
                    opacity: 0,
                    alwaysIncludeSemantics: true,
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      enabled: widget.enabled,
                      showCursor: false,
                      enableSuggestions: false,
                      autocorrect: false,
                      keyboardType: widget.kind == CodeKind.digits
                          ? TextInputType.number
                          : TextInputType.visiblePassword,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      // iOS offers the code from Messages on the keyboard; some
                      // Android keyboards do the same.
                      autofillHints: widget.kind == CodeKind.digits
                          ? const [AutofillHints.oneTimeCode]
                          : null,
                      decoration: const InputDecoration.collapsed(
                        hintText: null,
                      ),
                      inputFormatters: [_CodeFormatter(widget.kind, n)],
                      onChanged: (v) {
                        widget.onChanged?.call(v);
                        if (v.length == n) {
                          HapticFeedback.selectionClick();
                          widget.onComplete?.call(v);
                        }
                      },
                      onSubmitted: (v) => widget.onComplete?.call(v),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    final prefix = widget.prefix;
    if (prefix == null) return boxes;
    return Row(
      children: [
        ExcludeSemantics(
          child: Text(
            prefix,
            style: text.titleMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: boxes),
      ],
    );
  }
}

/// Cleans BEFORE it cuts: a pasted "cray-ab2c3d" or "123 456" must arrive as
/// "AB2C3D" or "123456", not be truncated first and cleaned second.
class _CodeFormatter extends TextInputFormatter {
  _CodeFormatter(this.kind, this.length);

  final CodeKind kind;
  final int length;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue value,
  ) {
    var s = value.text.toUpperCase();
    if (kind == CodeKind.digits) {
      s = s.replaceAll(RegExp(r'\D'), '');
    } else {
      s = s.replaceAll(RegExp(r'[\s‐-―−-]'), '');
      if (s.startsWith('CRAY')) s = s.substring(4);
      s = s.split('').where(JoinCode.alphabet.contains).join();
    }
    if (s.length > length) s = s.substring(0, length);
    return TextEditingValue(
      text: s,
      selection: TextSelection.collapsed(offset: s.length),
    );
  }
}
