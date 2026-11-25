import Charts
import SwiftData
import SwiftUI

/// Rolling progress charts: characters known and cards reviewed over the last 7 days, 30 days or
/// 12 months.
struct ProgressCharts: View {
  enum Range: String, CaseIterable {
    case week = "Week", month = "Month", year = "Year"

    var caption: String {
      switch self {
      case .week: "Last 7 days"
      case .month: "Last 30 days"
      case .year: "Last 12 months"
      }
    }
  }

  struct Point: Identifiable {
    var date: Date
    var value: Int
    var id: Date { date }
  }

  @Query private var lessons: [LessonRecord]
  @Query(filter: #Predicate<NoteRecord> { $0.deckID == "master" && $0.kind == "character" }) private var characters: [NoteRecord]
  @AppStorage("progress.range") private var range = Range.week
  /// Re-reads the review history whenever a review is counted.
  @AppStorage(Stats.revealsKey) private var reveals = 0

  var body: some View {
    let known = knownPoints
    let reviewed = reviewedPoints
    let knownDomain = yDomain(known)
    Section {
      Picker("Range", selection: $range) {
        ForEach(Range.allCases, id: \.self) { Text($0.rawValue).tag($0) }
      }
      .pickerStyle(.segmented)

      VStack(alignment: .leading, spacing: 8) {
        header("Characters known", value: known.last?.value ?? 0, change: (known.last?.value ?? 0) - (known.first?.value ?? 0))
        Chart(known) { point in
          AreaMark(
            x: .value("Date", point.date, unit: unit),
            yStart: .value("Floor", knownDomain.lowerBound), yEnd: .value("Characters", point.value))
            .foregroundStyle(Theme.seal.opacity(0.12))
            .interpolationMethod(.monotone)
          LineMark(x: .value("Date", point.date, unit: unit), y: .value("Characters", point.value))
            .interpolationMethod(.monotone)
            .foregroundStyle(Theme.seal)
        }
        .chartYScale(domain: knownDomain)
        .chartXAxis { xAxis }
        .frame(height: 150)
      }
      .padding(.vertical, 4)

      VStack(alignment: .leading, spacing: 8) {
        header("Cards reviewed", value: reviewed.reduce(0) { $0 + $1.value }, change: nil)
        Chart(reviewed) { point in
          BarMark(x: .value("Date", point.date, unit: unit), y: .value("Cards", point.value))
            .foregroundStyle(Theme.ink.opacity(0.75))
            .cornerRadius(1)
        }
        .chartXAxis { xAxis }
        .frame(height: 150)
      }
      .padding(.vertical, 4)
    } header: {
      InkHeader("走势", "Over time")
    } footer: {
      Text(range.caption).foregroundStyle(Theme.faded)
    }
    .cardRows()
  }

  private func header(_ title: String, value: Int, change: Int?) -> some View {
    HStack(alignment: .firstTextBaseline) {
      Text(title).font(.subheadline).foregroundStyle(Theme.faded)
      Spacer()
      Text(value.formatted()).font(.headline.monospacedDigit())
      if let change, change > 0 {
        Text("+\(change)").font(.subheadline.monospacedDigit()).foregroundStyle(.tint)
      }
    }
  }

  private var unit: Calendar.Component { range == .year ? .month : .day }

  @AxisContentBuilder private var xAxis: some AxisContent {
    switch range {
    case .week:
      AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true) }
    case .month:
      AxisMarks(values: .stride(by: .day, count: 7)) { _ in
        AxisGridLine()
        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
      }
    case .year:
      AxisMarks(values: .stride(by: .month, count: 2)) { _ in AxisValueLabel(format: .dateTime.month(.narrow), centered: true) }
    }
  }

  private func yDomain(_ points: [Point]) -> ClosedRange<Int> {
    let low = points.map(\.value).min() ?? 0
    let high = points.map(\.value).max() ?? 0
    // Leaves room around a flat line so small gains are still visible.
    let pad = max(5, (high - low) / 5)
    return max(0, low - pad)...(high + pad)
  }

  /// The start of each day (or month) shown, oldest first, ending today.
  private var buckets: [Date] {
    let calendar = Calendar.current
    let today = calendar.startOfDay(for: Date())
    switch range {
    case .week, .month:
      let count = range == .week ? 7 : 30
      return (0..<count).reversed().map { calendar.date(byAdding: .day, value: -$0, to: today)! }
    case .year:
      let thisMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!
      return (0..<12).reversed().map { calendar.date(byAdding: .month, value: -$0, to: thisMonth)! }
    }
  }

  private var reviewedPoints: [Point] {
    _ = reveals
    let source = range == .year ? History.months : History.days
    return buckets.map { date in
      Point(date: date, value: source[range == .year ? History.monthKey(date) : History.dayKey(date)] ?? 0)
    }
  }

  /// Worked out from lessons, so nothing extra is stored. Characters from before the first lesson
  /// count from the start.
  private var knownPoints: [Point] {
    let added = lessons.compactMap { lesson -> (String, Int)? in
      guard let body = try? JSONDecoder().decode(LessonBody.self, from: Data(lesson.body.utf8)) else { return nil }
      return (lesson.date, body.characters.count)
    }
    let base = max(0, characters.count - added.reduce(0) { $0 + $1.1 })
    let calendar = Calendar.current
    return buckets.map { start in
      // Counts everything introduced up to the end of this day or month.
      let end = calendar.date(byAdding: range == .year ? .month : .day, value: 1, to: start)!
      let last = History.dayKey(calendar.date(byAdding: .day, value: -1, to: end)!)
      return Point(date: start, value: base + added.filter { $0.0 <= last }.reduce(0) { $0 + $1.1 })
    }
  }
}
