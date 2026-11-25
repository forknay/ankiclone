import CoreText
import SwiftUI
import UIKit

/// 宣纸 rice paper and ink: warm paper, black ink and a vermilion seal as the one strong colour.
/// The app always uses this light look, even in dark mode.
enum Theme {
  static let paper = Color(red: 0.957, green: 0.933, blue: 0.886)  // #F4EEE2
  static let card = Color(red: 0.984, green: 0.969, blue: 0.937)  // #FBF7EF
  static let rule = Color(red: 0.851, green: 0.804, blue: 0.722)  // #D9CDB8
  static let ink = Color(red: 0.165, green: 0.141, blue: 0.125)  // #2A2420
  static let faded = Color(red: 0.541, green: 0.482, blue: 0.408)  // #8A7B68
  static let seal = Color(red: 0.710, green: 0.212, blue: 0.169)  // #B5362B
  static let ochre = Color(red: 0.722, green: 0.478, blue: 0.169)  // #B87A2B
  static let jade = Color(red: 0.243, green: 0.420, blue: 0.353)  // #3E6B5A
  static let indigo = Color(red: 0.247, green: 0.341, blue: 0.494)  // #3F577E

  /// Registers the bundled Noto Serif SC fonts and styles the UIKit navigation bars to match.
  static func install() {
    for name in ["NotoSerifSC-Regular", "NotoSerifSC-SemiBold"] {
      if let url = Bundle.main.url(forResource: name, withExtension: "otf") {
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
      }
    }
    let bar = UINavigationBarAppearance()
    bar.configureWithTransparentBackground()
    bar.backgroundColor = UIColor(paper)
    bar.shadowColor = UIColor(rule)
    let ink = UIColor(Self.ink)
    bar.largeTitleTextAttributes = [.font: UIFont(name: "NotoSerifSC-SemiBold", size: 32) ?? .boldSystemFont(ofSize: 32), .foregroundColor: ink]
    bar.titleTextAttributes = [.font: UIFont(name: "NotoSerifSC-SemiBold", size: 17) ?? .boldSystemFont(ofSize: 17), .foregroundColor: ink]
    UINavigationBar.appearance().standardAppearance = bar
    UINavigationBar.appearance().compactAppearance = bar
    let edge = UINavigationBarAppearance()
    edge.configureWithTransparentBackground()
    edge.largeTitleTextAttributes = bar.largeTitleTextAttributes
    edge.titleTextAttributes = bar.titleTextAttributes
    UINavigationBar.appearance().scrollEdgeAppearance = edge
    UISegmentedControl.appearance().selectedSegmentTintColor = UIColor(card)
    UISegmentedControl.appearance().backgroundColor = UIColor(rule).withAlphaComponent(0.35)
  }
}

extension Font {
  /// Noto Serif SC (宋体 print style, simplified forms). Characters outside the bundled common set
  /// fall back to PingFang automatically.
  static func hanzi(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "NotoSerifSC-SemiBold" : "NotoSerifSC-Regular", size: size)
  }
}

/// A small square red seal with one character, like a 印章 stamp.
struct Seal: View {
  var text = "字"
  var size: CGFloat = 30

  var body: some View {
    Text(text)
      .font(.hanzi(size * 0.6, bold: true))
      .foregroundStyle(Theme.card)
      .frame(width: size, height: size)
      .background(Theme.seal, in: .rect(cornerRadius: size * 0.1))
      .accessibilityHidden(true)
  }
}

/// Section header with a Chinese label before the English one, e.g. "今日 · Latest lesson".
struct InkHeader: View {
  let chinese: String
  let english: String

  init(_ chinese: String, _ english: String) {
    self.chinese = chinese
    self.english = english
  }

  var body: some View {
    HStack(spacing: 6) {
      Rectangle().fill(Theme.seal).frame(width: 3, height: 12)
      Text(chinese).font(.hanzi(13, bold: true)).foregroundStyle(Theme.ink)
      Text("·").foregroundStyle(Theme.faded)
      Text(english)
    }
    .font(.footnote)
    .foregroundStyle(Theme.faded)
    .textCase(nil)
  }
}

extension View {
  /// Paper background behind a List or ScrollView.
  func paperBackground() -> some View {
    scrollContentBackground(.hidden).background(Theme.paper)
  }

  /// Row background for list sections.
  func cardRows() -> some View {
    listRowBackground(Theme.card)
  }
}

/// The 田字格 practice grid drawn behind a character: a square with dashed centre lines.
struct TianGrid: View {
  var body: some View {
    GeometryReader { geometry in
      let size = geometry.size
      ZStack {
        Rectangle().stroke(Theme.seal.opacity(0.55), lineWidth: 1)
        Path { path in
          path.move(to: CGPoint(x: size.width / 2, y: 0))
          path.addLine(to: CGPoint(x: size.width / 2, y: size.height))
          path.move(to: CGPoint(x: 0, y: size.height / 2))
          path.addLine(to: CGPoint(x: size.width, y: size.height / 2))
        }
        .stroke(Theme.seal.opacity(0.3), style: StrokeStyle(lineWidth: 0.75, dash: [3, 3]))
      }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}
