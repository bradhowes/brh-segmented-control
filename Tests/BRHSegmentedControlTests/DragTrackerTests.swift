#if canImport(Testing)

import CoreGraphics
import Testing
@testable import BRHSegmentedControl

@Suite("DragTracker")
struct DragTrackerTests {
  // Four segments, each 50 wide and 30 high, laid out horizontally starting at the origin.
  let count = 4
  let frames: [Int: CGRect] = Dictionary(uniqueKeysWithValues: (0..<4).map {
    ($0, CGRect(x: CGFloat($0) * 50, y: 0, width: 50, height: 30))
  })

  // Center point of the given segment
  func center(_ index: Int) -> CGPoint { CGPoint(x: frames[index]!.midX, y: frames[index]!.midY) }

  @Test func heightMultiplier() {
    #expect(DragTracker.Dragging.start.heightMultiplier == 0)
    #expect(DragTracker.Dragging.done.heightMultiplier == 0)
    #expect(DragTracker.Dragging.nothing.heightMultiplier == 2)
    #expect(DragTracker.Dragging.indicator.heightMultiplier == 100_000)
  }

  @Test func segmentIndexHitTesting() {
    #expect(DragTracker.segmentIndex(at: center(2), in: frames, heightMultiplier: 0) == 2)
    #expect(DragTracker.segmentIndex(at: CGPoint(x: 75, y: 50), in: frames, heightMultiplier: 0) == nil)
    #expect(DragTracker.segmentIndex(at: CGPoint(x: 75, y: 50), in: frames, heightMultiplier: 1) == 1)
    #expect(DragTracker.segmentIndex(at: CGPoint(x: 500, y: 15), in: frames, heightMultiplier: 100) == nil)
    #expect(DragTracker.segmentIndex(at: center(0), in: [:], heightMultiplier: 0) == nil)
  }

  @Test func showIndicator() {
    #expect(DragTracker(pendingIndex: 1).showIndicator(selectedIndex: 1, count: count))
    #expect(!DragTracker(pendingIndex: -1).showIndicator(selectedIndex: -1, count: count))
    #expect(!DragTracker(pendingIndex: 4).showIndicator(selectedIndex: 4, count: count))
    // Touching a segment when nothing is selected does not show the indicator until the touch ends
    #expect(!DragTracker(pendingIndex: 2, dragging: .nothing).showIndicator(selectedIndex: -1, count: count))
    #expect(DragTracker(pendingIndex: 2, dragging: .nothing).showIndicator(selectedIndex: 1, count: count))
  }

  @Test func indicatorIndex() {
    #expect(DragTracker(pendingIndex: 2).indicatorIndex(selectedIndex: 1) == 2)
    #expect(DragTracker(pendingIndex: 2, dragging: .indicator).indicatorIndex(selectedIndex: 1) == 2)
    #expect(DragTracker(pendingIndex: 2, dragging: .nothing).indicatorIndex(selectedIndex: 1) == 1)
  }

  @Test func segmentStateWhenNotTouchingOtherSegment() {
    let tracker = DragTracker(pendingIndex: 1)
    #expect(tracker.segmentState(for: 0, selectedIndex: 1) == .none)
    #expect(tracker.segmentState(for: 1, selectedIndex: 1) == .selected)
  }

  @Test func segmentStateWhenTouchingOtherSegment() {
    let tracker = DragTracker(pendingIndex: 2, dragging: .nothing)
    #expect(tracker.segmentState(for: 0, selectedIndex: 1) == .none)
    #expect(tracker.segmentState(for: 1, selectedIndex: 1) == .selected)
    #expect(tracker.segmentState(for: 2, selectedIndex: 1) == .touched)
    // Touching the selected segment does not dim it
    #expect(DragTracker(pendingIndex: 1, dragging: .nothing).segmentState(for: 1, selectedIndex: 1) == .selected)
  }

  @Test func selectedIndexChanged() {
    var tracker = DragTracker(pendingIndex: 1)
    tracker.selectedIndexChanged(to: 3)
    #expect(tracker.pendingIndex == 3)
    #expect(tracker.dragging == .done)
  }

  @Test func tapOnUnselectedSegment() {
    var tracker = DragTracker(pendingIndex: 1)
    let newSelection = tracker.dragEnded(location: center(3), frames: frames, selectedIndex: 1, count: count)
    #expect(newSelection == 3)
    #expect(tracker == DragTracker(pendingIndex: 3, dragging: .done))
  }

  @Test func tapOnSelectedSegment() {
    var tracker = DragTracker(pendingIndex: 1)
    let newSelection = tracker.dragEnded(location: center(1), frames: frames, selectedIndex: 1, count: count)
    #expect(newSelection == 1)
    #expect(tracker == DragTracker(pendingIndex: 1, dragging: .done))
  }

  @Test func touchInUnselectedSegmentDimsIt() {
    var tracker = DragTracker(pendingIndex: 1)
    tracker.dragMovement(location: center(2), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 2, dragging: .nothing))
    #expect(tracker.segmentState(for: 2, selectedIndex: 1) == .touched)
  }

  @Test func dragOutOfUnselectedSegmentCancels() {
    var tracker = DragTracker(pendingIndex: 1)
    tracker.dragMovement(location: center(2), frames: frames, selectedIndex: 1, count: count)
    // Still within twice the segment height so the touch remains pending
    tracker.dragMovement(location: CGPoint(x: 125, y: 80), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker.pendingIndex == 2)
    // Too far away -- revert to the selected index
    tracker.dragMovement(location: CGPoint(x: 125, y: 200), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 1, dragging: .nothing))
    let newSelection = tracker.dragEnded(location: CGPoint(x: 125, y: 200), frames: frames, selectedIndex: 1,
                                         count: count)
    #expect(newSelection == 1)
    #expect(tracker.dragging == .done)
  }

  @Test func dragFromUnselectedSegmentToAnother() {
    var tracker = DragTracker(pendingIndex: 0)
    tracker.dragMovement(location: center(2), frames: frames, selectedIndex: 0, count: count)
    tracker.dragMovement(location: center(3), frames: frames, selectedIndex: 0, count: count)
    #expect(tracker == DragTracker(pendingIndex: 3, dragging: .nothing))
    // Indicator stays on the selected segment while dragging
    #expect(tracker.indicatorIndex(selectedIndex: 0) == 0)
    #expect(tracker.dragEnded(location: center(3), frames: frames, selectedIndex: 0, count: count) == 3)
  }

  @Test func dragIndicator() {
    var tracker = DragTracker(pendingIndex: 1)
    tracker.dragMovement(location: center(1), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 1, dragging: .indicator))
    tracker.dragMovement(location: center(2), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker.pendingIndex == 2)
    #expect(tracker.indicatorIndex(selectedIndex: 1) == 2)
    // Moving far away vertically does not cancel an indicator drag
    tracker.dragMovement(location: CGPoint(x: 175, y: 5_000), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 3, dragging: .indicator))
    // Moving past the ends keeps the last segment visited
    tracker.dragMovement(location: CGPoint(x: 500, y: 15), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker.pendingIndex == 3)
    #expect(tracker.dragEnded(location: CGPoint(x: 500, y: 15), frames: frames, selectedIndex: 1, count: count) == 3)
    #expect(tracker.dragging == .done)
  }

  @Test func touchOutsideOfSegmentsWaits() {
    var tracker = DragTracker(pendingIndex: 1)
    tracker.dragMovement(location: CGPoint(x: 75, y: 100), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 1, dragging: .start))
    // Once the touch enters a segment the kind of drag is decided
    tracker.dragMovement(location: center(1), frames: frames, selectedIndex: 1, count: count)
    #expect(tracker.dragging == .indicator)
  }

  @Test func touchOutsideOfSegmentsAndEnd() {
    var tracker = DragTracker(pendingIndex: 1)
    let newSelection = tracker.dragEnded(location: CGPoint(x: 75, y: 100), frames: frames, selectedIndex: 1,
                                         count: count)
    #expect(newSelection == 1)
    #expect(tracker == DragTracker(pendingIndex: 1, dragging: .done))
  }

  @Test func noInitialSelection() {
    var tracker = DragTracker(pendingIndex: -1)
    tracker.dragMovement(location: center(2), frames: frames, selectedIndex: -1, count: count)
    #expect(tracker == DragTracker(pendingIndex: 2, dragging: .nothing))
    #expect(!tracker.showIndicator(selectedIndex: -1, count: count))
    #expect(tracker.dragEnded(location: center(2), frames: frames, selectedIndex: -1, count: count) == 2)
  }

  @Test func noInitialSelectionCancelled() {
    var tracker = DragTracker(pendingIndex: -1)
    let newSelection = tracker.dragEnded(location: CGPoint(x: 75, y: 100), frames: frames, selectedIndex: -1,
                                         count: count)
    #expect(newSelection == nil)
    #expect(tracker == DragTracker(pendingIndex: -1, dragging: .done))
  }
}

#endif
