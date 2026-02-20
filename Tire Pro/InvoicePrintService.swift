//
//  InvoicePrintService.swift
//  Tire Pro
//

import UIKit
import Foundation

enum InvoicePrintService {
    struct ShopDetails {
        var name: String
        var address: String?
        var phone: String?
        var email: String?
        var hours: String?
        var logo: UIImage?
    }

    // MARK: - Public API

    /// Generates the quote PDF, writes it to a temp file, and returns its file URL.
    /// Use this when you want to show a SwiftUI ShareSheet (activity items).
    static func quotePDFURL(
        shop: ShopDetails?,
        shopName: String,
        title: String,
        tireSize: String,
        tireBrand: String,
        tireType: String,
        qty: Int,
        costPerTire: Double?,          // optional (hide when nil)
        profitPerTire: Double?,        // optional (hide when nil)
        levyPerTire: Double,
        suppliesPerTire: Double,
        gstPercent: Double,
        pstPercent: Double,
        applyGST: Bool,
        applyPST: Bool,
        subtotalPerTire: Double,       // per tire subtotal BEFORE tax (includes fees)
        gstTotal: Double,              // total for set
        pstTotal: Double,              // total for set
        total: Double                  // total for set
    ) -> URL? {

        let pdfData = makeProfessionalPDF(
            shop: shop,
            shopName: shopName,
            title: title,
            tireSize: tireSize,
            tireBrand: tireBrand,
            tireType: tireType,
            qty: qty,
            costPerTire: costPerTire,
            profitPerTire: profitPerTire,
            levyPerTire: levyPerTire,
            suppliesPerTire: suppliesPerTire,
            gstPercent: gstPercent,
            pstPercent: pstPercent,
            applyGST: applyGST,
            applyPST: applyPST,
            subtotalPerTire: subtotalPerTire,
            gstTotal: gstTotal,
            pstTotal: pstTotal,
            total: total
        )

        let tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent(
            safeFilename("\(shopName)-\(title)") + ".pdf"
        )

        do {
            try pdfData.write(to: tmpURL, options: [.atomic])
            return tmpURL
        } catch {
            print("❌ Failed to write quote PDF: \(error)")
            return nil
        }
    }

    /// One-call share using UIKit share sheet (works from anywhere).
    static func shareQuote(
        shop: ShopDetails?,
        shopName: String,
        title: String,
        tireSize: String,
        tireBrand: String,
        tireType: String,
        qty: Int,
        costPerTire: Double?,
        profitPerTire: Double?,
        levyPerTire: Double,
        suppliesPerTire: Double,
        gstPercent: Double,
        pstPercent: Double,
        applyGST: Bool,
        applyPST: Bool,
        subtotalPerTire: Double,
        gstTotal: Double,
        pstTotal: Double,
        total: Double
    ) {
        guard let presenter = topMostViewController() else {
            print("⚠️ No presenter for share sheet")
            return
        }

        guard let tmpURL = quotePDFURL(
            shop: shop,
            shopName: shopName,
            title: title,
            tireSize: tireSize,
            tireBrand: tireBrand,
            tireType: tireType,
            qty: qty,
            costPerTire: costPerTire,
            profitPerTire: profitPerTire,
            levyPerTire: levyPerTire,
            suppliesPerTire: suppliesPerTire,
            gstPercent: gstPercent,
            pstPercent: pstPercent,
            applyGST: applyGST,
            applyPST: applyPST,
            subtotalPerTire: subtotalPerTire,
            gstTotal: gstTotal,
            pstTotal: pstTotal,
            total: total
        ) else { return }

        let shareText = "Tire quote from \(shopName): \(title)"
        let activity = UIActivityViewController(activityItems: [tmpURL, shareText], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = presenter.view
        presenter.present(activity, animated: true)
    }

    /// One-call print using iOS print dialog.
    static func printQuote(
        shop: ShopDetails?,
        shopName: String,
        title: String,
        tireSize: String,
        tireBrand: String,
        tireType: String,
        qty: Int,
        costPerTire: Double?,
        profitPerTire: Double?,
        levyPerTire: Double,
        suppliesPerTire: Double,
        gstPercent: Double,
        pstPercent: Double,
        applyGST: Bool,
        applyPST: Bool,
        subtotalPerTire: Double,
        gstTotal: Double,
        pstTotal: Double,
        total: Double
    ) {
        guard topMostViewController() != nil else {
            print("⚠️ No presenter for print")
            return
        }

        let pdfData = makeProfessionalPDF(
            shop: shop,
            shopName: shopName,
            title: title,
            tireSize: tireSize,
            tireBrand: tireBrand,
            tireType: tireType,
            qty: qty,
            costPerTire: costPerTire,
            profitPerTire: profitPerTire,
            levyPerTire: levyPerTire,
            suppliesPerTire: suppliesPerTire,
            gstPercent: gstPercent,
            pstPercent: pstPercent,
            applyGST: applyGST,
            applyPST: applyPST,
            subtotalPerTire: subtotalPerTire,
            gstTotal: gstTotal,
            pstTotal: pstTotal,
            total: total
        )

        let printController = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil)
        info.outputType = .general
        info.jobName = "\(shopName) - \(title)"
        printController.printInfo = info
        printController.showsNumberOfCopies = true
        printController.printingItem = pdfData

        // Most reliable on iPhone/iPad
        printController.present(animated: true, completionHandler: nil)
    }

    // MARK: - PDF Generator (Mitchell-Style Layout)

    private static func makeProfessionalPDF(
        shop: ShopDetails?,
        shopName: String,
        title: String,
        tireSize: String,
        tireBrand: String,
        tireType: String,
        qty: Int,
        costPerTire: Double?,
        profitPerTire: Double?,
        levyPerTire: Double,
        suppliesPerTire: Double,
        gstPercent: Double,
        pstPercent: Double,
        applyGST: Bool,
        applyPST: Bool,
        subtotalPerTire: Double,   // per tire
        gstTotal: Double,          // set total
        pstTotal: Double,          // set total
        total: Double              // set total
    ) -> Data {

        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let money: (Double) -> String = { v in
            let f = NumberFormatter()
            f.numberStyle = .currency
            f.currencyCode = "CAD"
            return f.string(from: NSNumber(value: v)) ?? String(format: "$%.2f", v)
        }

        let dateString: String = {
            let df = DateFormatter()
            df.dateStyle = .medium
            df.timeStyle = .none
            return df.string(from: Date())
        }()

        let qtySafe = max(1, qty)
        let subtotalSet = subtotalPerTire * Double(qtySafe)

        // Fonts - Mitchell style uses consistent, readable fonts
        let titleFont = UIFont.systemFont(ofSize: 18, weight: .bold)
        let headerFont = UIFont.systemFont(ofSize: 11, weight: .bold)
        let bodyFont = UIFont.systemFont(ofSize: 10, weight: .regular)
        let bodyBold = UIFont.systemFont(ofSize: 10, weight: .bold)
        let monoFont = UIFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular)
        let monoBold = UIFont.monospacedDigitSystemFont(ofSize: 10, weight: .bold)
        let smallFont = UIFont.systemFont(ofSize: 9, weight: .regular)

        // Colors - black and white for professional printing
        let black = UIColor.black
        let darkGray = UIColor.darkGray
        let lightGray = UIColor.lightGray
        let veryLightGray = UIColor(white: 0.95, alpha: 1.0)

        // Layout
        let margin: CGFloat = 40
        let left = margin
        let right = pageRect.width - margin
        let width = right - left

        // Drawing helpers
        func draw(_ text: String, font: UIFont, x: CGFloat, y: CGFloat, color: UIColor = .black) {
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attrs)
        }

        func drawRight(_ text: String, font: UIFont, xRight: CGFloat, y: CGFloat, color: UIColor = .black) {
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let size = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: CGPoint(x: xRight - size.width, y: y), withAttributes: attrs)
        }

        func drawCentered(_ text: String, font: UIFont, y: CGFloat, centerX: CGFloat, color: UIColor = .black) {
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
            let size = (text as NSString).size(withAttributes: attrs)
            (text as NSString).draw(at: CGPoint(x: centerX - size.width / 2, y: y), withAttributes: attrs)
        }

        func hLine(y: CGFloat, lineWidth: CGFloat = 0.5) {
            let path = UIBezierPath()
            path.move(to: CGPoint(x: left, y: y))
            path.addLine(to: CGPoint(x: right, y: y))
            black.setStroke()
            path.lineWidth = lineWidth
            path.stroke()
        }

        func vLine(x: CGFloat, yStart: CGFloat, yEnd: CGFloat, lineWidth: CGFloat = 0.5) {
            let path = UIBezierPath()
            path.move(to: CGPoint(x: x, y: yStart))
            path.addLine(to: CGPoint(x: x, y: yEnd))
            black.setStroke()
            path.lineWidth = lineWidth
            path.stroke()
        }

        func rect(_ rect: CGRect, lineWidth: CGFloat = 0.5, fill: UIColor? = nil) {
            let path = UIBezierPath(rect: rect)
            if let fill = fill {
                fill.setFill()
                path.fill()
            }
            black.setStroke()
            path.lineWidth = lineWidth
            path.stroke()
        }

        return renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            // MITCHELL-STYLE HEADER BOX
            let headerBox = CGRect(x: left, y: y, width: width, height: 110)
            rect(headerBox, lineWidth: 1.0)

            // Left side - Logo, Shop name and document type
            var nameX = left + 8
            let nameY = y + 8
            if let logo = shop?.logo {
                let maxLogoSize: CGFloat = 60
                let aspect = logo.size.width == 0 ? 1 : (logo.size.height / logo.size.width)
                let drawWidth: CGFloat = maxLogoSize
                let drawHeight: CGFloat = max(1, min(maxLogoSize, drawWidth * aspect))
                let logoRect = CGRect(x: left + 8, y: y + 8, width: drawWidth, height: drawHeight)
                logo.draw(in: logoRect)
                nameX = logoRect.maxX + 10
            }
            let headerName = shop?.name ?? shopName
            draw(headerName, font: titleFont, x: nameX, y: nameY, color: black)
            draw(title.uppercased(), font: headerFont, x: nameX, y: nameY + 24, color: black)

            var infoY = nameY + 42
            if let addr = shop?.address, !addr.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                draw(addr, font: smallFont, x: nameX, y: infoY, color: darkGray)
                infoY += 12
            }
            if let phone = shop?.phone, !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                draw("Tel: \(phone)", font: smallFont, x: nameX, y: infoY, color: darkGray)
                infoY += 12
            }
            if let email = shop?.email, !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                draw(email, font: smallFont, x: nameX, y: infoY, color: darkGray)
                infoY += 12
            }
            if let hours = shop?.hours, !hours.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                draw("Hours: \(hours)", font: smallFont, x: nameX, y: infoY, color: darkGray)
            }

            // Right side - Date and Quote info
            let rightInfoX = right - 150
            draw("DATE:", font: bodyBold, x: rightInfoX, y: y + 8, color: black)
            draw(dateString, font: bodyFont, x: rightInfoX + 40, y: y + 8, color: black)
            
            draw("QUOTE #:", font: bodyBold, x: rightInfoX, y: y + 24, color: black)
            let quoteNum = String(Int(Date().timeIntervalSince1970) % 100000)
            draw(quoteNum, font: bodyFont, x: rightInfoX + 55, y: y + 24, color: black)

            // Vertical divider in header
            vLine(x: rightInfoX - 10, yStart: y, yEnd: y + 110, lineWidth: 1.0)

            y += 120

            // PARTS SECTION HEADER
            let sectionHeaderRect = CGRect(x: left, y: y, width: width, height: 20)
            rect(sectionHeaderRect, lineWidth: 1.0, fill: veryLightGray)
            draw("PARTS", font: headerFont, x: left + 8, y: y + 5, color: black)
            y += 20

            // PARTS TABLE HEADER
            let tableHeaderRect = CGRect(x: left, y: y, width: width, height: 18)
            rect(tableHeaderRect, lineWidth: 1.0, fill: lightGray)

            // Column positions
            let colQtyX = left + 8
            let colQtyWidth: CGFloat = 40
            let colDescX = colQtyX + colQtyWidth
            let colDescWidth: CGFloat = width - 260
            let colUnitX = colDescX + colDescWidth
            let colUnitWidth: CGFloat = 80
            let colExtX = colUnitX + colUnitWidth

            // Table column headers
            draw("QTY", font: headerFont, x: colQtyX, y: y + 4, color: black)
            draw("DESCRIPTION", font: headerFont, x: colDescX, y: y + 4, color: black)
            drawRight("UNIT PRICE", font: headerFont, xRight: colUnitX + colUnitWidth - 8, y: y + 4, color: black)
            drawRight("EXTENDED", font: headerFont, xRight: right - 8, y: y + 4, color: black)

            // Draw vertical lines in header
            vLine(x: colDescX, yStart: y, yEnd: y + 18, lineWidth: 1.0)
            vLine(x: colUnitX, yStart: y, yEnd: y + 18, lineWidth: 1.0)
            vLine(x: colExtX, yStart: y, yEnd: y + 18, lineWidth: 1.0)

            y += 18

            // PARTS TABLE ROWS
            let rowHeight: CGFloat = 36
            let mainItemRect = CGRect(x: left, y: y, width: width, height: rowHeight)
            rect(mainItemRect, lineWidth: 1.0)

            // Draw vertical lines for main row
            vLine(x: colDescX, yStart: y, yEnd: y + rowHeight, lineWidth: 1.0)
            vLine(x: colUnitX, yStart: y, yEnd: y + rowHeight, lineWidth: 1.0)
            vLine(x: colExtX, yStart: y, yEnd: y + rowHeight, lineWidth: 1.0)

            // Main item data
            draw("\(qtySafe)", font: monoFont, x: colQtyX, y: y + 6, color: black)
            
            // Description with part number style
            let partDesc1 = "\(tireType) - \(tireSize)"
            let partDesc2 = tireBrand.trimmingCharacters(in: .whitespacesAndNewlines)
            draw(partDesc1, font: bodyBold, x: colDescX, y: y + 6, color: black)
            if !partDesc2.isEmpty {
                draw(partDesc2, font: bodyFont, x: colDescX, y: y + 20, color: darkGray)
            }

            drawRight(money(subtotalPerTire), font: monoFont, xRight: colUnitX + colUnitWidth - 8, y: y + 6, color: black)
            drawRight(money(subtotalSet), font: monoBold, xRight: right - 8, y: y + 6, color: black)

            y += rowHeight

            // Additional fee rows if present
            var feeRows: [(String, Double, Double)] = []
            
            if levyPerTire > 0 {
                feeRows.append(("Environmental Tire Levy", levyPerTire, levyPerTire * Double(qtySafe)))
            }
            if suppliesPerTire > 0 {
                feeRows.append(("Shop Supplies", suppliesPerTire, suppliesPerTire * Double(qtySafe)))
            }

            for (feeDesc, feeUnit, feeExt) in feeRows {
                let feeRect = CGRect(x: left, y: y, width: width, height: 20)
                rect(feeRect, lineWidth: 1.0)
                
                vLine(x: colDescX, yStart: y, yEnd: y + 20, lineWidth: 1.0)
                vLine(x: colUnitX, yStart: y, yEnd: y + 20, lineWidth: 1.0)
                vLine(x: colExtX, yStart: y, yEnd: y + 20, lineWidth: 1.0)

                draw("\(qtySafe)", font: monoFont, x: colQtyX, y: y + 4, color: black)
                draw(feeDesc, font: bodyFont, x: colDescX, y: y + 4, color: darkGray)
                drawRight(money(feeUnit), font: monoFont, xRight: colUnitX + colUnitWidth - 8, y: y + 4, color: black)
                drawRight(money(feeExt), font: monoFont, xRight: right - 8, y: y + 4, color: black)
                
                y += 20
            }

            // Empty rows for Mitchell style (typically 3-4 more rows)
            for _ in 0..<3 {
                let emptyRect = CGRect(x: left, y: y, width: width, height: 20)
                rect(emptyRect, lineWidth: 1.0)
                vLine(x: colDescX, yStart: y, yEnd: y + 20, lineWidth: 1.0)
                vLine(x: colUnitX, yStart: y, yEnd: y + 20, lineWidth: 1.0)
                vLine(x: colExtX, yStart: y, yEnd: y + 20, lineWidth: 1.0)
                y += 20
            }

            y += 10

            // TOTALS SECTION (right-aligned Mitchell style)
            let totalsWidth: CGFloat = 220
            let totalsX = right - totalsWidth
            let totalsLabelX = totalsX + 8
            let totalsValueX = right - 8

            func totalsRow(_ label: String, _ value: String, height: CGFloat = 22, bgColor: UIColor? = nil, isBold: Bool = false) {
                let rowRect = CGRect(x: totalsX, y: y, width: totalsWidth, height: height)
                rect(rowRect, lineWidth: 1.0, fill: bgColor)
                
                let font = isBold ? bodyBold : bodyFont
                let valueFont = isBold ? monoBold : monoFont
                
                draw(label, font: font, x: totalsLabelX, y: y + (height - 12) / 2, color: black)
                drawRight(value, font: valueFont, xRight: totalsValueX, y: y + (height - 12) / 2, color: black)
                
                y += height
            }

            // Parts subtotal
            totalsRow("PARTS SUBTOTAL:", money(subtotalSet), bgColor: veryLightGray, isBold: true)
            
            // Taxes
            if applyGST {
                totalsRow("GST (\(formatPercent(gstPercent))%):", money(gstTotal))
            }
            if applyPST {
                totalsRow("PST (\(formatPercent(pstPercent))%):", money(pstTotal))
            }

            // Grand total
            totalsRow("TOTAL:", money(total), height: 28, bgColor: veryLightGray, isBold: true)

            // Optional breakdown section (bottom left)
            if costPerTire != nil || profitPerTire != nil {
                var by = y - CGFloat(feeRows.count * 20 + 88) // Position it aligned with totals
                
                draw("Per Tire Breakdown:", font: headerFont, x: left, y: by, color: black)
                by += 16
                
                func breakdownLine(_ label: String, _ value: Double) {
                    draw("• \(label):", font: bodyFont, x: left + 8, y: by, color: darkGray)
                    draw(money(value), font: monoFont, x: left + 120, y: by, color: black)
                    by += 14
                }
                
                if let cost = costPerTire {
                    breakdownLine("Cost", cost)
                }
                if let profit = profitPerTire {
                    breakdownLine("Profit", profit)
                }
                if levyPerTire > 0 {
                    breakdownLine("Tire Levy", levyPerTire)
                }
                if suppliesPerTire > 0 {
                    breakdownLine("Shop Supplies", suppliesPerTire)
                }
            }

            // Footer
            y = pageRect.height - margin - 30
            hLine(y: y, lineWidth: 1.0)
            y += 8
            draw("This quote is valid for 30 days from the date above.", font: smallFont, x: left, y: y, color: darkGray)
            y += 12
            draw("Generated by TirePro", font: smallFont, x: left, y: y, color: lightGray)
            drawRight("Thank you for your business!", font: smallFont, xRight: right, y: y, color: darkGray)
        }
    }

    // MARK: - Presenter helpers (reliable)

    private static func topMostViewController() -> UIViewController? {
        guard let root = activeKeyWindow()?.rootViewController else { return nil }
        return topViewController(from: root)
    }

    private static func activeKeyWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }
    }

    private static func topViewController(from root: UIViewController) -> UIViewController {
        if let nav = root as? UINavigationController, let visible = nav.visibleViewController {
            return topViewController(from: visible)
        }
        if let tab = root as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        if let presented = root.presentedViewController {
            return topViewController(from: presented)
        }
        return root
    }

    // MARK: - Utilities

    private static func safeFilename(_ s: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(.init(charactersIn: "-_ "))
        let cleaned = String(s.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" })
        return cleaned
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "__", with: "_")
    }

    private static func formatPercent(_ value: Double) -> String {
        if value == floor(value) { return String(Int(value)) }
        return String(format: "%.1f", value)
    }
}

