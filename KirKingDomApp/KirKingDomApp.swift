import SwiftUI

@main
struct KirKingDomApp: App {
    @StateObject private var tcpServer = UsbTcpServer()
    @StateObject private var ipcReceiver = BroadcastIpcReceiver()
    @StateObject private var hidBridge = HidBleBridge()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(tcpServer)
                .environmentObject(ipcReceiver)
                .environmentObject(hidBridge)
                .preferredColorScheme(.dark)
                .onAppear {
                    let settings = StreamSettings.loadFromSharedStorage()
                    settings.saveToSharedStorage()

                    ipcReceiver.onFrameReady = { [weak tcpServer] jpegData in
                        tcpServer?.sendVideoFrame(jpegData)
                    }
                    tcpServer.onTouchEvent = { [weak hidBridge] touchEvent in
                        hidBridge?.forwardTouch(touchEvent)
                    }

                    ipcReceiver.startMonitoring()
                    tcpServer.start(port: settings.port)
                }
        }
    }
}
