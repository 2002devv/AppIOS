import Foundation
import CoreGraphics

enum KirPacketType: UInt8 {
    case touch = 0x01
    case heartbeat = 0x02
    case keymapSync = 0x03
    case streamConfig = 0x04
}

enum TouchPhaseAction: UInt8 {
    case down = 0
    case up = 1
    case move = 2

    var label: String {
        switch self {
        case .down: return "DOWN"
        case .up: return "UP"
        case .move: return "MOVE"
        }
    }
}

struct RemoteTouchEvent: Identifiable {
    let id = UUID()
    let action: TouchPhaseAction
    let fingerId: UInt8
    let normX: Double
    let normY: Double
    let timestamp: Date = Date()
}

struct StreamSettings: Codable, Equatable {
    var port: UInt16 = 27015
    var targetFps: Int = 60
    var maxDimension: Int = 1280
    var jpegQuality: Double = 0.65

    static let appGroupId = "group.com.thich1minhf.kirkingdom"
    static let settingsFileName = "stream_settings.json"
    static let frameFileName = "latest_frame.jpg"
    static let darwinFrameNotification = "com.thich1minhf.kirkingdom.newframe" as CFString
    static let darwinBroadcastStopNotification = "com.thich1minhf.kirkingdom.broadcaststop" as CFString

    static func sharedContainerDirectory() -> URL {
        if let groupUrl = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
            return groupUrl
        }
        return FileManager.default.temporaryDirectory
    }

    func saveToSharedStorage() {
        let url = Self.sharedContainerDirectory().appendingPathComponent(Self.settingsFileName)
        if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func loadFromSharedStorage() -> StreamSettings {
        let url = sharedContainerDirectory().appendingPathComponent(settingsFileName)
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(StreamSettings.self, from: data) {
            return decoded
        }
        return StreamSettings()
    }
}

struct DeviceTelemetry: Codable {
    let app: String
    let version: String
    let owner: String
    let deviceName: String
    let iosVersion: String
    let batteryLevel: Int
    let streamFps: Int
    let isBroadcasting: Bool
    let hidConnected: Bool
}
