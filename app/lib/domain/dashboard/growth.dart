/// Who is due, what earns, and the win-back offer (0127).
///
/// Every figure is the server's. The due list is every plan's; the insights
/// and win-back are Growth's and Pro's, and the server refuses them on Starter
/// whatever the app shows.
library;

class DueCustomer {
  const DueCustomer({
    required this.id,
    required this.name,
    required this.phone,
    required this.lastVisitAt,
    required this.dueOn,
    required this.daysOverdue,
    required this.state,
    required this.visits,
  });

  final String id;
  final String name;

  /// What the counter dials. Null for a customer the salon has no number for.
  final String? phone;
  final DateTime? lastVisitAt;
  final DateTime? dueOn;
  final int daysOverdue;

  /// `due` (gap is up), `soon` (within a week) or `lapsed` (past the win-back
  /// threshold).
  final String state;
  final int visits;
}

class StylistRow {
  const StylistRow({
    required this.name,
    required this.visits,
    required this.revenuePaise,
    required this.tipsPaise,
  });

  /// Empty for visits nobody was assigned to.
  final String name;
  final int visits;
  final int revenuePaise;
  final int tipsPaise;
}

class ItemRow {
  const ItemRow({required this.name, required this.count, required this.revenuePaise});

  final String name;
  final int count;
  final int revenuePaise;
}

class Insights {
  const Insights({
    required this.days,
    required this.byStylist,
    required this.topServices,
    required this.topAddOns,
    required this.visits,
    required this.visitsWithAddOn,
    required this.topCustomers,
    required this.winBackSent,
    required this.winBackReturned,
  });

  final int days;
  final List<StylistRow> byStylist;
  final List<ItemRow> topServices;
  final List<ItemRow> topAddOns;

  /// Completed visits in the window, and how many carried an add-on.
  final int visits;
  final int visitsWithAddOn;

  /// Name, visits and spend - [ItemRow.count] is the visit count.
  final List<ItemRow> topCustomers;
  final int winBackSent;
  final int winBackReturned;
}

enum WinBackRefusal { length, days, notInPlan, salonUnavailable }

abstract interface class GrowthApi {
  /// Owners and managers. Throws [CrayApiException] (forbidden) for anyone else.
  Future<List<DueCustomer>> dueCustomers();

  /// Growth and Pro. Throws [CrayApiException] when the plan does not carry it.
  Future<Insights> insights({int days = 30});

  /// The owner words the win-back offer; null turns it off. [days]: 30-365.
  Future<WinBackRefusal?> setWinBack(String? offer, int days);
}
