/// Banners an owner or manager puts on their customers' home screen (0121).
///
/// The size the owner is told to upload, and the frame every banner is shown
/// in: 1200 x 500 pixels, 12:5. A banner of another shape is shown cropped to
/// fill this frame, never stretched - the editor previews exactly that crop.
library;

const kBannerWidth = 1200;
const kBannerHeight = 500;
const kBannerAspect = kBannerWidth / kBannerHeight;

/// The upload limit the brand Worker enforces (join/src/worker.ts).
const kBannerMaxBytes = 1500000;

/// What a tap on a banner does: nothing, or one of the app's own places.
enum BannerAction { none, book, bookings, walletAdd, refer, search }

BannerAction bannerActionFrom(String? s) => switch (s) {
  'book' => BannerAction.book,
  'bookings' => BannerAction.bookings,
  'wallet_add' => BannerAction.walletAdd,
  'refer' => BannerAction.refer,
  'search' => BannerAction.search,
  _ => BannerAction.none,
};

String bannerActionCode(BannerAction a) => switch (a) {
  BannerAction.none => 'none',
  BannerAction.book => 'book',
  BannerAction.bookings => 'bookings',
  BannerAction.walletAdd => 'wallet_add',
  BannerAction.refer => 'refer',
  BannerAction.search => 'search',
};

class SalonBanner {
  const SalonBanner({
    required this.id,
    required this.imageUrl,
    this.title,
    this.action = BannerAction.none,
    this.active = true,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final String imageUrl;
  final String? title;
  final BannerAction action;
  final bool active;
  final DateTime? startsAt;
  final DateTime? endsAt;
}

/// Why a banner was not saved.
enum BannerRefusal { image, dates, tooMany, readOnly, notFound }

abstract interface class BannersApi {
  /// The salon's banners, in their order. Owners and managers get every one;
  /// everyone else only those live now (the database decides).
  Future<List<SalonBanner>> banners();

  /// Puts the image in the salon's folder of the brand bucket and returns its
  /// public address. The salon comes from the session, never from here.
  Future<String> uploadBannerImage(List<int> bytes);

  /// New when [id] is null. Null when saved, otherwise why not.
  Future<BannerRefusal?> saveBanner({
    String? id,
    required String imageUrl,
    String? title,
    BannerAction action = BannerAction.none,
    bool active = true,
    DateTime? startsAt,
    DateTime? endsAt,
  });

  Future<void> deleteBanner(String id);

  /// -1 earlier, +1 later.
  Future<void> moveBanner(String id, int step);
}
