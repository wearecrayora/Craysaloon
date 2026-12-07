import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/cray_glass.dart';
import '../../core/ui/glass.dart';
import '../../core/ui/load_failed.dart';
import '../../core/ui/notice.dart';
import '../../core/ui/salon_mark.dart';
import '../../core/ui/skeleton.dart';
import '../../domain/banners/banners.dart';
import '../../domain/join/cray_api.dart';
import '../../l10n/app_localizations.dart';
import 'banners_providers.dart';

/// The owner's banners (0121): pictures on their customers' home screen, in
/// the order set here, between the dates set here. Up to five.
///
/// The size is said before anything is chosen - 1200 x 500 pixels, 12:5 - and
/// every picture is previewed in exactly the frame customers will see, so a
/// crop is a surprise to nobody.
class BannersScreen extends ConsumerWidget {
  const BannersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final banners = ref.watch(bannersProvider);
    final count = banners.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(title: const SalonTitle()),
      // The owner or a manager, as the database is (save_salon_banner).
      floatingActionButton: count >= 5 || !ref.watch(canEditCatalogueProvider)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => BannerEditor.open(context),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(l10n.bannersAdd),
            ),
      body: switch (banners) {
        AsyncValue(:final value?, hasValue: true) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Text(l10n.bannersTitle, style: text.headlineMedium),
            const SizedBox(height: 8),
            const _SizeGuide(),
            const SizedBox(height: 16),
            if (value.isEmpty)
              Text(l10n.bannersNone, style: text.bodyLarge)
            else
              for (final (i, b) in value.indexed) ...[
                _BannerTile(banner: b, first: i == 0, last: i == value.length - 1),
                const SizedBox(height: 16),
              ],
            if (count >= 5) Text(l10n.bannersMax, style: text.bodyMedium),
          ],
        ),
        AsyncValue(hasError: true) => LoadFailed(onRetry: () => ref.invalidate(bannersProvider)),
        _ => const SkeletonList(rows: 2, padding: EdgeInsets.all(16)),
      },
    );
  }
}

/// What to upload, said once, plainly.
class _SizeGuide extends StatelessWidget {
  const _SizeGuide();

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final g = CrayGlass.of(context);
    return GlassPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.aspect_ratio, color: g.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.bannersSizeTitle(kBannerWidth, kBannerHeight), style: text.titleMedium),
                const SizedBox(height: 4),
                Text(l10n.bannersSizeBody, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A banner, framed as customers see it, with what can be done to it.
class _BannerTile extends ConsumerWidget {
  const _BannerTile({required this.banner, required this.first, required this.last});

  final SalonBanner banner;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final live = banner.active &&
        (banner.startsAt == null || !banner.startsAt!.isAfter(now)) &&
        (banner.endsAt == null || banner.endsAt!.isAfter(now));
    final api = ref.read(bannersApiProvider);

    Future<void> move(int step) async {
      if (api == null) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        await api.moveBanner(banner.id, step);
        ref.invalidate(bannersProvider);
      } on CrayApiException {
        messenger.notice(l10n.saveFailed, kind: NoticeKind.problem);
      }
    }

    Future<void> remove() async {
      if (api == null) return;
      final sure = await showModalBottomSheet<bool>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.bannersDeleteAsk, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(l10n.bannersKeep),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(true),
                  icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  label: Text(l10n.bannersDelete),
                ),
              ],
            ),
          ),
        ),
      );
      if (sure != true || !context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        await api.deleteBanner(banner.id);
        ref.invalidate(bannersProvider);
        messenger.notice(l10n.bannersDeleted);
      } on CrayApiException {
        messenger.notice(l10n.saveFailed, kind: NoticeKind.problem);
      }
    }

    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BannerFrame(child: _NetImage(banner.imageUrl)),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                live ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 18,
                color: live ? CrayGlass.of(context).success : text.bodySmall?.color,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  [
                    live ? l10n.bannersLive : l10n.bannersNotLive,
                    if ((banner.title ?? '').isNotEmpty) banner.title!,
                  ].join(' · '),
                  style: text.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => BannerEditor.open(context, banner: banner),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.bannersEdit),
              ),
              IconButton(
                tooltip: l10n.bannersMoveUp,
                onPressed: first ? null : () => move(-1),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: l10n.bannersMoveDown,
                onPressed: last ? null : () => move(1),
                icon: const Icon(Icons.arrow_downward),
              ),
              IconButton(
                tooltip: l10n.bannersDelete,
                onPressed: remove,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The banner frame: 12:5, rounded - the shape customers see on home.
class BannerFrame extends StatelessWidget {
  const BannerFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final g = CrayGlass.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(g.radius + 4),
      child: AspectRatio(
        aspectRatio: kBannerAspect,
        child: ColoredBox(color: g.sunken, child: child),
      ),
    );
  }
}

/// Adding or changing a banner: the picture (previewed in its frame, with a
/// word if its shape is off), what a tap does, whether it shows, and when.
class BannerEditor extends ConsumerStatefulWidget {
  const BannerEditor({this.banner, super.key});

  final SalonBanner? banner;

  static Future<void> open(BuildContext context, {SalonBanner? banner}) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => BannerEditor(banner: banner)));

  @override
  ConsumerState<BannerEditor> createState() => _BannerEditorState();
}

class _BannerEditorState extends ConsumerState<BannerEditor> {
  late final _title = TextEditingController(text: widget.banner?.title ?? '');
  late BannerAction _action = widget.banner?.action ?? BannerAction.book;
  late bool _active = widget.banner?.active ?? true;
  late DateTime? _starts = widget.banner?.startsAt;
  late DateTime? _ends = widget.banner?.endsAt;
  Uint8List? _bytes;
  String? _shapeNote;
  String? _problem;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final l10n = AppL10n.of(context);
    final picked = await ref.read(imagePickProvider).pickBanner();
    if (picked == null || !mounted) return;
    final bytes = Uint8List.fromList(picked);
    if (bytes.length > kBannerMaxBytes) {
      setState(() => _problem = l10n.bannersTooBig);
      return;
    }
    String? note;
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final w = frame.image.width, h = frame.image.height;
      final ratio = w / h;
      if (w < 800 || (ratio - kBannerAspect).abs() / kBannerAspect > 0.1) {
        note = l10n.bannersShapeNote(w, h);
      }
    } catch (_) {
      note = null;
    }
    if (mounted) {
      setState(() {
        _bytes = bytes;
        _shapeNote = note;
        _problem = null;
      });
    }
  }

  Future<DateTime?> _date(DateTime? initial) => showDatePicker(
    context: context,
    initialDate: initial ?? DateTime.now(),
    firstDate: DateTime.now().subtract(const Duration(days: 1)),
    lastDate: DateTime.now().add(const Duration(days: 365)),
  );

  Future<void> _save() async {
    final api = ref.read(bannersApiProvider);
    if (api == null) return;
    final l10n = AppL10n.of(context);
    if (_bytes == null && widget.banner == null) {
      setState(() => _problem = l10n.bannersPickFirst);
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final url = _bytes == null ? widget.banner!.imageUrl : await api.uploadBannerImage(_bytes!);
      final refusal = await api.saveBanner(
        id: widget.banner?.id,
        imageUrl: url,
        title: _title.text.trim(),
        action: _action,
        active: _active,
        startsAt: _starts,
        endsAt: _ends == null ? null : DateTime(_ends!.year, _ends!.month, _ends!.day, 23, 59),
      );
      if (!mounted) return;
      if (refusal != null) {
        setState(() {
          _busy = false;
          _problem = switch (refusal) {
            BannerRefusal.dates => l10n.bannersBadDates,
            BannerRefusal.tooMany => l10n.bannersMax,
            BannerRefusal.readOnly => l10n.billingReadOnlyOther,
            _ => l10n.saveFailed,
          };
        });
        return;
      }
      ref.invalidate(bannersProvider);
      showNotice(context, l10n.bannersSaved);
      Navigator.of(context).pop();
    } on CrayApiException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _problem = e.kind == CrayErrorKind.network ? l10n.saveFailedOffline : l10n.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final ml = MaterialLocalizations.of(context);
    final g = CrayGlass.of(context);
    final picture = _bytes != null
        ? Image.memory(_bytes!, fit: BoxFit.cover)
        : widget.banner != null
        ? _NetImage(widget.banner!.imageUrl)
        : null;

    return Scaffold(
      appBar: AppBar(title: const SalonTitle()),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Text(
                  widget.banner == null ? l10n.bannersAdd : l10n.bannersEdit,
                  style: text.headlineMedium,
                ),
                const SizedBox(height: 8),
                const _SizeGuide(),
                const SizedBox(height: 16),
                // The frame customers will see; tap to choose or change.
                Pressable(
                  onTap: _busy ? null : _pick,
                  child: BannerFrame(
                    child: picture ??
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined, size: 40, color: g.ink),
                              const SizedBox(height: 8),
                              Text(l10n.bannersChoose, style: text.titleMedium),
                            ],
                          ),
                        ),
                  ),
                ),
                if (picture != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: _busy ? null : _pick,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(l10n.bannersChange),
                    ),
                  ),
                if (_shapeNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.crop, size: 18, color: text.bodySmall?.color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_shapeNote!, style: text.bodySmall)),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  maxLength: 60,
                  decoration: InputDecoration(
                    labelText: l10n.bannersTitleLabel,
                    hintText: l10n.bannersTitleHint,
                    helperText: l10n.bannersTitleHelp,
                    helperMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<BannerAction>(
                  initialValue: _action,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.bannersActionLabel),
                  items: [
                    for (final a in BannerAction.values)
                      DropdownMenuItem(value: a, child: Text(bannerActionLabel(l10n, a))),
                  ],
                  onChanged: (a) => setState(() => _action = a ?? BannerAction.none),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  title: Text(l10n.bannersShow),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await _date(_starts);
                          if (d != null) setState(() => _starts = d);
                        },
                        child: Text(
                          _starts == null ? l10n.bannersFromNow : l10n.bannersFrom(ml.formatShortDate(_starts!)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final d = await _date(_ends);
                          if (d != null) setState(() => _ends = d);
                        },
                        child: Text(
                          _ends == null ? l10n.bannersNoEnd : l10n.bannersUntil(ml.formatShortDate(_ends!)),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_starts != null || _ends != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () => setState(() {
                        _starts = null;
                        _ends = null;
                      }),
                      child: Text(l10n.bannersClearDates),
                    ),
                  ),
                if (_problem != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_problem!, style: text.bodyMedium)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: g.bar,
              border: Border(top: BorderSide(color: g.line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? '…' : l10n.bannersSave),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String bannerActionLabel(AppL10n l10n, BannerAction a) => switch (a) {
  BannerAction.none => l10n.bannerActionNone,
  BannerAction.book => l10n.bannerActionBook,
  BannerAction.bookings => l10n.bannerActionBookings,
  BannerAction.walletAdd => l10n.bannerActionWallet,
  BannerAction.refer => l10n.bannerActionRefer,
  BannerAction.search => l10n.bannerActionSearch,
};

/// Where a banner's tap goes, for the customer's home.
void openBannerAction(BuildContext context, BannerAction a) => switch (a) {
  BannerAction.none => null,
  BannerAction.book => context.go('/book'),
  BannerAction.bookings => context.go('/bookings'),
  BannerAction.walletAdd => context.push('/wallet/add'),
  BannerAction.refer => context.push('/refer'),
  BannerAction.search => context.push('/search'),
};

/// The salon's banners on the customer's home: swiped, never moving by
/// themselves (a picture that slides away mid-look is one nobody sees), with a
/// dot for each. A banner whose picture fails to load is skipped quietly.
class BannerCarousel extends ConsumerStatefulWidget {
  const BannerCarousel({super.key});

  @override
  ConsumerState<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends ConsumerState<BannerCarousel> {
  final _page = PageController();
  int _at = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(bannersProvider).value ?? const [];
    if (list.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, c) => SizedBox(
              height: c.maxWidth / kBannerAspect,
              child: PageView.builder(
                controller: _page,
                itemCount: list.length,
                onPageChanged: (i) => setState(() => _at = i),
                itemBuilder: (context, i) {
                  final b = list[i];
                  return Semantics(
                    label: b.title,
                    image: true,
                    button: b.action != BannerAction.none,
                    child: Pressable(
                      onTap: b.action == BannerAction.none
                          ? null
                          : () => openBannerAction(context, b.action),
                      scale: 0.98,
                      child: BannerFrame(
                        child: Image.network(
                          b.imageUrl,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (list.length > 1) ...[
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < list.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _at ? 16 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _at ? scheme.primary : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A banner picture from the brand bucket - or, offline or broken, a quiet
/// picture mark in its place, never an error box.
class _NetImage extends StatelessWidget {
  const _NetImage(this.url);

  final String url;

  @override
  Widget build(BuildContext context) => Image.network(
    url,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    errorBuilder: (context, _, _) => Center(
      child: Icon(Icons.image_outlined, size: 32, color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}
