import Foundation

/// Lifetime study totals, kept on this iPhone. They survive app updates but not deleting the app.
enum Stats {
  static let revealsKey = "stats.reveals"
  static let secondsKey = "stats.seconds"

  static func recordReveal() {
    UserDefaults.standard.set(UserDefaults.standard.integer(forKey: revealsKey) + 1, forKey: revealsKey)
    History.record()
  }

  static func addTime(_ seconds: TimeInterval) {
    guard seconds > 0 else { return }
    UserDefaults.standard.set(UserDefaults.standard.double(forKey: secondsKey) + seconds, forKey: secondsKey)
  }

  /// Starts the counter from reviews done before it existed. Imported cards arrive with one rep
  /// already counted, so those are left out.
  static func backfillReveals(from cards: [CardRecord]) {
    guard UserDefaults.standard.object(forKey: revealsKey) == nil, !cards.isEmpty else { return }
    let imported = cards.filter { $0.id.hasPrefix("card-") && $0.id.hasSuffix("-zh") }.count
    let reps = cards.reduce(0) { $0 + $1.reps }
    UserDefaults.standard.set(max(0, reps - imported), forKey: revealsKey)
  }

  static func formatTime(_ seconds: TimeInterval) -> String {
    Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
  }
}

/// Reviews per day for the last 31 days and per month for the last 12, and nothing older: enough for
/// rolling week, month and year charts. Days are this iPhone's calendar days.
enum History {
  static let daysKey = "stats.history.days"
  static let monthsKey = "stats.history.months"
  static let seededKey = "stats.history.seeded"
  static let keptDays = 31
  static let keptMonths = 12

  /// yyyy-MM-dd in the local time zone (ISO 8601 formatting would use UTC).
  static func dayKey(_ date: Date) -> String {
    let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
  }
  static func monthKey(_ date: Date) -> String { String(dayKey(date).prefix(7)) }

  static var days: [String: Int] { UserDefaults.standard.dictionary(forKey: daysKey) as? [String: Int] ?? [:] }
  static var months: [String: Int] { UserDefaults.standard.dictionary(forKey: monthsKey) as? [String: Int] ?? [:] }

  static func record(_ date: Date = Date()) {
    var days = days, months = months
    days[dayKey(date), default: 0] += 1
    months[monthKey(date), default: 0] += 1
    save(days: days, months: months, now: date)
  }

  /// Starts the history once from the server's review log, keeping whichever count is higher where
  /// this iPhone already has some.
  static func seed(days serverDays: [String: Int], months serverMonths: [String: Int]) {
    var days = days, months = months
    days.merge(serverDays, uniquingKeysWith: max)
    months.merge(serverMonths, uniquingKeysWith: max)
    save(days: days, months: months, now: Date())
    UserDefaults.standard.set(true, forKey: seededKey)
  }

  static var isSeeded: Bool { UserDefaults.standard.bool(forKey: seededKey) }

  private static func save(days: [String: Int], months: [String: Int], now: Date) {
    let calendar = Calendar.current
    let oldestDay = dayKey(calendar.date(byAdding: .day, value: -(keptDays - 1), to: now)!)
    let oldestMonth = monthKey(calendar.date(byAdding: .month, value: -(keptMonths - 1), to: now)!)
    UserDefaults.standard.set(days.filter { $0.key >= oldestDay }, forKey: daysKey)
    UserDefaults.standard.set(months.filter { $0.key >= oldestMonth }, forKey: monthsKey)
  }
}
