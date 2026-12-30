import CoreText
import Foundation
import UIKit

enum ReceiptPDF {
    /// Builds a shareable Portable Document Format file on this device only.
    /// The pen signature image, or the typed signature words, are drawn
    /// inside the document so the signature travels with the receipt.
    static func makeFile(for receipt: GiftReceipt) -> URL? {
        let pageSize = CGSize(width: 612, height: 792) // Letter size, in points.
        let margin: CGFloat = 48
        let textWidth = pageSize.width - margin * 2
        let bodyFont = UIFont.systemFont(ofSize: 12)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 4
        let attributes: [NSAttributedString.Key: Any] = [
            .font: bodyFont,
            .paragraphStyle: paragraph,
            .foregroundColor: UIColor.black
        ]
        let attributedText = NSAttributedString(string: receipt.text, attributes: attributes)
        let textHeight = attributedText.boundingRect(
            with: CGSize(width: textWidth, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        ).height

        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))
        let data = renderer.pdfData { rendererContext in
            var y = margin
            rendererContext.beginPage()
            // Gold and green rule under the top of the first page.
            UIColor(red: 0.725, green: 0.592, blue: 0.357, alpha: 1).setFill()
            rendererContext.fill(CGRect(x: margin, y: y, width: textWidth / 2, height: 4))
            UIColor(red: 0.180, green: 0.490, blue: 0.196, alpha: 1).setFill()
            rendererContext.fill(CGRect(x: margin + textWidth / 2, y: y, width: textWidth / 2, height: 4))
            y += 18

            if y + textHeight > pageSize.height - margin {
                // Long receipt: draw the text across as many pages as needed.
                let framesetter = CTFramesetterCreateWithAttributedString(attributedText)
                var startIndex = 0
                var firstPage = true
                while startIndex < attributedText.length {
                    if !firstPage { rendererContext.beginPage() }
                    firstPage = false
                    let top = startIndex == 0 ? y : margin
                    let frameRect = CGRect(x: margin, y: top,
                                           width: textWidth,
                                           height: pageSize.height - top - margin)
                    // Core Text uses a bottom-left origin; flip into page space.
                    let context = rendererContext.cgContext
                    context.saveGState()
                    context.translateBy(x: 0, y: pageSize.height)
                    context.scaleBy(x: 1, y: -1)
                    let flippedRect = CGRect(x: frameRect.origin.x,
                                             y: pageSize.height - frameRect.origin.y - frameRect.height,
                                             width: frameRect.width,
                                             height: frameRect.height)
                    let path = CGPath(rect: flippedRect, transform: nil)
                    let frame = CTFramesetterCreateFrame(
                        framesetter,
                        CFRange(location: startIndex, length: 0),
                        path,
                        nil
                    )
                    CTFrameDraw(frame, context)
                    let visibleRange = CTFrameGetVisibleStringRange(frame)
                    context.restoreGState()
                    if visibleRange.length == 0 { break }
                    startIndex += visibleRange.length
                }
                y = pageSize.height - margin
            } else {
                attributedText.draw(in: CGRect(x: margin, y: y, width: textWidth, height: textHeight))
                y += textHeight + 24
            }

            // Signature block. Start a new page if it does not fit.
            if y + 170 > pageSize.height - margin {
                rendererContext.beginPage()
                y = margin
            }
            let heading = NSAttributedString(
                string: "Donor signature (\(receipt.signatureType.rawValue))",
                attributes: [.font: UIFont.boldSystemFont(ofSize: 12), .foregroundColor: UIColor.black]
            )
            heading.draw(at: CGPoint(x: margin, y: y))
            y += 24
            switch receipt.signatureType {
            case .pen:
                if let image = SignatureRenderer.image(fromBase64: receipt.signaturePNGBase64) {
                    image.draw(in: CGRect(x: margin, y: y, width: 360, height: 128))
                } else {
                    NSAttributedString(string: "Pen signature missing.",
                                       attributes: attributes).draw(at: CGPoint(x: margin, y: y))
                }
            case .bold:
                NSAttributedString(
                    string: receipt.signatureText,
                    attributes: [.font: UIFont.systemFont(ofSize: 34, weight: .heavy),
                                 .foregroundColor: UIColor.black]
                ).draw(at: CGPoint(x: margin, y: y))
            case .cursive:
                let cursiveFont = UIFont(name: "SnellRoundhand-Bold", size: 40)
                    ?? UIFont.italicSystemFont(ofSize: 34)
                NSAttributedString(
                    string: receipt.signatureText,
                    attributes: [.font: cursiveFont, .foregroundColor: UIColor.black]
                ).draw(at: CGPoint(x: margin, y: y))
            }
        }

        let fileName = "GiftWord-Receipt-\(receipt.id).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
