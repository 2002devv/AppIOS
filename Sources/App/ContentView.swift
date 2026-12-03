import SwiftUI
import ReplayKit
import UIKit

struct ContentView: View {
    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.08, blue: 0.11).ignoresSafeArea()
            
            VStack(spacing: 24) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 64))
                    .foregroundColor(Color(red: 1.0, green: 0.62, blue: 0.11))
                
                Text("KirKingDom")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Cắm cáp USB vào PC, sau đó nhấn nút bên dưới để truyền màn hình trực tiếp lên KirKingDom App Player.")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                
                BroadcastPickerView()
                    .frame(width: 74, height: 74)
                    .background(Color(red: 1.0, green: 0.62, blue: 0.11).opacity(0.2))
                    .clipShape(Circle())
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Hướng dẫn kết nối KirKingDom:")
                        .fontWeight(.bold)
                        .foregroundColor(Color(red: 1.0, green: 0.62, blue: 0.11))
                    Text("• Bật AssistiveTouch trong Cài đặt > Trợ năng > Cảm ứng.")
                    Text("• Ghép đôi Bluetooth giữa PC và iPhone để điều khiển chuột/phím.")
                    Text("• Cài đặt file .ipa qua Sideloadly (không cần Jailbreak).")
                }
                .font(.caption)
                .foregroundColor(.white.opacity(0.85))
                .padding()
                .background(Color.white.opacity(0.06))
                .cornerRadius(12)
            }
        }
    }
}

struct BroadcastPickerView: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView {
        let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 74, height: 74))
        picker.preferredExtension = "com.kirkingdom.app.BroadcastExtension"
        picker.showsMicrophoneButton = false
        return picker
    }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}
