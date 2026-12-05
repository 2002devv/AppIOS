import Foundation

final class BroadcastIpcReceiver: ObservableObject {
    @Published private(set) var isBroadcasting = false
    @Published private(set) var currentFps: Int = 0
    @Published private(set) var lastFrameBytes: Int = 0

    var onFrameReady: ((Data) -> Void)?

    private var frameCounter = 0
    private var fpsTimer: Timer?
    private var lastModifiedDate: Date?
    private var pollTimer: Timer?

    init() {
        registerDarwinObservers()
    }

    deinit {
        stopMonitoring()
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterRemoveEveryObserver(center, Unmanaged.passUnretained(self).toOpaque())
    }

    func startMonitoring() {
        stopMonitoring()

        fpsTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.currentFps = self.frameCounter
            if self.frameCounter == 0 && self.isBroadcasting {
                // Giữ trạng thái nếu extension vừa khởi động, tự tắt nếu quá 3 giây không có khung hình
            }
            self.frameCounter = 0
        }

        // Fallback polling tốc độ cao (120Hz) phòng trường hợp sideload free ID chặn Darwin notify
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            self?.checkSharedFrameFile()
        }
    }

    func stopMonitoring() {
        fpsTimer?.invalidate()
        fpsTimer = nil
        pollTimer?.invalidate()
        pollTimer = nil
    }

    private func registerDarwinObservers() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = Unmanaged.passUnretained(self).toOpaque()

        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let receiver = Unmanaged<BroadcastIpcReceiver>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    receiver.checkSharedFrameFile()
                }
            },
            StreamSettings.darwinFrameNotification,
            nil,
            .deliverImmediately
        )

        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let receiver = Unmanaged<BroadcastIpcReceiver>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    receiver.isBroadcasting = false
                    receiver.currentFps = 0
                }
            },
            StreamSettings.darwinBroadcastStopNotification,
            nil,
            .deliverImmediately
        )
    }

    func checkSharedFrameFile() {
        let frameUrl = StreamSettings.sharedContainerDirectory()
            .appendingPathComponent(StreamSettings.frameFileName)

        guard let attrs = try? FileManager.default.attributesOfItem(atPath: frameUrl.path),
              let modDate = attrs[.modificationDate] as? Date else {
            return
        }

        if let prev = lastModifiedDate, modDate <= prev {
            if Date().timeIntervalSince(prev) > 2.5 && isBroadcasting {
                isBroadcasting = false
                currentFps = 0
            }
            return
        }

        guard let data = try? Data(contentsOf: frameUrl), !data.isEmpty else { return }
        lastModifiedDate = modDate
        lastFrameBytes = data.count
        frameCounter += 1
        if !isBroadcasting {
            isBroadcasting = true
        }
        onFrameReady?(data)
    }
}
