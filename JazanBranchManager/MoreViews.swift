import SwiftUI
import Vision
import UIKit

// Generic list shell
struct SectionList<Content: View>: View {
    let title: String
    @Binding var query: String
    let headers: [String]
    let rows: [[String]]
    var onImport: (([[String]]) -> Void)? = nil
    var addForm: (() -> AnyView)? = nil
    @ViewBuilder var content: Content
    @State private var adding = false

    var body: some View {
        List { content }
            .navigationTitle(title)
            .searchable(text: $query, prompt: "بحث")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    SectionToolbar(title: title, headers: headers, rows: rows, onImport: onImport)
                }
                if addForm != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { adding = true } label: { Image(systemName: "plus") }
                    }
                }
            }
            .sheet(isPresented: $adding) {
                if let addForm { NavigationStack { addForm() } }
            }
    }
}

// MARK: Custodies
struct CustodyForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var custody: Custody
    let isNew: Bool
    @State private var amountText = ""
    @State private var hasSettlement = false
    var body: some View {
        Form {
            DatePicker("تاريخ الطلب", selection: $custody.requestDate, displayedComponents: .date)
            TextField("الغرض من العهدة", text: $custody.purpose)
            TextField("المبلغ", text: $amountText).keyboardType(.decimalPad)
            Picker("الحالة", selection: $custody.status) {
                ForEach(Options.custodyStatuses, id: \.self) { Text($0).tag($0) }
            }
            Toggle("يوجد تاريخ تسوية", isOn: $hasSettlement)
            if hasSettlement {
                DatePicker("تاريخ التسوية",
                           selection: Binding(get: { custody.settlementDate ?? Date() },
                                              set: { custody.settlementDate = $0 }),
                           displayedComponents: .date)
            }
        }
        .onAppear { amountText = String(custody.amount); hasSettlement = custody.settlementDate != nil }
        .navigationTitle(isNew ? "عهدة جديدة" : "تعديل عهدة")
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("حفظ") {
                custody.amount = Double(amountText) ?? 0
                if !hasSettlement { custody.settlementDate = nil }
                if isNew { store.data.custodies.append(custody) }
                else if let i = store.data.custodies.firstIndex(where: { $0.id == custody.id }) {
                    store.data.custodies[i] = custody
                }
                dismiss()
            }
        } }
    }
}

struct CustodiesView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var filter = "الكل"
    var filtered: [Custody] {
        store.data.custodies.filter {
            (filter == "الكل" || $0.status == filter) &&
            (query.isEmpty || $0.purpose.contains(query))
        }
    }
    var body: some View {
        SectionList(title: "العهد المالية", query: $query,
                    headers: ["تاريخ الطلب", "الغرض", "المبلغ", "الحالة", "تاريخ التسوية"],
                    rows: filtered.map { [fmtDate($0.requestDate), $0.purpose, "\($0.amount)",
                                          $0.status, $0.settlementDate.map(fmtDate) ?? ""] },
                    addForm: { AnyView(CustodyForm(custody: Custody(), isNew: true)) }) {
            Picker("الحالة", selection: $filter) {
                Text("الكل").tag("الكل")
                ForEach(Options.custodyStatuses, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.segmented)
            ForEach(filtered) { c in
                NavigationLink { CustodyForm(custody: c, isNew: false) } label: {
                    VStack(alignment: .leading) {
                        Text(c.purpose).bold()
                        Text("\(c.amount) ر.س • \(c.status) • \(fmtDate(c.requestDate))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { idx in
                let ids = idx.map { filtered[$0].id }
                store.data.custodies.removeAll { ids.contains($0.id) }
            }
        }
    }
}

// MARK: Cars
struct CarForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var car: Car
    let isNew: Bool
    var body: some View {
        Form {
            TextField("اسم الموظف", text: $car.employeeName)
            TextField("رقم الهوية", text: $car.idNumber).keyboardType(.numberPad)
            DatePicker("انتهاء الرخصة", selection: $car.licenseExpiry, displayedComponents: .date)
            DatePicker("انتهاء التفويض", selection: $car.authorizationExpiry, displayedComponents: .date)
            DatePicker("انتهاء الفحص الدوري", selection: $car.inspectionExpiry, displayedComponents: .date)
        }
        .navigationTitle(isNew ? "سيارة جديدة" : "تعديل سيارة")
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("حفظ") {
                if isNew { store.data.cars.append(car) }
                else if let i = store.data.cars.firstIndex(where: { $0.id == car.id }) {
                    store.data.cars[i] = car
                }
                dismiss()
            }
        } }
    }
}

struct CarsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    var filtered: [Car] {
        store.data.cars.filter { query.isEmpty || $0.employeeName.contains(query) || $0.idNumber.contains(query) }
    }
    var body: some View {
        SectionList(title: "السيارات", query: $query,
                    headers: ["اسم الموظف", "رقم الهوية", "انتهاء الرخصة", "انتهاء التفويض", "انتهاء الفحص الدوري"],
                    rows: filtered.map { [$0.employeeName, $0.idNumber, fmtDate($0.licenseExpiry),
                                          fmtDate($0.authorizationExpiry), fmtDate($0.inspectionExpiry)] },
                    addForm: { AnyView(CarForm(car: Car(), isNew: true)) }) {
            ForEach(filtered) { c in
                NavigationLink { CarForm(car: c, isNew: false) } label: {
                    VStack(alignment: .leading) {
                        Text(c.employeeName).bold()
                        Text("هوية \(c.idNumber) • فحص \(fmtDate(c.inspectionExpiry))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { idx in
                let ids = idx.map { filtered[$0].id }
                store.data.cars.removeAll { ids.contains($0.id) }
            }
        }
    }
}

// MARK: Workers
struct WorkerForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var worker: Worker
    let isNew: Bool
    var body: some View {
        Form {
            TextField("اسم الموظف", text: $worker.name)
            TextField("الرقم الوظيفي", text: $worker.employeeNumber)
            TextField("رقم الهوية", text: $worker.idNumber).keyboardType(.numberPad)
            DatePicker("انتهاء الهوية", selection: $worker.idExpiry, displayedComponents: .date)
            DatePicker("انتهاء العقد", selection: $worker.contractExpiry, displayedComponents: .date)
            Picker("الإدارة", selection: $worker.department) {
                ForEach(Options.departments, id: \.self) { Text($0).tag($0) }
            }
        }
        .navigationTitle(isNew ? "عامل جديد" : "تعديل عامل")
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("حفظ") {
                if isNew { store.data.workers.append(worker) }
                else if let i = store.data.workers.firstIndex(where: { $0.id == worker.id }) {
                    store.data.workers[i] = worker
                }
                dismiss()
            }
        } }
    }
}

struct WorkersView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    var filtered: [Worker] {
        store.data.workers.filter { query.isEmpty || $0.name.contains(query)
            || $0.employeeNumber.contains(query) || $0.idNumber.contains(query) }
    }
    var body: some View {
        SectionList(title: "العمال", query: $query,
                    headers: ["اسم الموظف", "الرقم الوظيفي", "رقم الهوية", "انتهاء الهوية", "انتهاء العقد", "الإدارة"],
                    rows: filtered.map { [$0.name, $0.employeeNumber, $0.idNumber,
                                          fmtDate($0.idExpiry), fmtDate($0.contractExpiry), $0.department] },
                    addForm: { AnyView(WorkerForm(worker: Worker(), isNew: true)) }) {
            ForEach(filtered) { w in
                NavigationLink { WorkerForm(worker: w, isNew: false) } label: {
                    VStack(alignment: .leading) {
                        Text(w.name).bold()
                        Text("\(w.department) • عقد حتى \(fmtDate(w.contractExpiry))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { idx in
                let ids = idx.map { filtered[$0].id }
                store.data.workers.removeAll { ids.contains($0.id) }
            }
        }
    }
}

// MARK: Campaigns — بوسترات إعلانية من الإدارة تُركّب على لوحات الشبكة
struct CampaignForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var campaign: Campaign
    let isNew: Bool
    @State private var posterCountText = ""
    @State private var designCountText = ""
    @State private var ocrMessage = ""

    var matchingSites: [PlateSite] { store.sites(inNetwork: campaign.network) }

    func runOCR() {
        guard let data = campaign.photoData, let image = UIImage(data: data),
              let cg = image.cgImage else { return }
        let notesBinding = $campaign.notes
        let messageBinding = $ocrMessage
        let request = VNRecognizeTextRequest { req, _ in
            let texts = (req.results as? [VNRecognizedTextObservation] ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
            DispatchQueue.main.async {
                if texts.isEmpty {
                    messageBinding.wrappedValue = "لم يُقرأ نص واضح من الصورة"
                } else {
                    let joined = texts.joined(separator: " — ")
                    notesBinding.wrappedValue = notesBinding.wrappedValue.isEmpty
                        ? joined : notesBinding.wrappedValue + "\n" + joined
                    messageBinding.wrappedValue = "تمت قراءة النص وإضافته للملاحظات، راجعه وعدّل الحقول"
                }
            }
        }
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["ar-SA", "en-US"]
        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([request])
        }
    }

    var body: some View {
        Form {
            Section("بيانات الحملة (من الإدارة)") {
                TextField("اسم العميل", text: $campaign.name)
                TextField("رقم الشبكة", text: $campaign.network)
                TextField("رقم البوستر", text: $campaign.posterNumber)
                TextField("عدد البوستر", text: $posterCountText).keyboardType(.numberPad)
                TextField("عدد التصاميم", text: $designCountText).keyboardType(.numberPad)
                Picker("الحالة", selection: $campaign.manualStatus) {
                    ForEach(Options.campaignStatuses, id: \.self) { Text($0).tag($0) }
                }
                TextField("ملاحظات", text: $campaign.notes, axis: .vertical)
            }
            Section("التركيب") {
                DatePicker("تاريخ التركيب", selection: $campaign.installDate, displayedComponents: .date)
                DatePicker("تاريخ البداية", selection: $campaign.startDate, displayedComponents: .date)
                DatePicker("تاريخ النهاية", selection: $campaign.endDate, displayedComponents: .date)
                LabeledContent("المدة", value: "\(campaign.weeks) أسبوع")
                Picker("الفريق", selection: $campaign.team) {
                    ForEach(Options.teams, id: \.self) { Text($0).tag($0) }
                }
            }
            Section("العمال المسؤولون عن التركيب") {
                if store.data.workers.isEmpty {
                    Text("أضف عمالاً أولاً من خانة العمال").foregroundStyle(.secondary)
                }
                ForEach(store.data.workers) { w in
                    Button {
                        if campaign.workerNames.contains(w.name) {
                            campaign.workerNames.removeAll { $0 == w.name }
                        } else { campaign.workerNames.append(w.name) }
                    } label: {
                        HStack {
                            Text(w.name).foregroundStyle(.primary)
                            Spacer()
                            if campaign.workerNames.contains(w.name) {
                                Image(systemName: "checkmark").foregroundStyle(Theme.purple)
                            }
                        }
                    }
                }
            }
            Section("لوحات الشبكة المرتبطة") {
                if campaign.network.isEmpty {
                    Text("اكتب رقم الشبكة لتظهر اللوحات المرتبطة").foregroundStyle(.secondary)
                } else if matchingSites.isEmpty {
                    Text("لا لوحات مسجلة في شبكة \(campaign.network) بعد").foregroundStyle(.secondary)
                } else {
                    Text("\(matchingSites.count) لوحة إعلانية في شبكة \(campaign.network)")
                        .foregroundStyle(Theme.purple)
                    ForEach(matchingSites) { site in
                        Text("لوحة \(site.plateNumber) — \(site.locationName)")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("استيراد من صورة") {
                PhotoField(title: "صورة الحملة / البوستر", data: $campaign.photoData)
                if campaign.photoData != nil {
                    Button { runOCR() } label: {
                        Label("قراءة النص من الصورة (OCR)", systemImage: "text.viewfinder")
                    }
                }
                if !ocrMessage.isEmpty {
                    Text(ocrMessage).font(.caption).foregroundStyle(.secondary)
                }
            }
            Text("عند نزول حملة أحدث في نفس الشبكة تُصنّف القديمة تلقائياً منتهية، وتظهر الحملة الحالية على لوحات الشبكة في قائمة المواقع.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .onAppear {
            posterCountText = campaign.posterCount == 0 ? "" : String(campaign.posterCount)
            designCountText = campaign.designCount == 0 ? "" : String(campaign.designCount)
        }
        .navigationTitle(isNew ? "حملة جديدة" : "تعديل حملة")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("حفظ") {
                    campaign.posterCount = Int(posterCountText) ?? 0
                    campaign.designCount = Int(designCountText) ?? 0
                    if isNew { store.data.campaigns.append(campaign) }
                    else if let i = store.data.campaigns.firstIndex(where: { $0.id == campaign.id }) {
                        store.data.campaigns[i] = campaign
                    }
                    dismiss()
                }
            }
        }
    }
}

struct CampaignsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var filter = "الكل"
    var filtered: [Campaign] {
        store.data.campaigns.filter {
            (filter == "الكل" || store.campaignStatus($0) == filter) &&
            (query.isEmpty || $0.name.contains(query) || $0.network.contains(query)
             || $0.posterNumber.contains(query) || $0.notes.contains(query))
        }
    }
    let headers = ["اسم العميل", "رقم الشبكة", "رقم البوستر", "عدد البوستر", "عدد التصاميم",
                   "الحالة", "الفريق", "العمال", "تاريخ التركيب", "البداية", "النهاية", "ملاحظات"]
    var rows: [[String]] {
        filtered.map { c in
            [c.name, c.network, c.posterNumber, "\(c.posterCount)", "\(c.designCount)",
             store.campaignStatus(c), c.team, c.workerNames.joined(separator: "، "),
             fmtDate(c.installDate), fmtDate(c.startDate), fmtDate(c.endDate), c.notes]
        }
    }
    var body: some View {
        SectionList(title: "الحملات الإعلانية", query: $query,
                    headers: headers, rows: rows,
                    onImport: { parsed in
                        for r in parsed.dropFirst() where r.count >= 6 {
                            var c = Campaign()
                            c.name = r[0]; c.network = r[1]; c.posterNumber = r[2]
                            c.posterCount = Int(r[3]) ?? 0; c.designCount = Int(r[4]) ?? 0
                            c.manualStatus = Options.campaignStatuses.contains(r[5]) ? r[5] : "جاري التركيب"
                            if r.count > 6 { c.team = r[6] }
                            if r.count > 11 { c.notes = r[11] }
                            store.data.campaigns.append(c)
                        }
                    },
                    addForm: { AnyView(CampaignForm(campaign: Campaign(), isNew: true)) }) {
            Picker("الحالة", selection: $filter) {
                Text("الكل").tag("الكل")
                ForEach(Options.campaignStatuses, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.segmented)
            ForEach(filtered) { c in
                NavigationLink { CampaignForm(campaign: c, isNew: false) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(c.name).bold()
                        Text("شبكة \(c.network) • بوستر \(c.posterNumber) • \(c.posterCount) بوستر • \(c.designCount) تصميم")
                            .font(.caption).foregroundStyle(.secondary)
                        Text("\(store.campaignStatus(c)) • \(store.sites(inNetwork: c.network).count) لوحة مرتبطة • \(c.team)")
                            .font(.caption).foregroundStyle(Theme.purple)
                        if !c.workerNames.isEmpty {
                            Text(c.workerNames.joined(separator: "، "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .onDelete { idx in
                let ids = idx.map { filtered[$0].id }
                store.data.campaigns.removeAll { ids.contains($0.id) }
            }
        }
    }
}
