import SwiftUI
import XCTest
import MicroKit

/// Render original vector emblems inside the shared glowing disc. The SF
/// Symbols used in controls never enter this rendering path.
final class AppIconRenderTests: XCTestCase {
    private struct Icon {
        let file: String
        let identity: Kit.Identity
        /// A flat background, for an app that has no `KitGround`.
        var flatGround: Color?
    }

    private static let icons: [Icon] = [
        Icon(file: "catch", identity: Kit.Identity(name: "Catch", hue: .indigo, mark: "")),
        Icon(
            file: "hold",
            identity: Kit.Identity(
                name: "Hold", hue: Color(red: 0.545, green: 0.310, blue: 0.839), mark: "")),
        Icon(file: "ramp", identity: Kit.Identity(name: "Ramp", hue: .teal, mark: "")),
        Icon(
            file: "actual",
            identity: Kit.Identity(
                name: "Actual", hue: Color(red: 0.72, green: 0.52, blue: 0.03), mark: "")),
        Icon(
            file: "runway",
            identity: Kit.Identity(
                name: "Runway", hue: Color(red: 0.25, green: 0.62, blue: 0.95), mark: "")),
        Icon(
            file: "sweep",
            identity: Kit.Identity(
                name: "Sweep", hue: Color(red: 0.15, green: 0.78, blue: 0.35), mark: "")),
        Icon(
            file: "snap",
            identity: Kit.Identity(
                name: "Snap", hue: Color(red: 0.40, green: 0.48, blue: 0.60), mark: "")),
        // Faces has no KitGround: its screens sit on Theme.bg.
        Icon(
            file: "faces",
            identity: Kit.Identity(
                name: "Faces", hue: Color(red: 242 / 255, green: 86 / 255, blue: 156 / 255), mark: ""),
             flatGround: Color(red: 13 / 255, green: 12 / 255, blue: 18 / 255)),
    ]

    @MainActor
    func testRenderAppIcons() throws {
        guard let out = ProcessInfo.processInfo.environment["ICON_OUT"], !out.isEmpty else {
            throw XCTSkip("Set ICON_OUT to render the app icons (see scripts/render-app-icons.sh).")
        }
        let folder = URL(fileURLWithPath: out, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let side: CGFloat = 1024
        for icon in Self.icons {
            let view = ZStack {
                // The window behind a dark-mode app is black; the ground's
                // top colour is translucent and shows it.
                Color.black
                if let flat = icon.flatGround { flat } else { KitGround(stage: .ready) }
                let d = side * 0.74
                let hue = icon.identity.hue
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white.opacity(0.48), hue, hue.opacity(0.50)],
                            center: UnitPoint(x: 0.35, y: 0.3),
                            startRadius: 0, endRadius: d * 0.75)
                    )
                    .shadow(color: hue.opacity(0.7), radius: d * 0.28)
                    .frame(width: d, height: d)
                KitEmblem(name: icon.file)
                    .frame(width: d * 0.78, height: d * 0.78)
            }
            .frame(width: side, height: side)
            .kitIdentity(icon.identity)
            .environment(\.colorScheme, .dark)
            .transaction { $0.animation = nil }

            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            renderer.proposedSize = ProposedViewSize(width: side, height: side)
            let rendered = try XCTUnwrap(renderer.cgImage, "no image for \(icon.file)")

            // Flatten onto an opaque canvas: app icons may not carry alpha.
            let context = try XCTUnwrap(CGContext(
                data: nil, width: Int(side), height: Int(side), bitsPerComponent: 8, bytesPerRow: 0,
                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ))
            context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            context.draw(rendered, in: CGRect(x: 0, y: 0, width: side, height: side))
            let flat = try XCTUnwrap(context.makeImage())

            let url = folder.appendingPathComponent("\(icon.file).png")
            let destination = try XCTUnwrap(
                CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
            )
            CGImageDestinationAddImage(destination, flat, nil)
            XCTAssertTrue(CGImageDestinationFinalize(destination), "could not write \(url.path)")
        }
    }
}
