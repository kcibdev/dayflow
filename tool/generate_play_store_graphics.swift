import Foundation
import CoreGraphics
import ImageIO
import AppKit

func saveImage(_ image: CGImage, to path: String, asJPEG: Bool = false) {
    let url = URL(fileURLWithPath: path) as CFURL
    let type = asJPEG ? ("public.jpeg" as CFString) : ("public.png" as CFString)
    guard let destination = CGImageDestinationCreateWithURL(url, type, 1, nil) else {
        print("Error: Could not create destination for \(path)")
        return
    }
    let options: [CFString: Any] = asJPEG ? [kCGImageDestinationLossyCompressionQuality: 0.95] : [:]
    CGImageDestinationAddImage(destination, image, options as CFDictionary)
    if CGImageDestinationFinalize(destination) {
        print("Saved: \(path) (\(image.width)x\(image.height))")
    } else {
        print("Error: Could not write image to \(path)")
    }
}

func loadImage(from path: String) -> CGImage? {
    guard let provider = CGDataProvider(filename: path) else { return nil }
    if path.hasSuffix(".jpg") || path.hasSuffix(".jpeg") {
        return CGImage(jpegDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    } else {
        return CGImage(pngDataProviderSource: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}

// 1. Process Feature Graphic (Exact 1024 x 500 px)
func processFeatureGraphic() {
    let sourcePath = "/Users/kelechi/.gemini/antigravity-ide/brain/c23170ad-742b-4317-a4a6-5063e7cf11b1/dayflow_feature_graphic_1788172911643.jpg"
    guard let src = loadImage(from: sourcePath) else {
        print("Could not load generated feature graphic")
        return
    }

    let targetWidth = 1024
    let targetHeight = 500
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

    guard let context = CGContext(
        data: nil,
        width: targetWidth,
        height: targetHeight,
        bitsPerComponent: 8,
        bytesPerRow: targetWidth * 4,
        space: colorSpace,
        bitmapInfo: bitmapInfo
    ) else {
        print("Failed to create context for feature graphic")
        return
    }

    context.interpolationQuality = .high
    
    // Scale and center crop to exactly 1024 x 500
    let srcW = Double(src.width)
    let srcH = Double(src.height)
    let scale = max(Double(targetWidth) / srcW, Double(targetHeight) / srcH)
    let drawW = srcW * scale
    let drawH = srcH * scale
    let drawX = (Double(targetWidth) - drawW) / 2.0
    let drawY = (Double(targetHeight) - drawH) / 2.0

    context.draw(src, in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))

    if let outImage = context.makeImage() {
        saveImage(outImage, to: "assets/feature_graphic.png")
        saveImage(outImage, to: "assets/feature_graphic.jpg", asJPEG: true)
    }
}

// 2. Clean and format screenshots to exact 9:16 (1080 x 1920 px)
struct ScreenshotConfig {
    let originalFilename: String
    let cleanFilename: String
    let slideFilename: String
    let title: String
    let subtitle: String
}

func processScreenshots() {
    let configs: [ScreenshotConfig] = [
        ScreenshotConfig(
            originalFilename: "Screenshot_1788172595.png",
            cleanFilename: "assets/Screenshot_1788172595.png",
            slideFilename: "assets/playstore_slide_1.png",
            title: "Plan Your Day, See It Flow",
            subtitle: "Minimalist visual timeline & real-time progress ring"
        ),
        ScreenshotConfig(
            originalFilename: "Screenshot_1788172600.png",
            cleanFilename: "assets/Screenshot_1788172600.png",
            slideFilename: "assets/playstore_slide_2.png",
            title: "Flexible Task Management",
            subtitle: "Organize with priorities, custom categories & time blocks"
        ),
        ScreenshotConfig(
            originalFilename: "Screenshot_1788172609.png",
            cleanFilename: "assets/Screenshot_1788172609.png",
            slideFilename: "assets/playstore_slide_3.png",
            title: "Search & Routine History",
            subtitle: "Instant filters, completion tracking & daily logs"
        ),
        ScreenshotConfig(
            originalFilename: "Screenshot_1788172616.png",
            cleanFilename: "assets/Screenshot_1788172616.png",
            slideFilename: "assets/playstore_slide_4.png",
            title: "Productivity Insights & Streaks",
            subtitle: "Score metrics, weekly completion rates & category charts"
        )
    ]

    let outW = 1080
    let outH = 1920
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

    for config in configs {
        let inputPath = "assets/\(config.originalFilename)"
        guard let src = loadImage(from: inputPath) else {
            print("Could not find input screenshot: \(inputPath)")
            continue
        }

        // The image has size 1280 x 2856.
        // In CGImage.cropping:
        // y=0 is top, height=2856 is bottom.
        // Status bar at top is 0..120px.
        // Home indicator at bottom is 2760..2856.
        // So crop from y = 120, height = 2856 - 120 - 90 = 2646.
        let cropY = 120.0
        let cropH = Double(src.height) - 120.0 - 90.0
        let cropRect = CGRect(x: 0, y: cropY, width: Double(src.width), height: cropH)
        
        let cropped = src.cropping(to: cropRect) ?? src

        // --- Step A: Clean Standalone App Screenshot (9:16 - 1080 x 1920) ---
        guard let cleanCtx = CGContext(
            data: nil,
            width: outW,
            height: outH,
            bitsPerComponent: 8,
            bytesPerRow: outW * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { continue }

        cleanCtx.interpolationQuality = .high

        // App background fill (#F8FAFC)
        cleanCtx.setFillColor(red: 248.0/255.0, green: 250.0/255.0, blue: 252.0/255.0, alpha: 1.0)
        cleanCtx.fill(CGRect(x: 0, y: 0, width: outW, height: outH))

        // Scale to fit nicely inside 1080 x 1920 with vertical centering
        let fitScale = min(Double(outW) / Double(cropped.width), Double(outH) / Double(cropped.height))
        let drawW = Double(cropped.width) * fitScale
        let drawH = Double(cropped.height) * fitScale
        let drawX = (Double(outW) - drawW) / 2.0
        let drawY = (Double(outH) - drawH) / 2.0

        cleanCtx.draw(cropped, in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))

        if let cleanImg = cleanCtx.makeImage() {
            saveImage(cleanImg, to: config.cleanFilename)
        }

        // --- Step B: Premium Showcase Marketing Slide (9:16 - 1080 x 1920) ---
        guard let slideCtx = CGContext(
            data: nil,
            width: outW,
            height: outH,
            bitsPerComponent: 8,
            bytesPerRow: outW * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else { continue }

        slideCtx.interpolationQuality = .high

        // Background Gradient: Soft Calm Indigo to Light Ice Blue
        let colors = [
            NSColor(red: 0.92, green: 0.94, blue: 1.0, alpha: 1.0).cgColor,
            NSColor(red: 0.98, green: 0.99, blue: 1.0, alpha: 1.0).cgColor
        ] as CFArray
        let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 1.0])!
        slideCtx.drawLinearGradient(gradient, start: CGPoint(x: Double(outW)/2.0, y: Double(outH)), end: CGPoint(x: Double(outW)/2.0, y: 0), options: [])

        // Draw Text using NSGraphicsContext
        NSGraphicsContext.saveGraphicsState()
        let nsCtx = NSGraphicsContext(cgContext: slideCtx, flipped: false)
        NSGraphicsContext.current = nsCtx

        // Title styling
        let titleFont = NSFont.systemFont(ofSize: 52, weight: .black)
        let titleStyle = NSMutableParagraphStyle()
        titleStyle.alignment = .center
        titleStyle.lineBreakMode = .byWordWrapping
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: titleFont,
            .foregroundColor: NSColor(red: 0.06, green: 0.09, blue: 0.16, alpha: 1.0),
            .paragraphStyle: titleStyle
        ]

        // Subtitle styling
        let subFont = NSFont.systemFont(ofSize: 28, weight: .medium)
        let subStyle = NSMutableParagraphStyle()
        subStyle.alignment = .center
        subStyle.lineBreakMode = .byWordWrapping
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: subFont,
            .foregroundColor: NSColor(red: 0.31, green: 0.42, blue: 1.0, alpha: 1.0),
            .paragraphStyle: subStyle
        ]

        let titleRect = CGRect(x: 60, y: Double(outH) - 170, width: Double(outW) - 120, height: 80)
        let subRect = CGRect(x: 60, y: Double(outH) - 230, width: Double(outW) - 120, height: 60)

        NSString(string: config.title).draw(in: titleRect, withAttributes: titleAttrs)
        NSString(string: config.subtitle).draw(in: subRect, withAttributes: subAttrs)

        NSGraphicsContext.restoreGraphicsState()

        // Mockup frame for the app screen
        let phoneW = 740.0
        let phoneH = 1520.0
        let phoneX = (Double(outW) - phoneW) / 2.0
        let phoneY = 40.0

        let phoneRect = CGRect(x: phoneX, y: phoneY, width: phoneW, height: phoneH)
        let phonePath = CGPath(roundedRect: phoneRect, cornerWidth: 44, cornerHeight: 44, transform: nil)

        // Drop shadow for phone mockup
        slideCtx.saveGState()
        slideCtx.setShadow(offset: CGSize(width: 0, height: -12), blur: 36, color: NSColor(red: 0.1, green: 0.15, blue: 0.3, alpha: 0.18).cgColor)
        slideCtx.setFillColor(NSColor.white.cgColor)
        slideCtx.addPath(phonePath)
        slideCtx.fillPath()
        slideCtx.restoreGState()

        // Clip to phone frame and draw screenshot
        slideCtx.saveGState()
        slideCtx.addPath(phonePath)
        slideCtx.clip()

        slideCtx.draw(cropped, in: phoneRect)
        
        // Outline border for clean phone bezel
        slideCtx.setStrokeColor(NSColor(red: 0.85, green: 0.88, blue: 0.94, alpha: 1.0).cgColor)
        slideCtx.setLineWidth(4.0)
        slideCtx.addPath(phonePath)
        slideCtx.strokePath()

        slideCtx.restoreGState()

        if let slideImg = slideCtx.makeImage() {
            saveImage(slideImg, to: config.slideFilename)
        }
    }
}

print("Starting Google Play Store asset generation...")
processFeatureGraphic()
processScreenshots()
print("All Google Play Store assets successfully generated!")
