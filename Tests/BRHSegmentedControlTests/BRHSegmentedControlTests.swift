import SnapshotTesting
import SwiftUI
import XCTest
@testable import BRHSegmentedControl

final class BRHSegmentedControlTests: XCTestCase {
  let recordingMode: SnapshotTestingConfiguration.Record = .failed

  @MainActor
  func testInitWithInvalidSelectedIndex() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = -1
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4
      )
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  @MainActor
  func testInitWithCountLight() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4
      )
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  @MainActor
  func testInitWithCountDark() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4
      )
      try assertSnapshot(matching: view, colorScheme: .dark)
    }
  }

  @MainActor
  func testInitWithLabelsLight() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        labels: ["one", "two", "three"]
      )
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  @MainActor
  func testInitWithLabelsDark() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        labels: ["one", "two", "three"]
      )
      try assertSnapshot(matching: view, colorScheme: .dark)
    }
  }

  @MainActor
  func testInitWithBuilderLight() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4, builder: { index in
          Text("Seg \(index + 1)")
        })
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  @MainActor
  func testInitWithBuilderDark() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 0
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }), count: 4) { index in
          Text("Seg \(index + 1)")
        }
      try assertSnapshot(matching: view, colorScheme: .dark)
    }
  }

  @MainActor
  func testSegmentForegroundStylerLight() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 1
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4, styler: { state in
          switch state {
          case .selected: return Color.green
          case .touched: return .yellow
          case .none: return .orange
          }
        })
#if swift(>=6.0)
        .disableAnimations(true)
#endif
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  @MainActor
  func testSegmentForegroundStylerDark() async throws {
    try withSnapshotTesting(record: recordingMode) {
      var selectedIndex = 1
      let view = BRHSegmentedControl(
        selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
        count: 4, styler: { state in
          switch state {
          case .selected: return Color.green
          case .touched: return .yellow
          case .none: return .orange
          }
        })
#if swift(>=6.0)
        .disableAnimations(true)
#endif
      try assertSnapshot(matching: view, colorScheme: .dark)
    }
  }

  @MainActor
  private func makeTrackedControl(selectedIndex: Int, tracker: DragTracker) -> some View {
    var selectedIndex = selectedIndex
    return BRHSegmentedControl(
      selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
      count: 4, styler: { state in
        switch state {
        case .selected: return Color.green
        case .touched: return .yellow
        case .none: return .orange
        }
      })
    .initialTracker(tracker)
#if swift(>=6.0)
    .disableAnimations(true)
#endif
  }

  // Touching an unselected segment dims it while the indicator stays on the selected segment
  @MainActor
  func testTouchedSegment() async throws {
    try withSnapshotTesting(record: recordingMode) {
      let view = makeTrackedControl(selectedIndex: 1, tracker: DragTracker(pendingIndex: 3, dragging: .nothing))
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  // Touching the selected segment shrinks the indicator
  @MainActor
  func testTouchedIndicator() async throws {
    try withSnapshotTesting(record: recordingMode) {
      let view = makeTrackedControl(selectedIndex: 1, tracker: DragTracker(pendingIndex: 1, dragging: .indicator))
      try assertSnapshot(matching: view, colorScheme: .light)
    }
  }

  // Dragging the indicator moves it to the pending segment before the selection changes
  @MainActor
  func testDraggedIndicator() async throws {
    try withSnapshotTesting(record: recordingMode) {
      let view = makeTrackedControl(selectedIndex: 1, tracker: DragTracker(pendingIndex: 2, dragging: .indicator))
      try assertSnapshot(matching: view, colorScheme: .dark)
    }
  }

//  @MainActor
//  func DISABLE_testInspectionUsage() async throws {
//    var selectedIndex = 1
//    let sut = BRHSegmentedControl(
//      selectedIndex: Binding(get: { selectedIndex }, set: { selectedIndex = $0 }),
//      count: 2
//    )
//    let control = try sut.inspect().find(ViewType.HStack.self)
//    XCTAssertNoThrow(try control.gesture(DragGesture.self))
//    ViewHosting.host(view: sut)
//  }

  @MainActor
  func testPreviewRenderLight() async throws {
    try withSnapshotTesting(record: recordingMode) {
      let view = PreviewContent()
      try assertSnapshot(matching: view, size: CGSize(width: 400, height: 400), colorScheme: .light)
    }
  }

  @MainActor
  func testPreviewRenderDark() async throws {
    try withSnapshotTesting(record: recordingMode) {
      let view = PreviewContent()
      try assertSnapshot(matching: view, size: CGSize(width: 400, height: 400), colorScheme: .dark)
    }
  }
}
