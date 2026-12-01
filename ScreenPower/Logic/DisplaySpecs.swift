import Foundation

/// What a display reports about itself (EDID through CoreDisplay), turned into readable facts.
/// Panel technology (IPS, VA, OLED…) is not part of EDID, so it is only named for Apple built-in displays.
struct DisplaySpecs: Hashable, Sendable {
    struct Chromaticity: Hashable, Sendable {
        let x: Double
        let y: Double
    }

    struct Primaries: Hashable, Sendable {
        let red: Chromaticity
        let green: Chromaticity
        let blue: Chromaticity
    }

    enum Gamut: Hashable, Sendable {
        case named(String, wide: Bool)
        case unnamed(wide: Bool)

        var label: String {
            switch self {
            case let .named(name, wide): wide ? "\(name) · wide color" : name
            case let .unnamed(wide): wide ? "Wide color" : "Standard color (sRGB class)"
            }
        }
    }

    var manufacturer: String?
    var hardwareID: String?
    var primaries: Primaries?
    var gamma: Double?
    var peakSDRNits: Int?
    var peakHDRNits: Int?
    var manufactureWeek = 0
    var manufactureYear = 0
    var maxRefreshHz: Int?
    var connection: String?

    var gamut: Gamut? { primaries.map(Self.gamut(of:)) }
    var manufactured: String? { Self.manufactureLabel(week: manufactureWeek, year: manufactureYear) }

    // MARK: - Manufacturer

    /// The three-letter PNP ID packed into the EDID vendor number (5 bits per letter, A = 1).
    static func pnpID(vendor: UInt32) -> String? {
        guard vendor > 0, vendor <= 0x7FFF else { return nil }
        let codes = [(vendor >> 10) & 0x1F, (vendor >> 5) & 0x1F, vendor & 0x1F]
        guard codes.allSatisfy({ (1 ... 26).contains($0) }) else { return nil }
        return String(codes.map { Character(UnicodeScalar(UInt8($0) + 64)) })
    }

    static func hardwareID(vendor: UInt32, product: UInt32) -> String? {
        pnpID(vendor: vendor).map { $0 + String(format: "%04X", product & 0xFFFF) }
    }

    static func manufacturerName(pnp: String) -> String? {
        manufacturers[pnp]
    }

    private static let manufacturers: [String: String] = [
        "ACI": "ASUS", "ACR": "Acer", "AOC": "AOC", "APP": "Apple", "AUO": "AU Optronics", "AUS": "ASUS",
        "BNQ": "BenQ", "BOE": "BOE", "CMN": "Innolux", "DEL": "Dell", "ENC": "EIZO", "GBT": "Gigabyte",
        "GSM": "LG Electronics", "HPN": "HP", "HWP": "HP", "HWV": "Huawei", "LEN": "Lenovo", "LGD": "LG Display",
        "MSI": "MSI", "NEC": "NEC", "PHL": "Philips", "SAM": "Samsung", "SDC": "Samsung Display", "SEC": "Samsung",
        "SHP": "Sharp", "SNY": "Sony", "VSC": "ViewSonic", "XMI": "Xiaomi",
    ]

    // MARK: - Geometry

    private static let aspectRatios: [(label: String, ratio: Double)] = [
        ("16:9", 16.0 / 9), ("16:10", 1.6), ("21:9", 64.0 / 27), ("32:9", 32.0 / 9),
        ("3:2", 1.5), ("4:3", 4.0 / 3), ("5:4", 1.25),
    ]

    /// Marketing aspect ratio when the panel is within 1.5% of one; nil for unusual panels such as notched MacBooks.
    static func aspectRatio(width: Int, height: Int) -> String? {
        guard width > 0, height > 0 else { return nil }
        let ratio = Double(width) / Double(height)
        return aspectRatios
            .map { (label: $0.label, error: abs(ratio - $0.ratio) / $0.ratio) }
            .filter { $0.error <= 0.015 }
            .min { $0.error < $1.error }?
            .label
    }

    // MARK: - Color

    private static let standards: [(name: String, wide: Bool, primaries: Primaries)] = [
        ("sRGB", false, Primaries(red: .init(x: 0.64, y: 0.33), green: .init(x: 0.30, y: 0.60), blue: .init(x: 0.15, y: 0.06))),
        ("Display P3", true, Primaries(red: .init(x: 0.68, y: 0.32), green: .init(x: 0.265, y: 0.69), blue: .init(x: 0.15, y: 0.06))),
        ("Adobe RGB", true, Primaries(red: .init(x: 0.64, y: 0.33), green: .init(x: 0.21, y: 0.71), blue: .init(x: 0.15, y: 0.06))),
        ("Rec. 2020", true, Primaries(red: .init(x: 0.708, y: 0.292), green: .init(x: 0.17, y: 0.797), blue: .init(x: 0.131, y: 0.046))),
    ]

    static func gamut(of primaries: Primaries) -> Gamut {
        if let match = standards.first(where: { distance(primaries, $0.primaries) <= 0.012 }) {
            return .named(match.name, wide: match.wide)
        }
        return .unnamed(wide: area(primaries) >= area(standards[0].primaries) * 1.15)
    }

    private static func distance(_ a: Primaries, _ b: Primaries) -> Double {
        max(distance(a.red, b.red), distance(a.green, b.green), distance(a.blue, b.blue))
    }

    private static func distance(_ a: Chromaticity, _ b: Chromaticity) -> Double {
        let dx = a.x - b.x
        let dy = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }

    private static func area(_ p: Primaries) -> Double {
        abs((p.green.x - p.red.x) * (p.blue.y - p.red.y) - (p.blue.x - p.red.x) * (p.green.y - p.red.y)) / 2
    }

    // MARK: - Labels

    /// Apple's built-in panels with a 1000+ nit HDR peak are the XDR ones.
    static func builtInPanelName(peakHDRNits: Int?) -> String {
        (peakHDRNits ?? 0) >= 1000 ? "Liquid Retina XDR" : "Retina"
    }

    /// EDID week 0 means "not given" and 255 means the year is a model year.
    static func manufactureLabel(week: Int, year: Int) -> String? {
        guard year >= 1990 else { return nil }
        switch week {
        case 1 ... 54: return "Week \(week), \(year)"
        case 255: return "Model year \(year)"
        default: return "\(year)"
        }
    }
}
