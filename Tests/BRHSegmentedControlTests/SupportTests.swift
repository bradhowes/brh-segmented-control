#if canImport(Testing)

import SwiftUI
import Testing
@testable import BRHSegmentedControl

#if canImport(UIKit)
import UIKit
#endif

#if canImport(AppKit)
import AppKit
#endif

@Suite("Support")
struct SupportTests {

  @Test func defaultForegroundStyler() {
    func style(_ state: BRHSegmentedControlSupport.SegmentState) -> Color? {
      BRHSegmentedControlSupport.defaultForegroundStyler(state) as Any as? Color
    }
    #expect(style(.none) == Color.primary)
    #expect(style(.touched) == Color.secondary)
    #expect(style(.selected) == Color.primary)
  }

  @Test func indexTransformations() {
    #expect(0.asViewIndex == 0)
    #expect(3.asViewIndex == 6)
    #expect(0.asSegmentIndex == 0)
    #expect(6.asSegmentIndex == 3)
    // Divider view indices map to the segment on their left
    #expect(7.asSegmentIndex == 3)
    #expect(4.isSegmentIndex)
    #expect(!5.isSegmentIndex)
    for index in 0..<10 {
      #expect(index.asViewIndex.isSegmentIndex)
      #expect(index.asViewIndex.asSegmentIndex == index)
    }
  }
}

// Resolving AppKit-backed colors and appearances off the main thread can deadlock on macOS
@MainActor
@Suite("Color(light:dark:)")
struct ColorTests {
  let light = Color(red: 1.0, green: 0.0, blue: 0.0)
  let dark = Color(red: 0.0, green: 0.0, blue: 1.0)

  @Test func resolvesForColorScheme() throws {
    guard #available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *) else { return }
    let color = Color(light: light, dark: dark)
    var environment = EnvironmentValues()

    environment.colorScheme = .light
    #expect(color.resolve(in: environment) == light.resolve(in: environment))

    environment.colorScheme = .dark
    #expect(color.resolve(in: environment) == dark.resolve(in: environment))
  }

#if canImport(UIKit) && !os(watchOS)

  @Test func resolvesForUserInterfaceStyle() {
    let color = UIColor(Color(light: UIColor.red, dark: UIColor.blue))
    #expect(color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)) == UIColor.red)
    #expect(color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)) == UIColor.blue)
    #expect(color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .unspecified)) == UIColor.red)
  }

#endif

#if canImport(AppKit) && !targetEnvironment(macCatalyst)

  @Test(arguments: [
    (NSAppearance.Name.aqua, false),
    (.vibrantLight, false),
    (.accessibilityHighContrastAqua, false),
    (.accessibilityHighContrastVibrantLight, false),
    (.darkAqua, true),
    (.vibrantDark, true),
    (.accessibilityHighContrastDarkAqua, true),
    (.accessibilityHighContrastVibrantDark, true)
  ])
  func resolvesForAppearance(name: NSAppearance.Name, isDark: Bool) throws {
    let color = NSColor(Color(light: NSColor.red, dark: NSColor.blue))
    let appearance = try #require(NSAppearance(named: name))
    var resolved: NSColor?
    appearance.performAsCurrentDrawingAppearance {
      resolved = color.usingColorSpace(.sRGB)
    }
    let expected = (isDark ? NSColor.blue : NSColor.red).usingColorSpace(.sRGB)
    #expect(resolved == expected)
  }

#endif
}

#endif
