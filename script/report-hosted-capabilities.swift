import AppKit
import AVFoundation
import CoreGraphics

// Inventory only. Never requests a permission or starts a device.
let cameras = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera, .external],
                                               mediaType: .video, position: .unspecified).devices
let report: [String: Any] = [
    "os": ProcessInfo.processInfo.operatingSystemVersionString,
    "screens": NSScreen.screens.map { ["width": $0.frame.width, "height": $0.frame.height, "scale": $0.backingScaleFactor] },
    "cameraCount": cameras.count,
    "cameraAuthorization": AVCaptureDevice.authorizationStatus(for: .video).rawValue,
    "microphoneAuthorization": AVCaptureDevice.authorizationStatus(for: .audio).rawValue,
    "screenCapturePreflight": CGPreflightScreenCaptureAccess()
]
let data = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
print(String(decoding: data, as: UTF8.self))
