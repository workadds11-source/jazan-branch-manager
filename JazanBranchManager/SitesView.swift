import SwiftUI
import MapKit

struct SiteForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var site: PlateSite
    let isNew: Bool
    @State private var latText = ""
    @State private var lonText = ""

    var body: some View {
        Form {
            TextField("رقم اللوحة", text: $site.plateNumber)
            TextField("نوع اللوحة", text: $site.plateType)
            TextField("خط العرض", text: $latText).keyboardType(.decimalPad)
            TextField("خط الطول", text: $lonText).keyboardType(.decimalPad)
            TextField("ملاحظات", text: $site.notes, axis: .vertical)
            LabeledContent("الحالة", value: site.status)
        }
        .onAppear {
            latText = String(site.latitude); lonText = String(site.longitude)
        }
        .navigationTitle(isNew ? "موقع جديد" : "تعديل موقع")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("حفظ") {
                    site.latitude = Double(latText) ?? site.latitude
                    site.longitude = Double(lonText) ?? site.longitude
                    if let inc = store.data.incidents.first(where: { $0.plateNumber == site.plateNumber }) {
                        site.status = inc.status
                    }
                    if isNew { store.data.sites.append(site) }
                    else if let i = store.data.sites.firstIndex(where: { $0.id == site.id }) {
                        store.data.sites[i] = site
                    }
                    dismiss()
                }
            }
        }
    }
}

struct SitesView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var filter = "الكل"
    @State private var mapMode = false
    @State private var adding = false
    @State private var importingKML = false

    var filtered: [PlateSite] {
        store.data.sites.filter {
            (filter == "الكل" || $0.status == filter) &&
            (query.isEmpty || $0.plateNumber.contains(query) || $0.plateType.contains(query))
        }
    }
    let headers = ["رقم اللوحة", "نوع اللوحة", "خط العرض", "خط الطول", "الحالة", "ملاحظات"]
    var rows: [[String]] {
        filtered.map { [$0.plateNumber, $0.plateType, "\($0.latitude)", "\($0.longitude)", $0.status, $0.notes] }
    }
    var kml: Data {
        var s = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><kml xmlns=\"http://www.opengis.net/kml/2.2\"><Document>"
        for site in filtered {
            s += "<Placemark><name>\(site.plateNumber)</name><description>\(site.plateType) - \(site.status)</description>"
            s += "<Point><coordinates>\(site.longitude),\(site.latitude),0</coordinates></Point></Placemark>"
        }
        return Data((s + "</Document></kml>").utf8)
    }

    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    Text("إجمالي المواقع: \(filtered.count)").bold()
                    Spacer()
                    Picker("العرض", selection: $mapMode) {
                        Text("قائمة").tag(false)
                        Text("خريطة").tag(true)
                    }
                    .pickerStyle(.segmented).frame(width: 160)
                }
                .padding(.horizontal)
                Picker("الحالة", selection: $filter) {
                    Text("الكل").tag("الكل")
                    Text("سليمة").tag("سليمة")
                    ForEach(Options.incidentStatuses, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented).padding(.horizontal)

                if mapMode {
                    Map(initialPosition: .region(MKCoordinateRegion(
                        center: CLLocationCoordinate2D(latitude: 16.8892, longitude: 42.5511),
                        span: MKCoordinateSpan(latitudeDelta: 0.3, longitudeDelta: 0.3)))) {
                        ForEach(filtered) { site in
                            Annotation(site.plateNumber,
                                       coordinate: CLLocationCoordinate2D(latitude: site.latitude,
                                                                          longitude: site.longitude)) {
                                Button { openGoogleMaps(lat: site.latitude, lon: site.longitude) } label: {
                                    Image(systemName: "mappin.circle.fill")
                                        .font(.title).foregroundStyle(.red)
                                }
                            }
                        }
                    }
                } else {
                    List {
                        ForEach(filtered) { site in
                            HStack {
                                NavigationLink {
                                    SiteForm(site: site, isNew: false)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("لوحة \(site.plateNumber) — \(site.plateType)").bold()
                                        Text("\(site.latitude), \(site.longitude) • \(site.status)")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Button {
                                    openGoogleMaps(lat: site.latitude, lon: site.longitude)
                                } label: { Image(systemName: "map.fill") }
                                .buttonStyle(.borderless)
                            }
                        }
                        .onDelete { idx in
                            let ids = idx.map { filtered[$0].id }
                            store.data.sites.removeAll { ids.contains($0.id) }
                        }
                    }
                }
            }
            .navigationTitle("مواقع اللوحات")
            .searchable(text: $query, prompt: "بحث برقم اللوحة")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 14) {
                        SectionToolbar(title: "مواقع اللوحات", headers: headers, rows: rows) { parsed in
                            for r in parsed.dropFirst() where r.count >= 4 {
                                store.data.sites.append(PlateSite(
                                    plateNumber: r[0], plateType: r[1],
                                    latitude: Double(r[2]) ?? 0, longitude: Double(r[3]) ?? 0,
                                    notes: r.count > 5 ? r[5] : "",
                                    status: r.count > 4 ? r[4] : "سليمة"))
                            }
                        }
                        ShareLink(item: KMLFile(data: kml, filename: "sites.kml"),
                                  preview: SharePreview("KML")) {
                            Image(systemName: "globe")
                        }
                        Button { importingKML = true } label: { Image(systemName: "globe.badge.chevron.backward") }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { adding = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $adding) {
                NavigationStack { SiteForm(site: PlateSite(), isNew: true) }
            }
            .fileImporter(isPresented: $importingKML,
                          allowedContentTypes: [.xml, .plainText]) { result in
                guard let url = try? result.get(),
                      url.startAccessingSecurityScopedResource() else { return }
                defer { url.stopAccessingSecurityScopedResource() }
                guard let text = try? String(contentsOf: url, encoding: .utf8) else { return }
                for chunk in text.components(separatedBy: "<Placemark>").dropFirst() {
                    let name = chunk.components(separatedBy: "<name>").dropFirst().first?
                        .components(separatedBy: "</name>").first ?? ""
                    let coords = chunk.components(separatedBy: "<coordinates>").dropFirst().first?
                        .components(separatedBy: "</coordinates>").first ?? ""
                    let parts = coords.split(separator: ",")
                    if parts.count >= 2, let lon = Double(parts[0]), let lat = Double(parts[1]) {
                        store.data.sites.append(PlateSite(plateNumber: name, plateType: "",
                                                          latitude: lat, longitude: lon))
                    }
                }
            }
        }
    }
}
