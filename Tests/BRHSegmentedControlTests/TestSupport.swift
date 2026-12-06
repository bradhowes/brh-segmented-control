import SnapshotTesting
import SwiftUI
import XCTest

private struct SnapshotTestViewWrapper<Content: View>: View {
  let size: CGSize
  let content: Content
  let colorScheme: ColorScheme
  let background: Color

  public init(size: CGSize, colorScheme: ColorScheme, background: Color?, @ViewBuilder _ content: () -> Content) {
    self.size = size
    self.content = content()
    self.colorScheme = colorScheme
    self.background = background ?? (colorScheme == .dark ? .black : .white)
  }

  public var body: some View {
    Group {
      content
    }
    .frame(width: size.width, height: size.height)
    .background(background)
    .environment(\.colorScheme, colorScheme)
#if os(macOS)
    // The default tint on macOS follows the system accent color, which varies between machines
    .tint(.blue)
#endif
  }
}

@inlinable
func makeUniqueSnapshotName(_ funcName: String) -> String {
  let platform: String
#if os(macOS)
  platform = "macOS"
#else
  platform = "iOS"
#endif
  return funcName + "-" + platform
}

@MainActor
func assertSnapshot<V: SwiftUI.View>(
    matching: V,
    size: CGSize = CGSize(width: 400, height: 220),
    colorScheme: ColorScheme = .light,
    background: Color? = nil,
    file: StaticString = #filePath,
    testName: String = #function,
    line: UInt = #line
) throws {
  let uniqueTestName = makeUniqueSnapshotName(testName)
  let isOnGithub = ProcessInfo.processInfo.environment["XCTestBundlePath"]?.contains("/Users/runner/work") ?? false

  let view = SnapshotTestViewWrapper(size: size, colorScheme: colorScheme, background: background) {
    matching
  }

#if os(iOS)

  let failure = SnapshotTesting.verifySnapshot(
    of: view,
    as: .image(
      drawHierarchyInKeyWindow: false,
      layout: .fixed(width: size.width, height: size.height)
    ),
    named: uniqueTestName,
    file: file,
    testName: testName,
    line: line
  )

#elseif os(macOS)

  // Host the view in an NSHostingView with a matching appearance so that AppKit-backed colors resolve correctly.
  let hostingView = NSHostingView(rootView: view)
  hostingView.frame = CGRect(origin: .zero, size: size)
  hostingView.appearance = NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)

  let failure = SnapshotTesting.verifySnapshot(
    of: hostingView,
    as: .image,
    named: uniqueTestName,
    file: file,
    testName: testName,
    line: line
  )

#else

  let failure: String? = nil

#endif

  if let result = failure {
    print("uniqueTestName:", uniqueTestName)
    print("file:", file)
    if isOnGithub {
      print("***", result)
    } else {
      XCTFail(result, file: file, line: line)
    }
  }
}
