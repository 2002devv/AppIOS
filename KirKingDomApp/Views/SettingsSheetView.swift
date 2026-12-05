import SwiftUI

struct SettingsSheetView: View {
    @Binding var settings: StreamSettings
    let onApply: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var portText: String = "27015"

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Kết nối USB / TCP Bridge")) {
                    HStack {
                        Text("Cổng TCP (usbmuxd)")
                        Spacer()
                        TextField("27015", text: $portText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                    }
                }

                Section(header: Text("Chất lượng phản chiếu màn hình")) {
                    Picker("Tốc độ khung hình (FPS)", selection: $settings.targetFps) {
                        Text("30 FPS").tag(30)
                        Text("60 FPS").tag(60)
                        Text("90 FPS").tag(90)
                        Text("120 FPS").tag(120)
                    }

                    Picker("Độ phân giải tối đa", selection: $settings.maxDimension) {
                        Text("720p (Tiết kiệm pin)").tag(1280)
                        Text("1080p (Full HD)").tag(1920)
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Chất lượng nén JPEG")
                            Spacer()
                            Text("\(Int(settings.jpegQuality * 100))%")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $settings.jpegQuality, in: 0.35...0.90, step: 0.05)
                    }
                }

                Section(header: Text("Hướng dẫn kết nối nhanh với PC")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Cắm cáp USB iPhone vào PC Windows và mở KirKingDom.exe.")
                        Text("2. Mở cổng chuyển tiếp USB: iproxy 27015 27015 (hoặc kết nối chung mạng Wi-Fi).")
                        Text("3. Nhấn nút Phát màn hình trên ứng dụng và chọn KirKingDom Screen.")
                    }
                    .font(.footnote)
                    .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Cài đặt KirKingDom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Lưu") {
                        if let p = UInt16(portText), p >= 1024 {
                            settings.port = p
                        }
                        settings.saveToSharedStorage()
                        onApply()
                        dismiss()
                    }
                }
            }
            .onAppear {
                portText = String(settings.port)
            }
        }
    }
}
