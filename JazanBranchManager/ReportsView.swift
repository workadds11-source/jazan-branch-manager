import SwiftUI

struct ReportForm: View {
    let postProcessing: Bool
    @State private var plateNumber = ""
    @State private var plateType = ""
    @State private var incidentTime = Date()
    @State private var neighborhood = ""
    @State private var street = ""
    @State private var damages = ""
    @State private var maintenance = ""
    @State private var team = "Team 1"
    @State private var supervisor = "مصعب محمد عثمان"
    @State private var photoPlateBefore: Data?
    @State private var photoBaseBefore: Data?
    @State private var photoAfter: Data?

    var reportText: String {
        var lines = [
            postProcessing ? "تقرير بعد المعالجة" : "تقرير حادث",
            "رقم اللوحة الإعلانية: \(plateNumber)",
            "نوع اللوحة: \(plateType)",
            "وقت الحادث: \(fmtDate(incidentTime))",
            "الحي: \(neighborhood)",
            "الشارع: \(street)"
        ]
        if postProcessing { lines.append("أعمال الصيانة: \(maintenance)") }
        else { lines.append("الأضرار: \(damages)") }
        lines.append("الفرقة: \(team)")
        lines.append("المشرف: \(supervisor)")
        return lines.joined(separator: "\n")
    }

    func autofill(from data: Data?) {
        guard let data else { return }
        let meta = photoMetadata(data)
        if let d = meta.date { incidentTime = d }
        if let lat = meta.latitude, let lon = meta.longitude {
            let hoodBinding = $neighborhood
            let streetBinding = $street
            reverseGeocode(lat: lat, lon: lon) { hood, st in
                DispatchQueue.main.async {
                    hoodBinding.wrappedValue = hood
                    streetBinding.wrappedValue = st
                }
            }
        }
    }

    var body: some View {
        Form {
            Section("بيانات اللوحة الإعلانية") {
                TextField("رقم اللوحة الإعلانية", text: $plateNumber)
                TextField("نوع اللوحة", text: $plateType)
            }
            Section("بيانات الحادث (تُعبأ تلقائياً من الصورة)") {
                DatePicker("وقت الحادث", selection: $incidentTime)
                TextField("الحي", text: $neighborhood)
                TextField("الشارع", text: $street)
            }
            Section("الصور") {
                PhotoField(title: postProcessing ? "صورة قبل المعالجة" : "صورة اللوحة قبل المعالجة",
                           data: $photoPlateBefore)
                if !postProcessing {
                    PhotoField(title: "صورة القاعدة قبل المعالجة", data: $photoBaseBefore)
                } else {
                    PhotoField(title: "صورة بعد المعالجة", data: $photoAfter)
                }
            }
            Section(postProcessing ? "أعمال الصيانة" : "الأضرار") {
                if postProcessing {
                    TextField("أعمال الصيانة", text: $maintenance, axis: .vertical)
                } else {
                    TextField("الأضرار", text: $damages, axis: .vertical)
                }
                Picker("الفرقة", selection: $team) {
                    ForEach(Options.teams, id: \.self) { Text($0).tag($0) }
                }
                TextField("المشرف", text: $supervisor)
            }
            Section {
                ShareLink(item: reportText) {
                    Label("إرسال التقرير", systemImage: "paperplane.fill")
                }
                Button {
                    printHTML(title: postProcessing ? "تقرير بعد المعالجة" : "تقرير حادث",
                              body: "<pre>\(reportText)</pre>")
                } label: { Label("طباعة", systemImage: "printer.fill") }
                ShareButtons(text: reportText)
            }
        }
        .onChange(of: photoPlateBefore) { _, newData in autofill(from: newData) }
        .navigationTitle(postProcessing ? "تقرير بعد المعالجة" : "تقرير حادث")
    }
}

struct ReportsView: View {
    var body: some View {
        List {
            NavigationLink { ReportForm(postProcessing: false) } label: {
                Label("تقرير حادث", systemImage: "exclamationmark.triangle.fill")
            }
            NavigationLink { ReportForm(postProcessing: true) } label: {
                Label("تقرير بعد المعالجة", systemImage: "checkmark.seal.fill")
            }
        }
        .navigationTitle("تقارير")
    }
}
