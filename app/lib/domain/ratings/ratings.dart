/// Visit ratings (0128): a private star rating after every visit, and a public
/// review link offered to EVERY customer who rates - never only to the happy
/// ones. Review gating is against Google's policy and against the spirit of
/// BIS IS 19000:2022 on online consumer reviews (PRD 10.6).
library;

/// The latest unrated visit from the last two weeks, if there is one.
class RatingPrompt {
  const RatingPrompt({
    required this.visitId,
    required this.completedAt,
    required this.services,
    required this.staff,
  });

  final String visitId;
  final DateTime? completedAt;

  /// "Haircut, Beard trim". Empty for a visit with no service line.
  final String services;

  /// The stylist's name, or null when nobody was assigned.
  final String? staff;
}

enum RatingRefusal { stars, length, notFound, tooLate, alreadyRated }

/// The answer to a rating: a refusal, or the salon's public review link (null
/// when the owner has not set one). The link is the same for one star and five.
class RatingResult {
  const RatingResult({this.refusal, this.reviewUrl});

  final RatingRefusal? refusal;
  final String? reviewUrl;

  bool get ok => refusal == null;
}

class RecentRating {
  const RecentRating({
    required this.name,
    required this.stars,
    required this.comment,
    required this.at,
  });

  final String name;
  final int stars;
  final String? comment;
  final DateTime? at;
}

class RatingSummary {
  const RatingSummary({
    required this.count,
    required this.average,
    required this.low,
    required this.reviewUrl,
    required this.recent,
  });

  final int count;

  /// One decimal, from the server. Null when nobody has rated yet.
  final double? average;

  /// Ratings of three stars or fewer: the ones the owner should read.
  final int low;
  final String? reviewUrl;
  final List<RecentRating> recent;
}

abstract interface class RatingApi {
  /// The customer's own latest unrated visit, or null.
  Future<RatingPrompt?> myRatingPrompt();

  Future<RatingResult> rateVisit(String visitId, int stars, String? comment);

  /// Owner and manager.
  Future<RatingSummary> ratingSummary({int days = 90});

  /// Owner only. Null on success, otherwise the reason (`bad_url`, ...).
  Future<String?> setReviewUrl(String? url);
}
