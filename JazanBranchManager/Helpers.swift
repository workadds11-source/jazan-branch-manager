import SwiftUI
import UIKit
import UniformTypeIdentifiers
import ImageIO
import CoreLocation

enum Theme {
    // هوية العربية al arabia — بنفسجي وأبيض
    static let purple = Color(red: 0.404, green: 0.349, blue: 0.651) // #6759A6
    static let purpleDark = Color(red: 0.29, green: 0.24, blue: 0.49)
    static let purpleLight = Color(red: 0.55, green: 0.48, blue: 0.78)
    static let lavender = Color(red: 0.93, green: 0.92, blue: 0.98)
}

func fmtDate(_ d: Date) -> String {
    let f = DateFormatter(); f.dateStyle = .medium; f.locale = Locale(identifier: "ar")
    return f.string(from: d)
}

// MARK: - CSV (Excel) export/import with Arabic headers + UTF-8 BOM
enum CSV {
    static func make(headers: [String], rows: [[String]]) -> Data {
        func esc(_ s: String) -> String {
            "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var text = "\u{FEFF}" + headers.map(esc).joined(separator: ",") + "\n"
        for r in rows { text += r.map(esc).joined(separator: ",") + "\n" }
        return Data(text.utf8)
    }
    static func parse(_ data: Data) -> [[String]] {
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        var rows: [[String]] = []
        for line in text.components(separatedBy: .newlines) where !line.isEmpty {
            var fields: [String] = []; var cur = ""; var inQ = false
            var chars = Array(line); var i = 0
            while i < chars.count {
                let ch = chars[i]
                if ch == "\"" {
                    if inQ, i + 1 < chars.count, chars[i + 1] == "\"" { cur.append("\""); i += 1 }
                    else { inQ.toggle() }
                } else if ch == "," && !inQ { fields.append(cur); cur = "" }
                else { cur.append(ch) }
                i += 1
            }
            fields.append(cur)
            rows.append(fields.map { $0.trimmingCharacters(in: .whitespaces) })
        }
        return rows
    }
}

struct ExportFile: Transferable {
    let data: Data; let filename: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { $0.data }
            .suggestedFileName { $0.filename }
    }
}
struct KMLFile: Transferable {
    let data: Data; let filename: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .xml) { $0.data }
            .suggestedFileName { $0.filename }
    }
}

// MARK: - Print + Share
func printHTML(title: String, body: String) {
    let html = """
    <html dir="rtl"><head><meta charset="utf-8"><style>
    body{font-family:-apple-system;font-size:13px} table{width:100%;border-collapse:collapse}
    td,th{border:1px solid #999;padding:6px;text-align:right} h2{color:#6759A6}
    </style></head><body><h2>\(title)</h2>\(body)</body></html>
    """
    let fmt = UIMarkupTextPrintFormatter(markupText: html)
    let pc = UIPrintInteractionController.shared
    pc.printFormatter = fmt
    let info = UIPrintInfo(dictionary: nil)
    info.jobName = title; info.outputType = .general
    pc.printInfo = info
    pc.present(animated: true)
}

func tableHTML(headers: [String], rows: [[String]]) -> String {
    var h = "<table><tr>" + headers.map { "<th>\($0)</th>" }.joined() + "</tr>"
    for r in rows { h += "<tr>" + r.map { "<td>\($0)</td>" }.joined() + "</tr>" }
    return h + "</table>"
}

struct ShareButtons: View {
    let text: String
    var body: some View {
        Menu {
            ShareLink(item: text) { Label("مشاركة…", systemImage: "square.and.arrow.up") }
            Button {
                let q = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let u = URL(string: "https://wa.me/?text=\(q)") { UIApplication.shared.open(u) }
            } label: { Label("واتساب", systemImage: "message.fill") }
            Button {
                let q = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let u = URL(string: "mailto:?body=\(q)") { UIApplication.shared.open(u) }
            } label: { Label("إيميل", systemImage: "envelope.fill") }
        } label: { Image(systemName: "square.and.arrow.up") }
    }
}

// Toolbar: export / import / print / share for a section
struct SectionToolbar: View {
    let title: String
    let headers: [String]
    let rows: [[String]]
    var onImport: (([[String]]) -> Void)? = nil
    @State private var importing = false

    var body: some View {
        HStack(spacing: 16) {
            ShareLink(item: ExportFile(data: CSV.make(headers: headers, rows: rows),
                                       filename: "\(title).csv"),
                      preview: SharePreview(title)) {
                Image(systemName: "square.and.arrow.down.on.square")
            }
            if onImport != nil {
                Button { importing = true } label: { Image(systemName: "square.and.arrow.up.on.square") }
            }
            Button {
                printHTML(title: title, body: tableHTML(headers: headers, rows: rows))
            } label: { Image(systemName: "printer.fill") }
            ShareButtons(text: title + "\n" + rows.map { $0.joined(separator: " | ") }.joined(separator: "\n"))
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.commaSeparatedText, .plainText]) { result in
            guard let url = try? result.get(),
                  url.startAccessingSecurityScopedResource() else { return }
            defer { url.stopAccessingSecurityScopedResource() }
            if let data = try? Data(contentsOf: url) { onImport?(CSV.parse(data)) }
        }
    }
}

// MARK: - Photo EXIF (date + GPS) for reports
struct PhotoMeta { var date: Date?; var latitude: Double?; var longitude: Double? }

func photoMetadata(_ data: Data) -> PhotoMeta {
    var meta = PhotoMeta()
    guard let src = CGImageSourceCreateWithData(data as CFData, nil),
          let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any] else { return meta }
    if let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any],
       let s = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String {
        let f = DateFormatter(); f.dateFormat = "yyyy:MM:dd HH:mm:ss"
        meta.date = f.date(from: s)
    }
    if let gps = props[kCGImagePropertyGPSDictionary as String] as? [String: Any] {
        if let lat = gps[kCGImagePropertyGPSLatitude as String] as? Double {
            meta.latitude = (gps[kCGImagePropertyGPSLatitudeRef as String] as? String) == "S" ? -lat : lat
        }
        if let lon = gps[kCGImagePropertyGPSLongitude as String] as? Double {
            meta.longitude = (gps[kCGImagePropertyGPSLongitudeRef as String] as? String) == "W" ? -lon : lon
        }
    }
    return meta
}

func reverseGeocode(lat: Double, lon: Double, completion: @escaping (String, String) -> Void) {
    CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: lat, longitude: lon)) { places, _ in
        let p = places?.first
        completion(p?.subLocality ?? p?.locality ?? "", p?.thoroughfare ?? "")
    }
}

func openGoogleMaps(lat: Double, lon: Double) {
    if let u = URL(string: "https://www.google.com/maps/search/?api=1&query=\(lat),\(lon)") {
        UIApplication.shared.open(u)
    }
}
