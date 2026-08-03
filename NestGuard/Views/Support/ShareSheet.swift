//
//  ShareSheet.swift
//  NestGuard
//
//  UIActivityViewController bridge + a small PDF renderer used by the Report
//  Builder to export a farm report as a real, shareable file.
//

import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

enum ReportPDF {
    /// Renders a multi-section report to a PDF and returns the file URL.
    static func make(title: String, sections: [(String, [String])]) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792    // US Letter @72dpi
        let margin: CGFloat = 48
        let bounds = CGRect(x: 0, y: 0, width: pageW, height: pageH)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("NestGuard-Report.pdf")

        let titleAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 26, weight: .bold),
            .foregroundColor: UIColor(red: 0.18, green: 0.30, blue: 0.24, alpha: 1)
        ]
        let headAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 16, weight: .semibold),
            .foregroundColor: UIColor(red: 0.30, green: 0.55, blue: 0.35, alpha: 1)
        ]
        let bodyAttr: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin
                title.draw(at: CGPoint(x: margin, y: y), withAttributes: titleAttr)
                y += 40
                let stamp = "Generated \(Fmt.dateTime.string(from: Date())) · NestGuard (offline)"
                stamp.draw(at: CGPoint(x: margin, y: y), withAttributes: bodyAttr)
                y += 28

                for (head, lines) in sections {
                    if y > pageH - margin - 60 { ctx.beginPage(); y = margin }
                    head.draw(at: CGPoint(x: margin, y: y), withAttributes: headAttr)
                    y += 24
                    for line in lines {
                        if y > pageH - margin - 24 { ctx.beginPage(); y = margin }
                        ("• " + line).draw(at: CGPoint(x: margin + 8, y: y), withAttributes: bodyAttr)
                        y += 18
                    }
                    y += 14
                }
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }
}
