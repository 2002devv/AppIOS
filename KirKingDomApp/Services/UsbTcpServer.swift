import Foundation
import Network
import UIKit

/// Máy chủ TCP tốc độ cao trên cổng 27015 (tương thích usbmuxd / iproxy 27015 27015 và Wi-Fi LAN)
final class UsbTcpServer: ObservableObject {
    @Published private(set) var isListening = false
    @Published private(set) var isClientConnected = false
    @Published private(set) var clientEndpointText = "Đang chờ kết nối từ PC..."
    @Published private(set) var activeTouch: RemoteTouchEvent?
    @Published private(set) var packetsReceived: Int = 0
    @Published var activeProfile: KirKeymapProfile = .freeFireVnDefault

    var onTouchEvent: ((RemoteTouchEvent) -> Void)?

    private var listener: NWListener?
    private var activeConnection: NWConnection?
    private let networkQueue = DispatchQueue(label: "com.thich1minhf.kirkingdom.tcp", qos: .userInteractive)
    private var isSendingFrame = false

    func start(port: UInt16 = 27015) {
        stop()
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { return }

        do {
            let tcpOptions = NWProtocolTCP.Options()
            tcpOptions.noDelay = true
            tcpOptions.enableKeepalive = true
            let params = NWParameters(tls: nil, tcp: tcpOptions)
            params.allowLocalEndpointReuse = true

            let newListener = try NWListener(using: params, on: nwPort)
            newListener.service = NWListener.Service(name: "KirKingDom-iOS", type: "_kirkingdom._tcp")

            newListener.stateUpdateHandler = { [weak self] state in
                DispatchQueue.main.async {
                    switch state {
                    case .ready:
                        self?.isListening = true
                    case .failed, .cancelled:
                        self?.isListening = false
                    default:
                        break
                    }
                }
            }

            newListener.newConnectionHandler = { [weak self] conn in
                self?.acceptConnection(conn)
            }

            newListener.start(queue: networkQueue)
            self.listener = newListener
        } catch {
            DispatchQueue.main.async {
                self.isListening = false
                self.clientEndpointText = "Lỗi mở cổng \(port): \(error.localizedDescription)"
            }
        }
    }

    func stop() {
        activeConnection?.cancel()
        activeConnection = nil
        listener?.cancel()
        listener = nil
        DispatchQueue.main.async {
            self.isListening = false
            self.isClientConnected = false
            self.clientEndpointText = "Đã dừng máy chủ"
        }
    }

    func sendVideoFrame(_ jpegData: Data) {
        guard let conn = activeConnection, !isSendingFrame else { return }
        isSendingFrame = true

        // Đóng gói chuẩn: [4-byte UInt32 Little-Endian length][JPEG bytes]
        var length = UInt32(jpegData.count).littleEndian
        var packet = Data(capacity: 4 + jpegData.count)
        packet.append(Data(bytes: &length, count: 4))
        packet.append(jpegData)

        conn.send(content: packet, completion: .contentProcessed { [weak self] _ in
            self?.isSendingFrame = false
        })
    }

    private func acceptConnection(_ conn: NWConnection) {
        activeConnection?.cancel()
        activeConnection = conn
        isSendingFrame = false

        conn.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                switch state {
                case .ready:
                    self?.isClientConnected = true
                    self?.clientEndpointText = "Đã kết nối: \(conn.endpoint)"
                case .failed, .cancelled:
                    self?.isClientConnected = false
                    self?.clientEndpointText = "Mất kết nối với PC — đang chờ..."
                    self?.activeTouch = nil
                default:
                    break
                }
            }
        }

        conn.start(queue: networkQueue)
        receiveLoop(on: conn, buffer: Data())
    }

    private func receiveLoop(on conn: NWConnection, buffer existingBuffer: Data) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 16384) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            var buffer = existingBuffer
            if let data, !data.isEmpty {
                buffer.append(data)
                self.parseIncomingBuffer(&buffer)
            }

            if !isComplete && error == nil {
                self.receiveLoop(on: conn, buffer: buffer)
            } else {
                DispatchQueue.main.async {
                    self.isClientConnected = false
                    self.clientEndpointText = "Đang chờ kết nối từ PC..."
                }
            }
        }
    }

    private func parseIncomingBuffer(_ buffer: inout Data) {
        while !buffer.isEmpty {
            let opcode = buffer[buffer.startIndex]

            switch opcode {
            case KirPacketType.touch.rawValue:
                // Gói chạm chuẩn 11 bytes: [0x01][action: 1B][fingerId: 1B][normX: Float32LE][normY: Float32LE]
                guard buffer.count >= 11 else { return }
                let packet = buffer.prefix(11)
                buffer.removeFirst(11)

                let actionRaw = packet[packet.startIndex + 1]
                let fingerId = packet[packet.startIndex + 2]
                let xBits = packet.subdata(in: 3..<7).withUnsafeBytes { $0.load(as: UInt32.self) }
                let yBits = packet.subdata(in: 7..<11).withUnsafeBytes { $0.load(as: UInt32.self) }
                let normX = Double(Float(bitPattern: UInt32(littleEndian: xBits)))
                let normY = Double(Float(bitPattern: UInt32(littleEndian: yBits)))

                if let action = TouchPhaseAction(rawValue: actionRaw) {
                    let event = RemoteTouchEvent(
                        action: action,
                        fingerId: fingerId,
                        normX: min(max(normX, 0.0), 1.0),
                        normY: min(max(normY, 0.0), 1.0)
                    )
                    DispatchQueue.main.async {
                        self.packetsReceived += 1
                        self.activeTouch = (action == .up) ? nil : event
                        self.onTouchEvent?(event)
                    }
                }

            case KirPacketType.heartbeat.rawValue:
                // Gói ping 1 byte từ PC
                buffer.removeFirst(1)

            case KirPacketType.keymapSync.rawValue:
                // Gói đồng bộ keymap JSON từ KirKingDom PC: [0x03][UInt32LE jsonLen][JSON UTF-8]
                guard buffer.count >= 5 else { return }
                let lenBits = buffer.subdata(in: 1..<5).withUnsafeBytes { $0.load(as: UInt32.self) }
                let jsonLen = Int(UInt32(littleEndian: lenBits))
                guard jsonLen > 0, jsonLen < 512_000 else {
                    buffer.removeFirst(1)
                    continue
                }
                guard buffer.count >= 5 + jsonLen else { return }
                let jsonData = buffer.subdata(in: 5..<(5 + jsonLen))
                buffer.removeFirst(5 + jsonLen)

                if let profile = try? JSONDecoder().decode(KirKeymapProfile.self, from: jsonData) {
                    DispatchQueue.main.async {
                        self.activeProfile = profile
                    }
                }

            default:
                // Bỏ qua byte lạ để tự đồng bộ lại khung gói tin
                buffer.removeFirst(1)
            }
        }
    }
}
