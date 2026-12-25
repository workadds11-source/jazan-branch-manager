import SwiftUI
import PhotosUI
import UIKit

struct PhotoField: View {
    let title: String
    @Binding var data: Data?
    @State private var item: PhotosPickerItem?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.bold())
            if let data, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFit()
                    .frame(maxHeight: 180).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            HStack {
                PhotosPicker(selection: $item, matching: .images) {
                    Label(data == nil ? "إضافة صورة" : "تغيير الصورة", systemImage: "photo.fill")
                }
                if data != nil {
                    Button(role: .destructive) { data = nil } label: { Text("حذف") }
                }
            }
        }
        .onChange(of: item) { _, newItem in
            Task {
                if let newItem, let d = try? await newItem.loadTransferable(type: Data.self) {
                    data = d
                }
            }
        }
    }
}

struct IncidentForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var incident: Incident
    let isNew: Bool

    var body: some View {
        Form {
            Section("بيانات اللوحة الإعلانية") {
                if !store.data.sites.isEmpty {
                    Menu {
                        ForEach(store.data.sites) { site in
                            Button("لوحة \(site.plateNumber) — شبكة \(site.network)") {
                                incident.plateNumber = site.plateNumber
                                incident.plateType = site.plateType
                                incident.network = site.network
                                if incident.location.isEmpty { incident.location = site.locationName }
                            }
                        }
                    } label: {
                        Label("اختيار لوحة إعلانية من المواقع", systemImage: "mappin.and.ellipse")
                    }
                }
                TextField("رقم اللوحة الإعلانية", text: $incident.plateNumber)
                TextField("نوع اللوحة", text: $incident.plateType)
                TextField("رقم الشبكة", text: $incident.network)
                TextField("الموقع", text: $incident.location)
                TextField("الوصف", text: $incident.descriptionText, axis: .vertical)
            }
            Section("الحالة") {
                Picker("الحالة", selection: $incident.status) {
                    ForEach(Options.incidentStatuses, id: \.self) { Text($0).tag($0) }
                }
                Picker("القاعدة", selection: $incident.baseStatus) {
                    ForEach(Options.baseStatuses, id: \.self) { Text($0).tag($0) }
                }
                Picker("حالة المعالجة", selection: $incident.processingStatus) {
                    ForEach(Options.processingStatuses, id: \.self) { Text($0).tag($0) }
                }
            }
            Section("الصور") {
                PhotoField(title: "صورة قبل المعالجة", data: $incident.photoBefore)
                PhotoField(title: "صورة بعد المعالجة", data: $incident.photoAfter)
            }
        }
        .navigationTitle(isNew ? "حادث جديد" : "تعديل حادث")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("حفظ") {
                    if isNew { store.data.incidents.append(incident) }
                    else if let i = store.data.incidents.firstIndex(where: { $0.id == incident.id }) {
                        store.data.incidents[i] = incident
                    }
                    store.syncSiteStatus(for: incident)
                    dismiss()
                }
            }
        }
    }
}

struct IncidentsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var filter = "الكل"
    @State private var adding = false

    var filtered: [Incident] {
        store.data.incidents.filter {
            (filter == "الكل" || $0.status == filter) &&
            (query.isEmpty || $0.plateNumber.contains(query) || $0.location.contains(query)
             || $0.plateType.contains(query))
        }
    }
    let headers = ["رقم اللوحة الإعلانية", "نوع اللوحة", "رقم الشبكة", "الوصف", "الموقع", "الحالة", "القاعدة", "حالة المعالجة"]
    var rows: [[String]] {
        filtered.map { [$0.plateNumber, $0.plateType, $0.network, $0.descriptionText, $0.location,
                        $0.status, $0.baseStatus, $0.processingStatus] }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("التصنيف", selection: $filter) {
                    Text("الكل").tag("الكل")
                    ForEach(Options.incidentStatuses, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                ForEach(filtered) { inc in
                    NavigationLink {
                        IncidentForm(incident: inc, isNew: false)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("لوحة إعلانية \(inc.plateNumber) — \(inc.plateType)").bold()
                            Text("شبكة \(inc.network) • \(inc.location) • \(inc.status) • القاعدة \(inc.baseStatus)")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(inc.processingStatus).font(.caption)
                                .foregroundStyle(inc.processingStatus == "تمت المعالجة" ? .green : .orange)
                        }
                    }
                }
                .onDelete { idx in
                    let ids = idx.map { filtered[$0].id }
                    store.data.incidents.removeAll { ids.contains($0.id) }
                }
            }
            .navigationTitle("الحوادث")
            .searchable(text: $query, prompt: "بحث برقم اللوحة الإعلانية أو الموقع")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    SectionToolbar(title: "الحوادث", headers: headers, rows: rows) { parsed in
                        for r in parsed.dropFirst() where r.count >= 8 {
                            store.data.incidents.append(Incident(
                                plateNumber: r[0], plateType: r[1], network: r[2],
                                descriptionText: r[3], location: r[4], status: r[5],
                                baseStatus: r[6], processingStatus: r[7]))
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $adding) {
                NavigationStack { IncidentForm(incident: Incident(), isNew: true) }
            }
        }
    }
}
