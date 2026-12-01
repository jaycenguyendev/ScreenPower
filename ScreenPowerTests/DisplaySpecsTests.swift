import Foundation
import Testing

struct DisplaySpecsTests {
    @Test func decodesPnpManufacturerIDs() {
        #expect(DisplaySpecs.pnpID(vendor: 1552) == "APP")
        #expect(DisplaySpecs.pnpID(vendor: 0x1E6D) == "GSM")
        #expect(DisplaySpecs.pnpID(vendor: 0x10AC) == "DEL")
        #expect(DisplaySpecs.pnpID(vendor: 0) == nil)
        #expect(DisplaySpecs.pnpID(vendor: 0xFFFF_FFFF) == nil)
    }

    @Test func namesKnownManufacturers() {
        #expect(DisplaySpecs.manufacturerName(pnp: "GSM") == "LG Electronics")
        #expect(DisplaySpecs.manufacturerName(pnp: "APP") == "Apple")
        #expect(DisplaySpecs.manufacturerName(pnp: "ZZZ") == nil)
    }

    @Test func labelsCommonAspectRatios() {
        #expect(DisplaySpecs.aspectRatio(width: 1920, height: 1080) == "16:9")
        #expect(DisplaySpecs.aspectRatio(width: 2560, height: 1600) == "16:10")
        #expect(DisplaySpecs.aspectRatio(width: 3440, height: 1440) == "21:9")
        #expect(DisplaySpecs.aspectRatio(width: 5120, height: 1440) == "32:9")
        #expect(DisplaySpecs.aspectRatio(width: 1280, height: 1024) == "5:4")
        #expect(DisplaySpecs.aspectRatio(width: 3024, height: 1964) == nil)
        #expect(DisplaySpecs.aspectRatio(width: 0, height: 1080) == nil)
    }

    @Test func classifiesGamutFromPrimaries() {
        let p3 = DisplaySpecs.Primaries(red: .init(x: 0.68, y: 0.32), green: .init(x: 0.265, y: 0.69), blue: .init(x: 0.15, y: 0.06))
        let srgb = DisplaySpecs.Primaries(red: .init(x: 0.64, y: 0.33), green: .init(x: 0.30, y: 0.60), blue: .init(x: 0.15, y: 0.06))
        let wideUnknown = DisplaySpecs.Primaries(red: .init(x: 0.69, y: 0.30), green: .init(x: 0.21, y: 0.72), blue: .init(x: 0.15, y: 0.05))
        let narrow = DisplaySpecs.Primaries(red: .init(x: 0.62, y: 0.34), green: .init(x: 0.31, y: 0.58), blue: .init(x: 0.155, y: 0.07))

        #expect(DisplaySpecs.gamut(of: p3) == .named("Display P3", wide: true))
        #expect(DisplaySpecs.gamut(of: srgb) == .named("sRGB", wide: false))
        #expect(DisplaySpecs.gamut(of: wideUnknown) == .unnamed(wide: true))
        #expect(DisplaySpecs.gamut(of: narrow) == .unnamed(wide: false))
        #expect(DisplaySpecs.gamut(of: p3).label == "Display P3 · wide color")
        #expect(DisplaySpecs.gamut(of: narrow).label == "Standard color (sRGB class)")
    }

    @Test func namesBuiltInPanelFromHDRPeak() {
        #expect(DisplaySpecs.builtInPanelName(peakHDRNits: 1600) == "Liquid Retina XDR")
        #expect(DisplaySpecs.builtInPanelName(peakHDRNits: 500) == "Retina")
        #expect(DisplaySpecs.builtInPanelName(peakHDRNits: nil) == "Retina")
    }

    @Test func formatsManufactureDate() {
        #expect(DisplaySpecs.manufactureLabel(week: 12, year: 2023) == "Week 12, 2023")
        #expect(DisplaySpecs.manufactureLabel(week: 0, year: 2021) == "2021")
        #expect(DisplaySpecs.manufactureLabel(week: 255, year: 2021) == "Model year 2021")
        #expect(DisplaySpecs.manufactureLabel(week: 0, year: 0) == nil)
        #expect(DisplaySpecs.manufactureLabel(week: 5, year: 1985) == nil)
    }

    @Test func hardwareIDCombinesVendorAndProduct() {
        #expect(DisplaySpecs.hardwareID(vendor: 0x1E6D, product: 0x5B3F) == "GSM5B3F")
        #expect(DisplaySpecs.hardwareID(vendor: 0, product: 0x5B3F) == nil)
    }
}
