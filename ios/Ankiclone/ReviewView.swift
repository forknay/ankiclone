import SchedulerCore
import SwiftData
import SwiftUI

struct ReviewView: View {
  let deckID: String?

  @Environment(\.modelContext) private var context
  @Environment(\.dismiss) private var dismiss
  @Environment(SyncEngine.self) private var sync
  @State private var current: CardRecord?
  @State private var note: NoteRecord?
  @State private var revealed = false
  @State private var remaining = QueueCounts()
  @State private var previews: [Grade: SchedulingState] = [:]
  @State private var loaded = false
  @State private var sinceLastSync = 0

  private let scheduler = FSRSScheduler()

  var body: some View {
    VStack(spacing: 0) {
      HStack {
        Button("Done", systemImage: "xmark") { dismiss() }.labelStyle(.iconOnly)
        Spacer()
        CountBadges(counts: remaining)
      }
      .padding()

      if let current, let note {
        ScrollView {
          CardFace(direction: current.direction, note: note, revealed: revealed)
        }
        controls(current)
      } else if loaded {
        Spacer()
        Seal(text: "完", size: 72)
        Text("All caught up").font(.title2.weight(.semibold)).padding(.top, 16)
        Button("Back to decks") { dismiss() }.padding(.top, 16)
        Spacer()
      } else {
        Spacer()
      }
    }
    .background(Theme.paper)
    .task { advance() }
  }

  @ViewBuilder
  private func controls(_ card: CardRecord) -> some View {
    Group {
      if revealed {
        HStack(spacing: 8) {
          ForEach(Grade.allCases, id: \.self) { grade in
            Button {
              answer(grade, card)
            } label: {
              VStack(spacing: 2) {
                Text(previews[grade].map { IntervalLabel.text(from: Date(), to: $0.due) } ?? "").font(.caption2)
                Text(grade.rawValue.capitalized).font(.subheadline.weight(.semibold))
              }
              .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .tint(grade.color)
            .foregroundStyle(grade.color)
          }
        }
      } else {
        Button {
          reveal()
        } label: {
          Text("Show answer").font(.headline).frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.borderedProminent)
        .tint(Theme.ink)
      }
    }
    .padding()
  }

  private func reveal() {
    guard let current else { return }
    previews = scheduler.previews(current.schedulingState, at: Date(), cardID: current.id)
    revealed = true
    Stats.recordReveal()
  }

  private func answer(_ grade: Grade, _ card: CardRecord) {
    let now = Date()
    let state = scheduler.next(card.schedulingState, grade: grade, at: now, cardID: card.id)
    card.schedulingState = state
    if grade == .again { card.agains += 1 }
    let cardID = card.id
    let held = (try? context.fetch(FetchDescriptor<CardRecord>(predicate: #Predicate { $0.heldBy == cardID }))) ?? []
    held.forEach { $0.heldBy = nil }
    if let data = try? JSONEncoder().encode(state) {
      context.insert(
        PendingReview(
          id: UUID().uuidString, cardID: card.id, grade: grade.rawValue, reviewedAt: now,
          typedAnswer: nil, stateData: data))
    }
    try? context.save()

    sinceLastSync += 1
    if sinceLastSync >= 20 {
      sinceLastSync = 0
      Task { await sync.sync(context) }
    }
    advance()
  }

  private func advance() {
    let descriptor: FetchDescriptor<CardRecord>
    if let deckID {
      descriptor = FetchDescriptor(predicate: #Predicate { $0.deckID == deckID })
    } else {
      descriptor = FetchDescriptor()
    }
    let cards = (try? context.fetch(descriptor)) ?? []
    // Burying looks at siblings in any deck, but a note's cards always share a deck.
    let now = Date()
    let queue = cards.map(\.queueCard)
    remaining = StudyQueue.counts(queue, now: now)
    revealed = false
    previews = [:]
    loaded = true

    guard let next = StudyQueue.next(queue, now: now), let card = cards.first(where: { $0.id == next.id }) else {
      current = nil
      note = nil
      return
    }
    let noteID = card.noteID
    note = try? context.fetch(FetchDescriptor<NoteRecord>(predicate: #Predicate { $0.id == noteID })).first
    current = card
  }
}

/// One card's prompt and, once revealed, its answer. Shared by reviews and endless practice.
struct CardFace: View {
  let direction: Direction
  let note: NoteRecord
  let revealed: Bool

  var body: some View {
    VStack(spacing: 20) {
      prompt
      if revealed { answer }
    }
    .frame(maxWidth: .infinity)
    .padding(.horizontal, 20)
    .padding(.vertical, 32)
    .background(Theme.card, in: .rect(cornerRadius: 8))
    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.rule, lineWidth: 0.5))
    .padding(.horizontal, 16)
    .padding(.top, 12)
  }

  /// Single characters sit in a 田字格 grid, like a copybook.
  private var isSingle: Bool { note.hanzi.count == 1 }

  private var hanziSize: CGFloat {
    switch note.kind {
    case "sentence": 34
    case "lookalike": 60
    default: 72
    }
  }

  @ViewBuilder
  private var prompt: some View {
    switch direction {
    case .zhToEn:
      Text(note.kind == "lookalike" ? note.hanzi.map(String.init).joined(separator: "  ") : note.hanzi)
        .font(.hanzi(hanziSize))
        .multilineTextAlignment(.center)
        .textSelection(.enabled)
        .frame(minWidth: isSingle ? 112 : nil, minHeight: isSingle ? 112 : nil)
        .background { if isSingle { TianGrid() } }
    case .enToZh:
      // The sound is given; the work is picturing the character. The meaning tells homophones apart.
      Text(note.pinyin).font(.largeTitle.weight(.semibold)).multilineTextAlignment(.center)
      Text(CardPrompt.english(note.english, hanzi: note.hanzi, pinyin: note.pinyin))
        .font(.title3)
        .foregroundStyle(Theme.faded)
        .multilineTextAlignment(.center)
    }
  }

  @ViewBuilder
  private var answer: some View {
    Divider()
    if note.kind == "lookalike" {
      VStack(alignment: .leading, spacing: 14) {
        ForEach(LookalikeMember.members(of: note), id: \.self) { member in
          HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text(member.hanzi).font(.hanzi(40))
            VStack(alignment: .leading, spacing: 2) {
              Text(member.pinyin).font(.title3)
              Text(member.english).foregroundStyle(Theme.faded)
            }
          }
        }
      }
    } else if direction == .enToZh {
      Text(note.hanzi).font(.hanzi(hanziSize)).multilineTextAlignment(.center)
        .frame(minWidth: isSingle ? 112 : nil, minHeight: isSingle ? 112 : nil)
        .background { if isSingle { TianGrid() } }
    } else {
      Text(note.pinyin).font(.title3).multilineTextAlignment(.center)
      Text(note.english).font(.title3).foregroundStyle(Theme.faded).multilineTextAlignment(.center)
    }
  }
}

extension Grade {
  fileprivate var color: Color {
    switch self {
    case .again: Theme.seal
    case .hard: Theme.ochre
    case .good: Theme.jade
    case .easy: Theme.indigo
    }
  }
}
