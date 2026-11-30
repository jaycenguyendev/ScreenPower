#!/usr/bin/env swift
// Renders the ScreenPower app icon with SwiftUI and writes the AppIcon asset catalog.
// Usage: swift scripts/make-icon.swift [output-dir]   (default: ScreenPower/Assets.xcassets)

import AppKit
import SwiftUI

// MARK: - Artwork (1024 × 1024 canvas, macOS icon grid: 824 pt squircle, 100 pt margin)

struct Monitor: View {
    let screen: AnyView
    let bezel: Color
    let standTint: Color
    var showsStand = true

    var body: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(bezel)
                .frame(width: 470, height: 300)
                .overlay(
                    screen
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .padding(16)
                )
                .shadow(color: .black.opacity(0.45), radius: 24, y: 14)
            // Neck and foot
            Rectangle()
                .fill(standTint)
                .frame(width: 70, height: 46)
                .opacity(showsStand ? 1 : 0)
            Capsule()
                .fill(standTint)
                .frame(width: 200, height: 20)
                .opacity(showsStand ? 1 : 0)
        }
    }
}

struct IconArt: View {
    static let amber = Color(red: 1.00, green: 0.74, blue: 0.10)
    static let ember = Color(red: 1.00, green: 0.42, blue: 0.08)

    var body: some View {
        ZStack {
            // Background squircle: warm charcoal
            RoundedRectangle(cornerRadius: 185, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.17, green: 0.13, blue: 0.11), Color(red: 0.05, green: 0.04, blue: 0.04)],
                    startPoint: .top, endPoint: .bottom
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 185, style: .continuous)
                        .fill(RadialGradient(
                            colors: [Self.ember.opacity(0.35), .clear],
                            center: UnitPoint(x: 0.5, y: 0.55), startRadius: 0, endRadius: 520
                        ))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 185, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 3)
                )
                .frame(width: 824, height: 824)
                .shadow(color: .black.opacity(0.35), radius: 18, y: 12)

            Monitor(
                screen: AnyView(
                    ZStack {
                        LinearGradient(colors: [Self.amber, Self.ember], startPoint: .topLeading, endPoint: .bottomTrailing)
                        PixelGrid(spacing: 14)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1.5)
                        Bolt()
                            .fill(Color.white)
                            .frame(width: 150, height: 220)
                            .shadow(color: .white.opacity(0.7), radius: 20)
                            .shadow(color: Color(red: 0.45, green: 0.15, blue: 0.0).opacity(0.5), radius: 6, y: 6)
                        LinearGradient(colors: [Color.white.opacity(0.25), .clear], startPoint: .top, endPoint: .center)
                    }
                ),
                bezel: Color(red: 0.12, green: 0.11, blue: 0.10),
                standTint: Color(red: 0.55, green: 0.50, blue: 0.46)
            )
            .scaleEffect(1.12)
            .offset(y: 30)

            // Power key badge
            ZStack {
                Circle()
                    .fill(Color(red: 0.10, green: 0.09, blue: 0.08))
                    .overlay(Circle().strokeBorder(Self.amber, lineWidth: 10))
                PowerGlyph()
                    .stroke(Self.amber, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .frame(width: 70, height: 70)
                    .offset(y: 6)
            }
            .frame(width: 170, height: 170)
            .shadow(color: .black.opacity(0.5), radius: 14, y: 8)
            .offset(x: 250, y: -230)
        }
        .frame(width: 1024, height: 1024)
    }
}

struct Bolt: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + w * 0.62, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + w * 0.05, y: rect.minY + h * 0.58))
        path.addLine(to: CGPoint(x: rect.minX + w * 0.45, y: rect.minY + h * 0.58))
        path.addLine(to: CGPoint(x: rect.minX + w * 0.35, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + w * 0.95, y: rect.minY + h * 0.40))
        path.addLine(to: CGPoint(x: rect.minX + w * 0.55, y: rect.minY + h * 0.40))
        path.closeSubpath()
        return path
    }
}

struct PowerGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        path.addArc(center: center, radius: rect.width / 2, startAngle: .degrees(-60), endAngle: .degrees(240), clockwise: false)
        path.move(to: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.08))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.midY))
        return path
    }
}

struct PixelGrid: Shape {
    let spacing: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x = rect.minX
        while x <= rect.maxX { path.move(to: CGPoint(x: x, y: rect.minY)); path.addLine(to: CGPoint(x: x, y: rect.maxY)); x += spacing }
        var y = rect.minY
        while y <= rect.maxY { path.move(to: CGPoint(x: rect.minX, y: y)); path.addLine(to: CGPoint(x: rect.maxX, y: y)); y += spacing }
        return path
    }
}

// MARK: - Export

@MainActor
func render(pixels: Int) -> Data? {
    let renderer = ImageRenderer(content: IconArt())
    renderer.scale = CGFloat(pixels) / 1024
    guard let cgImage = renderer.cgImage else { return nil }
    return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
}

@MainActor
func main() throws {
    let catalog = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "ScreenPower/Assets.xcassets")
    let iconSet = catalog.appendingPathComponent("AppIcon.appiconset")
    try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
    try Data(#"{"info":{"author":"xcode","version":1}}"#.utf8).write(to: catalog.appendingPathComponent("Contents.json"))

    var images: [[String: String]] = []
    for points in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let pixels = points * scale
            let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
            guard let png = render(pixels: pixels) else { throw CocoaError(.fileWriteUnknown) }
            try png.write(to: iconSet.appendingPathComponent(name))
            images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
        }
    }
    let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
    try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
        .write(to: iconSet.appendingPathComponent("Contents.json"))
    print("wrote \(images.count) icon sizes to \(iconSet.path)")
}

MainActor.assumeIsolated {
    do { try main() } catch { print("error: \(error)"); exit(1) }
}
