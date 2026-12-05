import SwiftUI
import ReplayKit

struct ContentView: View {
    @EnvironmentObject var tcpServer: UsbTcpServer
    @EnvironmentObject var ipcReceiver: BroadcastIpcReceiver
    @EnvironmentObject var hidBridge: HidBleBridge

    @State private var settings = StreamSettings.loadFromSharedStorage()
    @State private var showSettings = false

    var body: some View {
        ZStack {
            Color(red: 0.055, green: 0.063, blue: 0.090).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    headerBar
                    usbBridgeCard
                    screenBroadcastCard
                    hidHardwareCard
                    KeymapPreviewView(
                        profile: tcpServer.activeProfile,
                        activeTouch: tcpServer.activeTouch
                    )
                }
                .padding(16)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView(settings: $settings) {
                tcpServer.start(port: settings.port)
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            Image("KirLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 34, height: 34)
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("KirKingDom")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                    Text("v7.1")
                        .font(.caption2.bold())
                        .foregroundColor(Color(red: 0.165, green: 0.498, blue: 1.0))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.165, green: 0.498, blue: 1.0).opacity(0.18))
                        .cornerRadius(5)
                }
                Text("Owner: thich1minhf • iOS USB & HID Bridge")
                    .font(.caption)
                    .foregroundColor(.gray)
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(10)
            }
        }
    }

    private var usbBridgeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle()
                    .fill(tcpServer.isClientConnected
                          ? Color(red: 0.133, green: 0.773, blue: 0.369)
                          : (tcpServer.isListening ? Color.orange : Color.red))
                    .frame(width: 10, height: 10)

                Text(tcpServer.isClientConnected ? "PC Đã Kết Nối" : "Cổng Cầu Nối USB / TCP")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)

                Spacer()

                Text("PORT \(settings.port)")
                    .font(.caption.monospaced().bold())
                    .foregroundColor(.gray)
            }

            Text(tcpServer.clientEndpointText)
                .font(.caption)
                .foregroundColor(tcpServer.isClientConnected
                                 ? Color(red: 0.133, green: 0.773, blue: 0.369)
                                 : .gray)

            HStack(spacing: 12) {
                Label("\(ipcReceiver.currentFps) FPS", systemImage: "speedometer")
                Label("\(tcpServer.packetsReceived) gói chạm", systemImage: "hand.tap.fill")
                Spacer()
                Button(tcpServer.isListening ? "Khởi động lại" : "Bật cổng") {
                    tcpServer.start(port: settings.port)
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color(red: 0.165, green: 0.498, blue: 1.0))
                .cornerRadius(7)
            }
            .font(.caption)
            .foregroundColor(.gray)
        }
        .padding(14)
        .background(Color(red: 0.086, green: 0.098, blue: 0.137))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var screenBroadcastCard: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Phản chiếu màn hình (ReplayKit)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)

                Text(ipcReceiver.isBroadcasting
                     ? "Đang truyền hình ảnh (\(ipcReceiver.lastFrameBytes / 1024) KB/frame)"
                     : "Nhấn nút bên phải và chọn KirKingDom Screen")
                    .font(.caption)
                    .foregroundColor(ipcReceiver.isBroadcasting
                                     ? Color(red: 0.133, green: 0.773, blue: 0.369)
                                     : .gray)
            }

            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.165, green: 0.498, blue: 1.0).opacity(0.2))
                    .frame(width: 54, height: 54)
                BroadcastPickerRepresentable()
                    .frame(width: 54, height: 54)
            }
        }
        .padding(14)
        .background(Color(red: 0.086, green: 0.098, blue: 0.137))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private var hidHardwareCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mạch phần cứng HID (BLE / ESP32-S3)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Text(hidBridge.isConnected
                     ? "Đã ghép nối: \(hidBridge.connectedDeviceName)"
                     : hidBridge.bluetoothStateText)
                    .font(.caption)
                    .foregroundColor(hidBridge.isConnected
                                     ? Color(red: 0.133, green: 0.773, blue: 0.369)
                                     : .gray)
            }

            Spacer()

            Button(hidBridge.isConnected ? "Ngắt" : (hidBridge.isScanning ? "Đang quét..." : "Quét HID")) {
                if hidBridge.isConnected {
                    hidBridge.disconnect()
                } else {
                    hidBridge.startScan()
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(hidBridge.isConnected ? Color.red.opacity(0.75) : Color.white.opacity(0.1))
            .cornerRadius(8)
        }
        .padding(14)
        .background(Color(red: 0.086, green: 0.098, blue: 0.137))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}

struct BroadcastPickerRepresentable: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 54, height: 54))
        picker.preferredExtension = "com.thich1minhf.kirkingdom.broadcast"
        picker.showsMicrophoneButton = false
        return picker
    }

    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
