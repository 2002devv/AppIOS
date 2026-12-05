import ReplayKit
import CoreImage
import UIKit

final class SampleHandler: RPBroadcastSampleHandler {
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var lastFrameTimestamp: CFTimeInterval = 0

    private static let appGroupId = "group.com.thich1minhf.kirkingdom"
    private static let settingsFileName = "stream_settings.json"
    private static let frameFileName = "latest_frame.jpg"
    private static let darwinFrameNotification = "com.thich1minhf.kirkingdom.newframe" as CFString
    private static let darwinBroadcastStopNotification = "com.thich1minhf.kirkingdom.broadcaststop" as CFString

    private struct LocalStreamConfig: Codable {
        var targetFps: Int = 60
        var maxDimension: Int = 1280
        var jpegQuality: Double = 0.65
    }

    private func sharedDirectory() -> URL {
        if let groupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupId) {
            return groupUrl
        }
        return FileManager.default.temporaryDirectory
    }

    private func loadConfig() -> LocalStreamConfig {
        let url = sharedDirectory().appendingPathComponent(Self.settingsFileName)
        if let data = try? Data(contentsOf: url),
           let cfg = try? JSONDecoder().decode(LocalStreamConfig.self, from: data) {
            return cfg
        }
        return LocalStreamConfig()
    }

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        lastFrameTimestamp = 0
    }

    override func broadcastFinished() {
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(Self.darwinBroadcastStopNotification),
            nil,
            nil,
            true
        )
    }

    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video,
              let imageBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        let cfg = loadConfig()
        let minInterval = 1.0 / Double(max(cfg.targetFps, 15))
        let now = CACurrentMediaTime()
        if now - lastFrameTimestamp < minInterval {
            return
        }
        lastFrameTimestamp = now

        var ciImage = CIImage(cvPixelBuffer: imageBuffer)
        let extent = ciImage.extent
        let maxSide = max(extent.width, extent.height)
        let targetMax = CGFloat(max(cfg.maxDimension, 640))

        if maxSide > targetMax {
            let scale = targetMax / maxSide
            ciImage = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        }

        guard let cgImage = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return }
        let uiImage = UIImage(cgImage: cgImage)
        guard let jpegData = uiImage.jpegData(compressionQuality: CGFloat(cfg.jpegQuality)) else { return }

        let frameUrl = sharedDirectory().appendingPathComponent(Self.frameFileName)
        do {
            try jpegData.write(to: frameUrl, options: .atomic)
            CFNotificationCenterPostNotification(
                CFNotificationCenterGetDarwinNotifyCenter(),
                CFNotificationName(Self.darwinFrameNotification),
                nil,
                nil,
                true
            )
        } catch {
        }
    }
}
