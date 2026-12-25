import SwiftUI
import MapKit
import CoreLocation
import UniformTypeIdentifiers

struct SiteForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var site: PlateSite
    let isNew: Bool
    @State private var latText = ""
    @State private var lonText = ""

    var body: some View {
        Form {
            Section("بيانات اللوحة الإعلانية") {
                TextField("رقم اللوحة الإعلانية", text: $site.plateNumber)
                TextField("نوع اللوحة", text: $site.plateType)
                TextField("رقم الشبكة", text: $site.network)
                TextField("اسم الموقع / الشارع", text: $site.locationName)
                TextField("خط العرض", text: $latText).keyboardType(.decimalPad)
                TextField("خط الطول", text: $lonText).keyboardType(.decimalPad)
                TextField("ملاحظات", text: $site.notes, axis: .vertical)
                LabeledContent("الحالة", value: site.status)
            }
            if let c = store.currentCampaign(for: site) {
                Section("الحملة الحالية على هذه الشبكة") {
                    LabeledContent("العميل", value: c.name)
                    LabeledContent("رقم البوستر", value: c.posterNumber)
                    LabeledContent("حالة الحملة", value: store.campaignStatus(c))
                }
            }
            Section {
                Button {
                    openGoogleMaps(lat: Double(latText) ?? site.latitude,
                                   lon: Double(lonText) ?? site.longitude)
                } label: { Label("فتح في Google Maps", systemImage: "map.fill") }
            }
        }
        .onAppear {
            latText = String(site.latitude); lonText = String(site.longitude)
        }
        .navigationTitle(isNew ? "موقع لوحة جديد" : "تعديل موقع لوحة")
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
    @State private var networkFilter = "الكل"
    @State private var mapMode = false
    @State private var adding = false
    @State private var importingKML = false

    var filtered: [PlateSite] {
        store.data.sites.filter { site in
            let campaign = store.currentCampaign(for: site)
            return (filter == "الكل" || site.status == filter) &&
            (networkFilter == "الكل" || site.network == networkFilter) &&
            (query.isEmpty || site.plateNumber.contains(query) || site.plateType.contains(query)
             || site.network.contains(query) || site.locationName.contains(query)
             || (campaign?.name.contains(query) ?? false))
        }
    }
    let headers = ["رقم اللوحة الإعلانية", "نوع اللوحة", "رقم الشبكة", "الموقع",
                   "خط العرض", "خط الطول", "الحالة", "العميل الحالي", "حالة الحملة", "ملاحظات"]
    var rows: [[String]] {
        filtered.map { site in
            let c = store.currentCampaign(for: site)
            return [site.plateNumber, site.plateType, site.network, site.locationName,
                    "\(site.latitude)", "\(site.longitude)", site.status,
                    c?.name ?? "", c.map { store.campaignStatus($0) } ?? "", site.notes]
        }
    }
    var kml: Data {
        var s = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><kml xmlns=\"http://www.opengis.net/kml/2.2\"><Document>"
        for site in filtered {
            let c = store.currentCampaign(for: site)
            s += "<Placemark><name>\(site.plateNumber)</name>"
            s += "<description>شبكة \(site.network) - \(site.plateType) - \(site.status) - \(c?.name ?? "")</description>"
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
                HStack {
                    Menu {
                        Button("كل الشبكات") { networkFilter = "الكل" }
                        ForEach(store.networks, id: \.self) { n in
                            Button("شبكة \(n)") { networkFilter = n }
                        }
                    } label: {
                        Label(networkFilter == "الكل" ? "رقم الشبكة: الكل" : "شبكة \(networkFilter)",
                              systemImage: "network")
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Theme.lavender, in: Capsule())
                    }
                    Spacer()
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
                                        .font(.title).foregroundStyle(Theme.purple)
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
                                        Text("لوحة إعلانية \(site.plateNumber) — \(site.plateType)").bold()
                                        Text("شبكة \(site.network) • \(site.locationName) • \(site.status)")
                                            .font(.caption).foregroundStyle(.secondary)
                                        if let c = store.currentCampaign(for: site) {
                                            Text("الحملة: \(c.name) • \(store.campaignStatus(c))")
                                                .font(.caption).foregroundStyle(Theme.purple)
                                        }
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
            .navigationTitle("مواقع اللوحات الإعلانية")
            .searchable(text: $query, prompt: "بحث برقم اللوحة الإعلانية أو الشبكة أو العميل")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 14) {
                        SectionToolbar(title: "مواقع اللوحات الإعلانية", headers: headers, rows: rows) { parsed in
                            for r in parsed.dropFirst() where r.count >= 6 {
                                store.data.sites.append(PlateSite(
                                    plateNumber: r[0], plateType: r[1], network: r[2],
                                    locationName: r[3],
                                    latitude: Double(r[4]) ?? 0, longitude: Double(r[5]) ?? 0,
                                    notes: r.count > 9 ? r[9] : "",
                                    status: r.count > 6 ? r[6] : "سليمة"))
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
