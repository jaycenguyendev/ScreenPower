#!/usr/bin/env swift
// Renders the DMG window background (660 × 420 pt) at 1x and 2x.
// The app icon sits at (180, 200) and the Applications link at (480, 200); keep in sync with scripts/dmg/settings.py.
// Usage: swift scripts/make-dmg-background.swift [output-dir]   (default: scripts/dmg)

import AppKit
import SwiftUI

let size = CGSize(width: 660, height: 420)

struct Background: View {
    static let forest = Color(red: 0x2F / 255, green: 0x4A / 255, blue: 0x3E / 255)
    static let sage = Color(red: 0x6F / 255, green: 0x8F / 255, blue: 0x7A / 255)
    static let sand = Color(red: 0xD9 / 255, green: 0xC9 / 255, blue: 0xA8 / 255)
    static let cream = Color(red: 0xF4 / 255, green: 0xF0 / 255, blue: 0xE6 / 255)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Self.cream, Color(red: 0.92, green: 0.89, blue: 0.82)], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Self.sage.opacity(0.22), .clear], center: UnitPoint(x: 0.5, y: 0.48), startRadius: 0, endRadius: 320)

            VStack(spacing: 6) {
                Text("Install ScreenPower")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(Self.forest)
                Text("Drag the app onto the Applications folder")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Self.forest.opacity(0.65))
            }
            .position(x: size.width / 2, y: 58)

            ZStack {
                ArrowShaft()
                    .stroke(Self.sage, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [1, 12]))
                ArrowHead()
                    .stroke(Self.sage, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
            .frame(width: 130, height: 40)
            .position(x: size.width / 2, y: 196)

            VStack(spacing: 4) {
                Text("First launch: System Settings → Privacy & Security → Open Anyway")
                    .font(.system(size: 11.5, weight: .semibold))
                Text("ScreenPower lives in the menu bar · Apple silicon · macOS 14 or later")
                    .font(.system(size: 11))
                    .opacity(0.7)
            }
            .foregroundStyle(Self.forest.opacity(0.8))
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Self.sand.opacity(0.45)))
            .position(x: size.width / 2, y: 362)
        }
        .frame(width: size.width, height: size.height)
    }
}

struct ArrowShaft: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX - 8, y: rect.midY))
        return path
    }
}

struct ArrowHead: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX - 15, y: rect.midY - 14))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX - 15, y: rect.midY + 14))
        return path
    }
}

@MainActor
func png(scale: CGFloat) -> Data? {
    let renderer = ImageRenderer(content: Background())
    renderer.scale = scale
    guard let cgImage = renderer.cgImage else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    rep.size = size
    return rep.representation(using: .png, properties: [:])
}

MainActor.assumeIsolated {
    let dir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "scripts/dmg")
    do {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (scale, name) in [(1.0, "background.png"), (2.0, "background@2x.png")] {
            guard let data = png(scale: scale) else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to: dir.appendingPathComponent(name))
        }
        print("wrote background.png and background@2x.png to \(dir.path)")
    } catch {
        print("error: \(error)")
        exit(1)
    }
}
