import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/image_pick.dart';
import '../../domain/banners/banners.dart';
import '../join/join_controller.dart' show crayApiProvider;

final bannersApiProvider = Provider<BannersApi?>((ref) {
  final api = ref.watch(crayApiProvider);
  return api is BannersApi ? api as BannersApi : null;
});

/// The salon's banners, in order. A failed read shows none rather than an
/// error on the home screen: a banner is never something anyone is waiting on.
final bannersProvider = FutureProvider<List<SalonBanner>>((ref) async {
  final api = ref.watch(bannersApiProvider);
  if (api == null) return const [];
  try {
    return await api.banners();
  } catch (_) {
    return const [];
  }
});

final imagePickProvider = Provider<ImagePick>((ref) => const PlatformImagePick());
