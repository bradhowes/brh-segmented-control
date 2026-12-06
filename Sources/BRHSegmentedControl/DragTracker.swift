// Copyright © 2026 Brad Howes. All rights reserved.

import CoreGraphics

/**
 Interaction state for a `BRHSegmentedControl`. This holds the logic that reacts to touch movements and decides which
 segment is pending and how each segment should be styled. It is kept separate from the view so that it can be tested
 without rendering anything.

 All indices here are segment indices (0..<count), not view indices.
 */
internal struct DragTracker: Equatable {

  internal enum Dragging {
    case start      // start of a dragging gesture
    case indicator  // dragging started in the selected segment
    case nothing    // dragging started in elsewhere
    case done       // end of a dragging gesture

    // Multiplier to grow a segment's frame's height. If not dragging indicator, allow for moving out of rectangle to
    // cancel a pending change, but if dragging the indicator then there is no cancelling.
    var heightMultiplier: CGFloat {
      switch self {
      case .indicator: return 100_000.0 // Large enough so that dragging does not 'cancel'
      case .nothing: return 2.0         // Cancel pending change if distance is twice height of segemnt
      default: return 0                 // No multiple for initial hit testing
      }
    }
  }

  // The new selected segment. Updated via drag movements. Once a drag is done, the value it holds will be used to
  // update the `selectedIndex` value.
  internal var pendingIndex: Int
  internal var dragging: Dragging = .done

  internal init(pendingIndex: Int, dragging: Dragging = .done) {
    self.pendingIndex = pendingIndex
    self.dragging = dragging
  }

  internal func isValid(_ index: Int, count: Int) -> Bool { index >= 0 && index < count }

  // Handle initial state where nothing is selected
  internal func showIndicator(selectedIndex: Int, count: Int) -> Bool {
    isValid(pendingIndex, count: count) && (dragging != .nothing || isValid(selectedIndex, count: count))
  }

  /**
   Obtain the segment index that the selection indicator should be positioned at. When the drag started outside of the
   selected segment, the indicator stays put until the drag is done.
   */
  internal func indicatorIndex(selectedIndex: Int) -> Int {
    dragging == .nothing ? selectedIndex : pendingIndex
  }

  internal func segmentState(for index: Int, selectedIndex: Int) -> BRHSegmentedControlSupport.SegmentState {
    if case .nothing = dragging {
      if pendingIndex == index && pendingIndex != selectedIndex {
        return .touched
      }
      return selectedIndex == index ? .selected : .none
    }
    return pendingIndex == index ? .selected : .none
  }

  /**
   Synchronize with a change to the selected index made outside of the control.
   */
  internal mutating func selectedIndexChanged(to newValue: Int) {
    pendingIndex = newValue
  }

  /**
   Update state for a drag location. There are three state changes we are interested in:

   - dragging the indicator to a new location
   - dragging in an unselected segment to dim the segment's title and make the segment's index pending
   - dragging out of an unselected segment to undim and cancel the pending index

   - parameter location: the current location of the touch
   - parameter frames: the frames of the segments, keyed by segment index
   - parameter selectedIndex: the current selected index of the control
   - parameter count: the number of segments in the control
   */
  internal mutating func dragMovement(
    location: CGPoint,
    frames: [Int: CGRect],
    selectedIndex: Int,
    count: Int
  ) {
    if dragging == .done {
      dragging = .start
    }

    if dragging == .start {
      // Wait until the touch is within a segment to decide what kind of drag this is.
      guard let segmentIndex = Self.segmentIndex(at: location, in: frames, heightMultiplier: 0) else { return }
      dragging = pendingIndex == segmentIndex && isValid(pendingIndex, count: count) ? .indicator : .nothing
    }

    if let segmentIndex = Self.segmentIndex(at: location, in: frames, heightMultiplier: dragging.heightMultiplier) {
      // This either moves the indicator or dims a segment's label depending on dragging state
      pendingIndex = segmentIndex
    } else if dragging == .nothing {
      // Revert an index change since the touch moved too far away from segment.
      pendingIndex = selectedIndex
    }
  }

  /**
   Finish a drag gesture.

   - parameter location: the final location of the touch
   - parameter frames: the frames of the segments, keyed by segment index
   - parameter selectedIndex: the current selected index of the control
   - parameter count: the number of segments in the control
   - returns: the index to use for the new selected index, or nil if there is no valid selection
   */
  internal mutating func dragEnded(
    location: CGPoint,
    frames: [Int: CGRect],
    selectedIndex: Int,
    count: Int
  ) -> Int? {
    // Process the final location -- for a quick tap this may be the only location that is seen.
    dragMovement(location: location, frames: frames, selectedIndex: selectedIndex, count: count)
    dragging = .done
    return isValid(pendingIndex, count: count) ? pendingIndex : nil
  }

  /**
   Locate the segment containing the given location, expanding each segment's frame vertically by the given multiple
   of its height.
   */
  internal static func segmentIndex(at location: CGPoint, in frames: [Int: CGRect], heightMultiplier: CGFloat) -> Int? {
    frames.first { _, frame in
      frame.insetBy(dx: 0, dy: -frame.height * heightMultiplier).contains(location)
    }?.key
  }
}
