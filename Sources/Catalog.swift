import SwiftUI

enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case kinh, kinhtrong, suong, muc, quang, phienda, khay, gachbong, sonmai, suongmai, daytoc, thanchi, dan
    case ben, sapa, beca, tau, caphe, caurong, phoco, donglua, giangsinh, saigonmua, tet
    case hanoi, saigon, dienbien, hue, dalat, cyberpunk, deche, thaonguyen, khunglong, khonggian
    case laclong, trongdong, giong, aulac, haibatrung, bachdang, thanglong, champa, quangtrung, trieunguyen
    var id: String { rawValue }
}

/// Nhóm giao diện theo chủ đề, dùng chung cho Cài đặt và menu chuột phải.
enum ThemeGroup: String, CaseIterable, Identifiable {
    case diadiem = "Địa điểm", lichsu = "Lịch sử Việt Nam", thiennhien = "Thiên nhiên", doithuong = "Đời thường", letet = "Lễ Tết", pixel = "Pixel", thegioi = "Thế giới khác", nen = "Nền đơn giản", chatlieu = "Chất liệu"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .diadiem: tr(rawValue, "Places")
        case .lichsu: tr(rawValue, "Vietnamese History")
        case .thiennhien: tr(rawValue, "Nature")
        case .doithuong: tr(rawValue, "Everyday Life")
        case .letet: tr(rawValue, "Holidays")
        case .pixel: rawValue
        case .thegioi: tr(rawValue, "Other Worlds")
        case .nen: tr(rawValue, "Simple Backgrounds")
        case .chatlieu: tr(rawValue, "Materials")
        }
    }
    var ids: [ThemeID] {
        switch self {
        case .diadiem: [.hanoi, .sapa, .dienbien, .hue, .caurong, .dalat, .saigon, .saigonmua]      // từ Bắc vào Nam
        case .lichsu: [.laclong, .trongdong, .giong, .aulac, .haibatrung, .bachdang, .thanglong, .champa, .quangtrung, .trieunguyen]      // theo dòng thời gian
        case .thiennhien: [.ben, .beca, .suongmai, .thaonguyen]
        case .doithuong: [.caphe, .tau]
        case .letet: [.tet, .giangsinh]
        case .pixel: [.phoco, .donglua]
        case .thegioi: [.cyberpunk, .khonggian, .deche, .khunglong]
        case .nen: [.kinh, .kinhtrong, .suong, .muc, .quang]
        case .chatlieu: [.phienda, .khay, .gachbong, .sonmai, .thanchi, .daytoc, .dan]
        }
    }
}

struct TileLook { var fill: Color; var ink: Color; var sub: Color; var line: Color }
enum IconStyle { case normal, mono, pixel }

struct Theme {
    var id: ThemeID
    // The catalog is cached. Resolve its labels only when a view or menu needs them.
    var names: (vi: String, en: String)
    var notes: (vi: String, en: String)
    var name: String { tr(names.vi, names.en) }
    var note: String { tr(notes.vi, notes.en) }
    var scene = false            // nhập vai, có cảnh
    var ink: Color               // chấm, vạch, biểu tượng đầu dock
    var accent: Color
    var separator: Color
    var tile: TileLook
    var radius = 22.0
    var tileRadius = 13.0
    var scheme: ColorScheme? = .dark
    var panel: Color? = nil      // nền bảng mở ra
    var panelAccent: Color? = nil
    var onAccent = Color.black
    var live = false             // có hoạt cảnh chạy liên tục, 60 hình mỗi giây
    var reactive = false         // vẽ lại khi chuột ở trong dock
    var icon = IconStyle.normal
    var pixel: Bool { icon == .pixel }

    var tint: Color? { id == .kinh || id == .kinhtrong ? nil : panelAccent ?? accent }
    var panelBacking: Color? {
        id == .ben ? River.colors(River.hour).bottom.opacity(0.8) : panel
    }
    /// Chữ phụ trong bảng: màu cố định vì kính làm chìm kiểu .secondary trên nền đặc.
    static var dim: Color {
        let t = Store.shared.theme
        return t.panel == nil && t.id != .ben ? .secondary : t.id == .sonmai ? Color(hex: 0xD3AE74) : t.scheme == .light ? .black.opacity(0.62) : .white.opacity(0.72)
    }

    /// Màu nhấn dùng trên thẻ tiện ích, nơi nền có thể khác hẳn nền dock.
    var tileAccent: Color {
        switch id {
        case .caphe: Color(hex: 0xB04F22); case .gachbong: Color(hex: 0xB9482E); case .giangsinh: Color(hex: 0xB4222F); case .phienda: Color(hex: 0xFF9D72); case .trieunguyen: Color(hex: 0xFFD96A)
        case .khay, .tet: .clear
        default: accent }
    }
    /// Nền rối mắt thì lót thẻ dưới biểu tượng đầu dock và thùng rác.
    var busy: Bool { [.sonmai, .gachbong, .giangsinh].contains(id) }

    /// Biểu tượng thời tiết nhiều màu có mây trắng, chìm trên bảng sáng.
    static var skyMode: SymbolRenderingMode { Store.shared.theme.scheme == .light ? .monochrome : .multicolor }

    func look(_ k: WidgetKind) -> TileLook {
        switch id {
        case .khay:
            let c: [WidgetKind: UInt32] = [.music: 0xC9552F, .calendar: 0xEFE3C8, .clock: 0x7FA68C, .weather: 0x33486E, .system: 0xD9A441, .focus: 0x8C3B4A, .clipboard: 0x5E6B45, .voice: 0xF0D9B5, .capture: 0x4B6E7A, .pet: 0xB7C98F, .quota: 0x3E4C68]
            let light = [.calendar, .clock, .system, .voice, .pet].contains(k)
            return TileLook(fill: Color(hex: c[k]!), ink: light ? Color(hex: 0x231A14) : Color(hex: 0xFFF6E6), sub: light ? Color(hex: 0x231A14, 0.72) : Color(hex: 0xFFF6E6, 0.84), line: .black.opacity(0.25))
        case .caphe where k == .clock: return TileLook(fill: Color(hex: 0x26352D), ink: Color(hex: 0xF3F1E4), sub: Color(hex: 0xC3CFC2), line: Color(hex: 0xA87B4B))
        case .caurong, .saigonmua, .cyberpunk:
            let c: [WidgetKind: UInt32] = [.music: 0xFF5FA2, .calendar: 0xFFC24B, .clock: 0x4FE3F0, .weather: 0x9D8CFF, .system: 0x6BF0A8, .focus: 0xFF7A59, .clipboard: 0x4FE3F0, .voice: 0xFF5F5F, .capture: 0x6BF0A8, .pet: 0xFFC24B, .quota: 0x9D8CFF]
            var t = tile; t.line = Color(hex: c[k]!); return t
        default: return tile
        }
    }

    static let rec = Color(hex: 0xF0443A)
    static func h(_ x: UInt32, _ a: Double = 1) -> Color { Color(hex: x, a) }
    private static func t(_ f: UInt32, _ fa: Double, _ i: UInt32, _ s: UInt32, _ l: UInt32 = 0, _ la: Double = 0) -> TileLook { TileLook(fill: h(f, fa), ink: h(i), sub: h(s), line: h(l, la)) }

    static let list: [Theme] = [
        Theme(id: .kinh, names: ("Kính", "Glass"), notes: ("Kính của macOS, theo sáng tối của máy", "macOS glass follows your system appearance"), ink: .primary, accent: .accentColor, separator: .primary.opacity(0.2),
              tile: TileLook(fill: .primary.opacity(0.08), ink: .primary, sub: .secondary, line: .clear), radius: 26, tileRadius: 15, scheme: nil, onAccent: .white),
        Theme(id: .kinhtrong, names: ("Kính trong", "Clear Glass"), notes: ("Gần như vô hình, thấy rõ hình nền", "An almost invisible dock shows your wallpaper"), ink: .white, accent: .white, separator: .white.opacity(0.4),
              tile: t(0x000000, 0.34, 0xFFFFFF, 0xE4E8EA, 0xFFFFFF, 0.18), radius: 26, tileRadius: 15, onAccent: .black),
        Theme(id: .suong, names: ("Sương mờ", "Frosted Glass"), notes: ("Kính trắng đục như ô cửa mùa lạnh", "Milky glass like a window in winter"), ink: h(0x2B3942), accent: h(0x2F7F97), separator: h(0x2B3942, 0.22),
              tile: t(0xFFFFFF, 0.6, 0x22303A, 0x566872, 0xFFFFFF, 0.9), radius: 26, tileRadius: 15, scheme: .light, panel: h(0xEEF3F5, 0.94), onAccent: .white),
        Theme(id: .muc, names: ("Mực", "Ink"), notes: ("Đen đặc, phẳng, ít chi tiết nhất", "A flat black dock with minimal detail"), ink: h(0xF1F1EE), accent: h(0xFF6A4D), separator: .white.opacity(0.16),
              tile: t(0x222327, 1, 0xF1F1EE, 0xA2A3A6), radius: 20, tileRadius: 10, panel: h(0x0D0E10, 0.9)),
        Theme(id: .quang, names: ("Quầng sáng", "Halo"), notes: ("Nền tối, ánh đèn đi theo con trỏ", "A light follows your pointer in the dark"), ink: h(0xFFF3D6), accent: h(0xFFDF9A), separator: h(0xFFF3D6, 0.16),
              tile: t(0x000000, 0.34, 0xFFF3D6, 0xC9BD9F, 0xFFF3D6, 0.12), radius: 30, tileRadius: 18, panel: h(0x17150F, 0.94), reactive: true),
        Theme(id: .phienda, names: ("Phiến đá", "Stone Slab"), notes: ("Đá hoa cương dày, có cạnh trước", "Thick granite with a beveled edge"), ink: h(0x2B2A28), accent: h(0xC4532D), separator: h(0x2B2A28, 0.25),
              tile: t(0x3A3835, 0.94, 0xF4F1EA, 0xC2BCB0), radius: 14, tileRadius: 8, scheme: .light, panel: h(0xDEDAD2, 0.96), panelAccent: h(0xA8431F), onAccent: .white),
        Theme(id: .khay, names: ("Khay gỗ", "Wooden Tray"), notes: ("Mỗi nhóm một ngăn, mỗi tiện ích một màu", "Divided sections and colorful widgets"), ink: h(0xF8E9D2), accent: h(0xF0A35B), separator: .clear,
              tile: t(0xEFE3C8, 1, 0x231A14, 0x5B4B3E), radius: 18, tileRadius: 11, panel: h(0x33231A, 0.96)),
        Theme(id: .gachbong, names: ("Gạch bông", "Patterned Tiles"), notes: ("Nền gạch bông nhà cũ Sài Gòn", "Vintage floor tiles from Saigon homes"), ink: h(0xF7EBD3), accent: h(0xF2B544), separator: h(0xF7EBD3, 0.7),
              tile: t(0xF7EBD3, 1, 0x1E3B3D, 0x4F6563, 0x1F5155, 0.9), radius: 10, tileRadius: 6, panel: h(0x1F5155, 0.96)),
        Theme(id: .sonmai, names: ("Sơn mài", "Lacquer"), notes: ("Đỏ son, vàng lá và vỏ trứng", "Vermilion, gold leaf and eggshell"), ink: h(0xF6E3B8), accent: h(0xE9BC5E), separator: h(0xD9A94E, 0.5),
              tile: t(0x16090A, 0.72, 0xF6E3B8, 0xD3AE74, 0xD9A94E, 0.42), radius: 16, tileRadius: 8, panel: h(0x2B0C0B, 0.9)),
        Theme(id: .suongmai, names: ("Sương mai", "Morning Dew"), notes: ("Giọt nước trên lá, phồng lên gần chuột", "Dewdrops swell as the pointer approaches"), ink: h(0xEFFBE9), accent: h(0xD6F28B), separator: h(0xEFFBE9, 0.35),
              tile: t(0x07281A, 0.55, 0xF1FBEC, 0xBFDCC4, 0xD8F7DC, 0.22), radius: 28, tileRadius: 17, panel: h(0x103A29, 0.95), reactive: true),
        Theme(id: .daytoc, names: ("Dây tóc", "Filament"), notes: ("Sợi đèn nóng đỏ căng ngang mép dock", "A glowing wire along the dock edge"), ink: h(0xFFD9A8), accent: h(0xFF9A3D), separator: h(0xFFB56B, 0.25),
              tile: t(0x2A1D14, 0.9, 0xFFE2BC, 0xC79E74, 0xFF9A3D, 0.2), radius: 18, tileRadius: 10, panel: h(0x1B130D, 0.95), live: true, reactive: true),
        Theme(id: .thanchi, names: ("Than chì", "Graphite"), notes: ("Phác bằng bút chì, rê chuột thì có màu", "Pencil sketches turn colorful on hover"), ink: h(0x2E2D2B), accent: h(0x2E2D2B), separator: h(0x2E2D2B, 0.35),
              tile: t(0xFFFFFF, 0.55, 0x2A2927, 0x67645E, 0x2E2D2B, 0.75), radius: 14, tileRadius: 7, scheme: .light, panel: h(0xF1EDE4, 0.97), onAccent: .white, icon: .mono),
        Theme(id: .dan, names: ("Dàn âm thanh", "Stereo"), notes: ("Mặt nhôm xước, dải đèn sáng khi có nhạc", "Brushed aluminum lights up to music"), ink: h(0x2A2B2D), accent: h(0xE8731C), separator: .black.opacity(0.3),
              tile: t(0x12100C, 1, 0xFFB648, 0xC98A34, 0x000000, 0.6), radius: 9, tileRadius: 5, panel: h(0x16140F, 0.96), panelAccent: h(0xFFB648), live: true),

        Theme(id: .ben, names: ("Bến sông", "Riverbank"), notes: ("Núi đá và mặt nước đổi màu theo giờ", "Mountains and water change color with the hour"), scene: true, ink: .white, accent: h(0xFFD08A), separator: .white.opacity(0.28),
              tile: TileLook(fill: .black.opacity(0.26), ink: .white, sub: .white.opacity(0.78), line: .white.opacity(0.1)), radius: 24, tileRadius: 14, live: true),
        Theme(id: .sapa, names: ("Sa Pa sớm", "Sa Pa at Dawn"), notes: ("Núi chồng lớp, mây trôi qua ruộng bậc thang", "Clouds drift over terraced mountain fields"), scene: true, ink: .white, accent: h(0xFFE1A3), separator: .white.opacity(0.35),
              tile: t(0x16343B, 0.62, 0xFFFFFF, 0xCBDDDD, 0xFFFFFF, 0.14), radius: 20, tileRadius: 13, panel: h(0x24474E, 0.95), live: true),
        Theme(id: .beca, names: ("Bể cá", "Aquarium"), notes: ("Cá vàng bơi lại gần con trỏ", "Goldfish swim toward your pointer"), scene: true, ink: .white, accent: h(0xFFC75A), separator: .white.opacity(0.3),
              tile: t(0x04303F, 0.62, 0xFFFFFF, 0xBFE2E6, 0xFFFFFF, 0.16), radius: 16, tileRadius: 11, panel: h(0x0B4353, 0.95), live: true),
        Theme(id: .tau, names: ("Tàu Thống Nhất", "Reunification Express"), notes: ("Tàu chạy qua, mở nhiều app thì dài thêm", "The train gets longer as you open apps"), scene: true, ink: h(0xF6F3E2), accent: h(0xFFCF4D), separator: .white.opacity(0.35),
              tile: t(0x17361F, 0.75, 0xF8F6E8, 0xC2D3B8, 0xFFFFFF, 0.14), radius: 14, tileRadius: 9, panel: h(0x1F4329, 0.96), live: true),
        Theme(id: .caphe, names: ("Cà phê sáng", "Morning Coffee"), notes: ("Quầy gỗ, ly phin bốc khói và mèo ngủ", "A wooden counter, hot coffee and a sleeping cat"), scene: true, ink: h(0xF7E8CF), accent: h(0xFFC069), separator: h(0x2A170D, 0.6),
              tile: t(0xEFDDBE, 1, 0x3A2415, 0x7A5B40, 0x6B4526, 0.35), radius: 12, tileRadius: 7, panel: h(0x3B2416, 0.96), live: true),
        Theme(id: .caurong, names: ("Cầu Rồng", "Dragon Bridge"), notes: ("Rồng vàng qua sông Hàn, lúc phun lửa lúc phun nước", "A dragon breathes fire and water over the Hàn River"), scene: true, ink: h(0xEFEBFF), accent: h(0xFFC24B), separator: .white.opacity(0.25),
              tile: t(0x0B0A22, 0.72, 0xF4F1FF, 0xB9B4DC), radius: 18, tileRadius: 11, panel: h(0x14122F, 0.95), live: true),
        Theme(id: .phoco, names: ("Phố cổ pixel", "Pixel Old Town"), notes: ("Phố đèn lồng về đêm, cửa sổ sáng tắt", "Windows flicker on a lantern-lit street"), scene: true, ink: h(0xFFF0C9), accent: h(0xFFB347), separator: h(0xFFF0C9, 0.3),
              tile: t(0x120F2C, 0.92, 0xFFF0C9, 0xB9ACC9, 0xFFB347, 0.55), radius: 9, tileRadius: 6, panel: h(0x1B1740, 0.97), live: true, icon: .pixel),
        Theme(id: .donglua, names: ("Đồng lúa pixel", "Pixel Rice Fields"), notes: ("Bé thổi sáo trên lưng trâu, cò bay ngang", "A child plays the flute on a buffalo as egrets fly by"), scene: true, ink: h(0x1F3A16), accent: h(0xC9421F), separator: h(0x1F3A16, 0.4),
              tile: t(0xFFF6D8, 1, 0x274019, 0x647148, 0x3F6B27, 1), radius: 9, tileRadius: 6, scheme: .light, panel: h(0xF7F0CF, 0.97), panelAccent: h(0x3F7A24), onAccent: .white, live: true, icon: .pixel),
        Theme(id: .giangsinh, names: ("Áo len Giáng sinh", "Christmas Sweater"), notes: ("Len đan hoa tuyết, tuyết rơi trên mép", "Snow drifts over knitted snowflakes"), scene: true, ink: h(0xFFF7EA), accent: h(0xFFD15C), separator: .white.opacity(0.45),
              tile: t(0xFBF1DF, 1, 0x7A1420, 0x9A5A55, 0xFFFFFF, 0.8), radius: 22, tileRadius: 13, panel: h(0x7A1420, 0.96), live: true),
        Theme(id: .saigonmua, names: ("Sài Gòn mưa", "Rainy Saigon"), notes: ("Mưa đêm, biển hiệu loang trên đường ướt", "Neon signs reflect on wet streets at night"), scene: true, ink: h(0xEAF3FF), accent: h(0xFF5FA2), separator: .white.opacity(0.22),
              tile: t(0x080B14, 0.76, 0xF0F6FF, 0xA9B7CC), radius: 16, tileRadius: 9, panel: h(0x10141F, 0.95), live: true),
        Theme(id: .tet, names: ("Tết", "Tết"), notes: ("Đào nở, cánh hoa bay, tiện ích là bao lì xì", "Peach blossoms drift over lucky red envelopes"), scene: true, ink: h(0x7A1A1A), accent: h(0xC8241F), separator: h(0x7A1A1A, 0.3),
              tile: t(0xC2231E, 1, 0xFFE9A8, 0xFFCF86, 0xF2C14E, 0.8), radius: 18, tileRadius: 10, scheme: .light, panel: h(0xFBEADF, 0.97), onAccent: .white, live: true),
        Theme(id: .hanoi, names: ("Hà Nội", "Hanoi"), notes: ("Hồ Gươm, Tháp Rùa, cầu Thê Húc", "Sword Lake, Turtle Tower and Thê Húc Bridge"), scene: true, ink: h(0xF7FBEF), accent: h(0xFFD27A), separator: .white.opacity(0.32),
              tile: t(0x143A2E, 0.72, 0xF7FBEF, 0xC6DCC8, 0xFFFFFF, 0.14), radius: 18, tileRadius: 11, panel: h(0x1E4A3A, 0.96), live: true),
        Theme(id: .saigon, names: ("Sài Gòn", "Saigon"), notes: ("Landmark 81, Bến Thành, metro hoàng hôn", "Landmark 81, Bến Thành and the metro at sunset"), scene: true, ink: h(0xFFF4E6), accent: h(0xFFC46A), separator: .white.opacity(0.3),
              tile: t(0x2A1C44, 0.74, 0xFFF6EA, 0xDCC6D4, 0xFFD9B0, 0.2), radius: 16, tileRadius: 10, panel: h(0x3A2654, 0.96), live: true),
        Theme(id: .dienbien, names: ("Điện Biên Phủ", "Điện Biên Phủ"), notes: ("Tượng đài, hoa ban, đoàn xe đạp thồ", "A monument, orchid trees and supply bikes"), scene: true, ink: h(0xFFFBE8), accent: h(0xFFE25A), separator: .white.opacity(0.4),
              tile: t(0x28401C, 0.82, 0xFFFBE8, 0xD0DDB4, 0xFFE25A, 0.22), radius: 14, tileRadius: 9, panel: h(0x2E4A22, 0.96), live: true),
        Theme(id: .hue, names: ("Huế", "Huế"), notes: ("Ngọ Môn, cầu Trường Tiền, thuyền rồng", "Meridian Gate, Trường Tiền Bridge and dragon boats"), scene: true, ink: h(0xFFF1F7), accent: h(0xFFC66B), separator: .white.opacity(0.3),
              tile: t(0x2A1A4E, 0.74, 0xFFF3F8, 0xDDC6E4, 0xFFC66B, 0.24), radius: 18, tileRadius: 11, panel: h(0x3A2866, 0.96), live: true),
        Theme(id: .dalat, names: ("Đà Lạt", "Đà Lạt"), notes: ("Đồi thông, ga cổ, nhà thờ Con Gà", "Pine hills, the old station and Rooster Church"), scene: true, ink: h(0xFBFFFA), accent: h(0xFFD9E8), separator: .white.opacity(0.35),
              tile: t(0x173F3A, 0.76, 0xFBFFFA, 0xC4DED4, 0xFFFFFF, 0.16), radius: 20, tileRadius: 13, panel: h(0x21504A, 0.96), live: true),
        Theme(id: .cyberpunk, names: ("Cyberpunk", "Cyberpunk"), notes: ("Phố neon, xe bay, hologram và mưa đêm", "Neon streets, flying cars and holograms in the rain"), scene: true, ink: h(0xFCEE0A), accent: h(0x00F0FF), separator: h(0xFF2A6D, 0.6),
              tile: t(0x0A0812, 0.88, 0xF4F6FF, 0xA9B4D8), radius: 5, tileRadius: 3, panel: h(0x120E22, 0.97), panelAccent: h(0xFCEE0A), live: true),
        Theme(id: .deche, names: ("Đế chế", "Empire"), notes: ("Kỵ sĩ, voi chiến và máy bắn đá", "Knights, war elephants and catapults"), scene: true, ink: h(0xFFEFC8), accent: h(0xF2C35A), separator: h(0xE4B95C, 0.6),
              tile: t(0x2A1B10, 0.86, 0xFFEFC8, 0xD0B48A, 0xE4B95C, 0.65), radius: 7, tileRadius: 4, panel: h(0x3A2616, 0.97), live: true),
        Theme(id: .thaonguyen, names: ("Thảo nguyên", "Savanna"), notes: ("Voi, hươu cao cổ dưới mặt trời lặn", "Elephants and giraffes at sunset"), scene: true, ink: h(0xFFF6E0), accent: h(0xFFD766), separator: .white.opacity(0.35),
              tile: t(0x4A2415, 0.8, 0xFFF6E0, 0xEBC9A0, 0xFFD766, 0.2), radius: 22, tileRadius: 13, panel: h(0x5A2E1C, 0.96), live: true),
        Theme(id: .khunglong, names: ("Khủng long", "Dinosaurs"), notes: ("Núi lửa, T-rex, hoá thạch dưới đất", "A volcano, a T. rex and buried fossils"), scene: true, ink: h(0xFFF8E6), accent: h(0xB8F06A), separator: .white.opacity(0.35),
              tile: t(0x2E2019, 0.82, 0xFFF8E6, 0xDCC8AA, 0xB8F06A, 0.22), radius: 16, tileRadius: 10, panel: h(0x3E2C22, 0.96), live: true),
        Theme(id: .khonggian, names: ("Không gian", "Space"), notes: ("Căn cứ mặt trăng, tên lửa cất cánh", "A rocket launches from a moon base"), scene: true, ink: h(0xF2F1FF), accent: h(0x8FD0FF), separator: .white.opacity(0.25),
              tile: t(0x0E0C2C, 0.76, 0xF4F3FF, 0xB8B6DC, 0x8FD0FF, 0.22), radius: 20, tileRadius: 12, panel: h(0x1A1744, 0.96), live: true),
        Theme(id: .laclong, names: ("Lạc Long Quân", "Lạc Long Quân"), notes: ("Rồng biển, bọc trăm trứng, chim Lạc", "A sea dragon, a hundred eggs and Lạc birds"), scene: true, ink: h(0xF0FFFB), accent: h(0xFFD98A), separator: h(0xBFF4E8, 0.4),
              tile: t(0x0C3A4E, 0.8, 0xF0FFFB, 0xBCDDDC, 0xBFF4E8, 0.22), radius: 20, tileRadius: 12, panel: h(0x14506A, 0.96), live: true),
        Theme(id: .trongdong, names: ("Trống đồng", "Bronze Drum"), notes: ("Mặt trống Ngọc Lũ, chim Lạc, thuyền chiến", "The Ngọc Lũ drum, Lạc birds and warships"), scene: true, ink: h(0xFFEFC4), accent: h(0xFFD98A), separator: h(0xF6D48A, 0.5),
              tile: t(0x2E2412, 0.86, 0xFFEFC4, 0xD8BE8A, 0xF6D48A, 0.45), radius: 10, tileRadius: 6, panel: h(0x46361C, 0.97), live: true),
        Theme(id: .giong, names: ("Thánh Gióng", "Saint Gióng"), notes: ("Ngựa sắt phun lửa, tre đằng ngà", "A fire-breathing iron horse and golden bamboo"), scene: true, ink: h(0xFFFBE0), accent: h(0xFFDB5A), separator: h(0xFFF0A8, 0.4),
              tile: t(0x2A3414, 0.86, 0xFFFBE0, 0xD6DAAA, 0xFFE68A, 0.28), radius: 14, tileRadius: 8, panel: h(0x364420, 0.97), live: true),
        Theme(id: .aulac, names: ("Âu Lạc", "Âu Lạc"), notes: ("Thành Cổ Loa, nỏ thần, rùa vàng", "Cổ Loa Citadel, a magic crossbow and a golden turtle"), scene: true, ink: h(0xFFF2DC), accent: h(0xFFC96A), separator: h(0xFFDCA8, 0.4),
              tile: t(0x3A1E12, 0.84, 0xFFF2DC, 0xE0BE9A, 0xF0C080, 0.3), radius: 10, tileRadius: 6, panel: h(0x4E2C1C, 0.97), live: true),
        Theme(id: .haibatrung, names: ("Hai Bà Trưng", "The Trưng Sisters"), notes: ("Cưỡi voi ra trận, cờ và trống đồng", "Elephants ride into battle with banners and drums"), scene: true, ink: h(0xFFF2E0), accent: h(0xFFCF6A), separator: h(0xFFD27A, 0.45),
              tile: t(0x3E1230, 0.82, 0xFFF2E4, 0xE2B8C4, 0xFFD27A, 0.34), radius: 16, tileRadius: 10, panel: h(0x55203E, 0.97), live: true),
        Theme(id: .bachdang, names: ("Bạch Đằng", "Bạch Đằng"), notes: ("Bãi cọc nhô lên khi triều rút", "Wooden stakes emerge as the tide recedes"), scene: true, ink: h(0xF0FBF8), accent: h(0xFFC46A), separator: h(0xCFE4E0, 0.35),
              tile: t(0x0C2834, 0.84, 0xF0FBF8, 0xB4CED0, 0xCFE4E0, 0.22), radius: 14, tileRadius: 9, panel: h(0x163E4C, 0.96), live: true),
        Theme(id: .thanglong, names: ("Thăng Long", "Thăng Long"), notes: ("Rồng vàng bay lên, chùa Một Cột", "A golden dragon rises over One Pillar Pagoda"), scene: true, ink: h(0xFBFFF4), accent: h(0xFFE48A), separator: h(0xF6FFE8, 0.42),
              tile: t(0x143E38, 0.8, 0xFBFFF4, 0xC8E2D2, 0xFFE9A0, 0.28), radius: 18, tileRadius: 11, panel: h(0x20584E, 0.96), live: true),
        Theme(id: .champa, names: ("Chăm Pa", "Champa"), notes: ("Tháp Po Klong Garai, vũ nữ Apsara", "Po Klong Garai towers and Apsara dancers"), scene: true, ink: h(0xFFF1DE), accent: h(0xFFD27A), separator: h(0xFFD09A, 0.42),
              tile: t(0x3E1810, 0.84, 0xFFF1DE, 0xE8BEA0, 0xFFD09A, 0.3), radius: 12, tileRadius: 7, panel: h(0x582618, 0.97), live: true),
        Theme(id: .quangtrung, names: ("Quang Trung", "Quang Trung"), notes: ("Tượng binh, cờ đào, lửa Ngọc Hồi", "War elephants, red flags and the fires of Ngọc Hồi"), scene: true, ink: h(0xFFEEDC), accent: h(0xFFC04A), separator: h(0xFFB05A, 0.45),
              tile: t(0x2A0E18, 0.84, 0xFFF0E0, 0xE4B4A8, 0xFFB05A, 0.34), radius: 12, tileRadius: 8, panel: h(0x451828, 0.97), live: true),
        Theme(id: .trieunguyen, names: ("Triều Nguyễn", "Nguyễn Dynasty"), notes: ("Điện Thái Hoà, bá quan chầu vua", "Officials greet the emperor at Thái Hòa Palace"), scene: true, ink: h(0x5E1410), accent: h(0xB3261E), separator: h(0x8A1E18, 0.4),
              tile: t(0x8E1E1A, 0.94, 0xFFF0C0, 0xF2CB8A, 0xFFDC7A, 0.75), radius: 14, tileRadius: 8, scheme: .light, panel: h(0xFBEFD2, 0.97), onAccent: .white, live: true),
    ]
    static let all: [ThemeID: Theme] = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    static let featured: [ThemeID] = [.ben, .kinh, .beca, .caphe, .phoco, .tet]
}

/// Góc bậc thang cho theme pixel.
struct DockShape: InsettableShape {
    var radius: Double; var pixel = false; var inset = 0.0
    func inset(by a: CGFloat) -> DockShape { var s = self; s.inset += a; return s }
    func path(in r0: CGRect) -> Path {
        let r = r0.insetBy(dx: inset, dy: inset)
        guard pixel else { return Path(roundedRect: r, cornerRadius: max(0, radius - inset), style: .continuous) }
        let s = max(1, radius / 3); var p = Path()
        let c: [(Double, Double)] = [(3, 0), (3, 0), (2, 0), (2, 1), (1, 1), (1, 2), (0, 2), (0, 3)]
        func add(_ x: Double, _ y: Double) { let q = CGPoint(x: x, y: y); if p.isEmpty { p.move(to: q) } else { p.addLine(to: q) } }
        for (a, b) in c.reversed() { add(r.minX + a * s, r.minY + b * s) }
        for (a, b) in c { add(r.maxX - a * s, r.minY + b * s) }
        for (a, b) in c.reversed() { add(r.maxX - a * s, r.maxY - b * s) }
        for (a, b) in c { add(r.minX + a * s, r.maxY - b * s) }
        p.closeSubpath(); return p
    }
}
