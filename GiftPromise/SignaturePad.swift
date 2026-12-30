import SwiftUI
import UIKit

struct SignaturePad: View {
    @Binding var lines: [[CGPoint]]

    var body: some View {
        Canvas { context, _ in
            for line in lines where line.count > 1 {
                var path = Path()
                path.move(to: line[0])
                for point in line.dropFirst() { path.addLine(to: point) }
                context.stroke(path, with: .color(.black),
                               style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            // A single tap still leaves a visible dot.
            for line in lines where line.count == 1 {
                let point = line[0]
                context.fill(Path(ellipseIn: CGRect(x: point.x - 2, y: point.y - 2, width: 4, height: 4)),
                             with: .color(.black))
            }
        }
        .frame(height: 180)
        .background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black, lineWidth: 2))
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if lines.isEmpty || lines[lines.count - 1].isEmpty {
                        lines.append([value.location])
                    } else if value.translation == .zero {
                        lines.append([value.location])
                    } else {
                        lines[lines.count - 1].append(value.location)
                    }
                }
                .onEnded { _ in lines.append([]) }
        )
        .accessibilityLabel("Donor signature pad. Sign with pen or finger.")
    }
}

enum SignatureRenderer {
    /// Renders the drawn strokes into a saved image, keeping the shape and
    /// proportions of what was drawn on the pad.
    static func pngBase64(from lines: [[CGPoint]]) -> String {
        let points = lines.flatMap { $0 }
        guard !points.isEmpty else { return "" }
        let minX = points.map(\.x).min() ?? 0
        let maxX = points.map(\.x).max() ?? 0
        let minY = points.map(\.y).min() ?? 0
        let maxY = points.map(\.y).max() ?? 0
        let drawnWidth = max(maxX - minX, 1)
        let drawnHeight = max(maxY - minY, 1)
        let canvasSize = CGSize(width: 900, height: 320)
        let padding: CGFloat = 30
        let scale = min((canvasSize.width - padding * 2) / drawnWidth,
                        (canvasSize.height - padding * 2) / drawnHeight)
        let offsetX = (canvasSize.width - drawnWidth * scale) / 2
        let offsetY = (canvasSize.height - drawnHeight * scale) / 2

        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let image = renderer.image { rendererContext in
            UIColor.white.setFill()
            rendererContext.fill(CGRect(origin: .zero, size: canvasSize))
            let context = rendererContext.cgContext
            context.setStrokeColor(UIColor.black.cgColor)
            context.setFillColor(UIColor.black.cgColor)
            context.setLineWidth(max(3, 3 * scale))
            context.setLineCap(.round)
            context.setLineJoin(.round)
            for line in lines where !line.isEmpty {
                let mapped = line.map {
                    CGPoint(x: offsetX + ($0.x - minX) * scale,
                            y: offsetY + ($0.y - minY) * scale)
                }
                if mapped.count == 1 {
                    let radius = max(3, 2 * scale)
                    context.fillEllipse(in: CGRect(x: mapped[0].x - radius,
                                                   y: mapped[0].y - radius,
                                                   width: radius * 2, height: radius * 2))
                } else {
                    context.beginPath()
                    context.move(to: mapped[0])
                    for point in mapped.dropFirst() { context.addLine(to: point) }
                    context.strokePath()
                }
            }
        }
        return image.pngData()?.base64EncodedString() ?? ""
    }

    static func image(fromBase64 base64: String) -> UIImage? {
        guard let data = Data(base64Encoded: base64) else { return nil }
        return UIImage(data: data)
    }
}
