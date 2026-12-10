import CoreGraphics

enum CaptureCoordinates {
    static func sample(time: Double, location: CGPoint, bounds: CGRect, occluded: Bool,
                       appearance: Int? = nil) -> CursorSample? {
        guard bounds.width.isFinite, bounds.height.isFinite, bounds.width > 0, bounds.height > 0,
              location.x.isFinite, location.y.isFinite, time.isFinite else { return nil }
        let visible = bounds.contains(location) && !occluded
        return CursorSample(time: time,
                            x: min(1, max(0, (location.x - bounds.minX) / bounds.width)),
                            y: min(1, max(0, (location.y - bounds.minY) / bounds.height)),
                            visible: visible, appearance: visible ? appearance : nil)
    }
}
