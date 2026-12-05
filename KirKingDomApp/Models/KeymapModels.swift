import Foundation

/// Tương thích trực tiếp với cấu trúc JSON của KirKingDom_BlueStacksUI_v7.1 (Keymaps/freefire_vn.json)
struct KirControlItem: Codable, Identifiable {
    var id: String = String(UUID().uuidString.prefix(6))
    var type: String
    var Key: String
    var DpadKeys: String?
    /// Tọa độ phần trăm (0.0 - 100.0) theo khung hình viewport
    var X: Double
    var Y: Double

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case type = "Type"
        case Key
        case DpadKeys
        case X
        case Y
    }

    init(id: String = String(UUID().uuidString.prefix(6)),
         type: String,
         key: String,
         dpadKeys: String? = nil,
         x: Double,
         y: Double) {
        self.id = id
        self.type = type
        self.Key = key
        self.DpadKeys = dpadKeys
        self.X = x
        self.Y = y
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? String(UUID().uuidString.prefix(6))
        self.type = (try? c.decode(String.self, forKey: .type)) ?? "Tap"
        self.Key = (try? c.decode(String.self, forKey: .Key)) ?? ""
        self.DpadKeys = try? c.decode(String.self, forKey: .DpadKeys)
        self.X = (try? c.decode(Double.self, forKey: .X)) ?? 50.0
        self.Y = (try? c.decode(Double.self, forKey: .Y)) ?? 50.0
    }
}

struct KirKeymapProfile: Codable {
    var ProfileName: String
    var ToggleAimKey: String
    var SensitivityX: Double
    var SensitivityY: Double
    var TweaksCode: Int
    var Controls: [KirControlItem]

    static let freeFireVnDefault = KirKeymapProfile(
        ProfileName: "Free Fire VN - Pro",
        ToggleAimKey: "F1",
        SensitivityX: 1.30,
        SensitivityY: 1.65,
        TweaksCode: 16450,
        Controls: [
            KirControlItem(type: "AimShoot", key: "F1", x: 43.55, y: 22.97),
            KirControlItem(type: "Fire", key: "Nhấp chuột trái", x: 75.16, y: 83.60)
        ]
    )
}
