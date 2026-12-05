import SwiftUI

/// Hiển thị trực quan sơ đồ phím Free Fire VN và điểm chạm thời gian thực từ PC
struct KeymapPreviewView: View {
    let profile: KirKeymapProfile
    let activeTouch: RemoteTouchEvent?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sơ đồ phím đang đồng bộ")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                Spacer()
                Text(profile.ProfileName)
                    .font(.caption.weight(.medium))
                    .foregroundColor(Color(red: 0.165, green: 0.498, blue: 1.0))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(red: 0.165, green: 0.498, blue: 1.0).opacity(0.16))
                    .cornerRadius(6)
            }

            HStack(spacing: 12) {
                StatPill(title: "Khoá chuột", value: profile.ToggleAimKey)
                StatPill(title: "Sens X / Y", value: String(format: "%.2f / %.2f", profile.SensitivityX, profile.SensitivityY))
                StatPill(title: "Tweaks", value: "\(profile.TweaksCode)")
            }

            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(red: 0.04, green: 0.045, blue: 0.065))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )

                    // Các nút keymap từ freefire_vn.json
                    ForEach(profile.Controls) { item in
                        let px = (item.X / 100.0) * geo.size.width
                        let py = (item.Y / 100.0) * geo.size.height

                        VStack(spacing: 2) {
                            Text(shortLabel(for: item))
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(item.type == "AimShoot"
                                            ? Color(red: 0.969, green: 0.698, blue: 0.110)
                                            : Color.white)
                                .cornerRadius(10)
                            Text(String(format: "%.0f%%, %.0f%%", item.X, item.Y))
                                .font(.system(size: 9))
                                .foregroundColor(.gray)
                        }
                        .position(x: min(max(px, 24), geo.size.width - 24),
                                  y: min(max(py, 18), geo.size.height - 18))
                    }

                    // Điểm chạm trực tiếp nhận từ PC
                    if let touch = activeTouch {
                        let tx = touch.normX * geo.size.width
                        let ty = touch.normY * geo.size.height
                        Circle()
                            .fill(Color(red: 0.133, green: 0.773, blue: 0.369).opacity(0.35))
                            .frame(width: 34, height: 34)
                            .overlay(
                                Circle()
                                    .stroke(Color(red: 0.133, green: 0.773, blue: 0.369), lineWidth: 2)
                            )
                            .position(x: tx, y: ty)
                    }
                }
            }
            .frame(height: 168)
        }
        .padding(14)
        .background(Color(red: 0.086, green: 0.098, blue: 0.137))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func shortLabel(for item: KirControlItem) -> String {
        if item.type == "Fire" { return "LMB" }
        if !item.Key.isEmpty { return item.Key }
        return item.type
    }
}

private struct StatPill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(.gray)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.04))
        .cornerRadius(8)
    }
}
