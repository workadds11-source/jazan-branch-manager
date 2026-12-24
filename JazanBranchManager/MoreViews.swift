import SwiftUI

// Generic list shell
struct SectionList<Content: View>: View {
    let title: String
    @Binding var query: String
    let headers: [String]
    let rows: [[String]]
    var onImport: (([[String]]) -> Void)? = nil
    @ViewBuilder var content: Content
    @State private var adding = false
    var addForm: (() -> AnyView)? = nil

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
                ForEach(Options.custodyStatuses, id: \.self) { Text($0) }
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
                ForEach(Options.departments, id: \.self) { Text($0) }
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

// MARK: Campaigns
struct CampaignForm: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var campaign: Campaign
    let isNew: Bool
    var body: some View {
        Form {
            TextField("اسم الحملة", text: $campaign.name)
            TextField("الشبكة", text: $campaign.network)
            DatePicker("تاريخ البداية", selection: $campaign.startDate, displayedComponents: .date)
            DatePicker("تاريخ النهاية", selection: $campaign.endDate, displayedComponents: .date)
            LabeledContent("المدة", value: "\(campaign.weeks) أسبوع")
            Picker("الحالة", selection: $campaign.manualStatus) {
                Text("تلقائي").tag("")
                ForEach(Options.campaignStatuses, id: \.self) { Text($0).tag($0) }
            }
            Text("عند إضافة حملة أحدث في نفس الشبكة تُصنّف القديمة تلقائياً منتهية / قديمة.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .navigationTitle(isNew ? "حملة جديدة" : "تعديل حملة")
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("حفظ") {
                if isNew { store.data.campaigns.append(campaign) }
                else if let i = store.data.campaigns.firstIndex(where: { $0.id == campaign.id }) {
                    store.data.campaigns[i] = campaign
                }
                dismiss()
            }
        } }
    }
}

struct CampaignsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var filter = "الكل"
    var filtered: [Campaign] {
        store.data.campaigns.filter {
            (filter == "الكل" || store.campaignStatus($0) == filter) &&
            (query.isEmpty || $0.name.contains(query) || $0.network.contains(query))
        }
    }
    var body: some View {
        SectionList(title: "الحملات الإعلانية", query: $query,
                    headers: ["الحملة", "الشبكة", "البداية", "النهاية", "الأسابيع", "الحالة"],
                    rows: filtered.map { [$0.name, $0.network, fmtDate($0.startDate), fmtDate($0.endDate),
                                          "\($0.weeks)", store.campaignStatus($0)] },
                    addForm: { AnyView(CampaignForm(campaign: Campaign(), isNew: true)) }) {
            Picker("الحالة", selection: $filter) {
                Text("الكل").tag("الكل")
                ForEach(Options.campaignStatuses, id: \.self) { Text($0).tag($0) }
            }.pickerStyle(.segmented)
            ForEach(filtered) { c in
                NavigationLink { CampaignForm(campaign: c, isNew: false) } label: {
                    VStack(alignment: .leading) {
                        Text(c.name).bold()
                        Text("شبكة \(c.network) • \(c.weeks) أسبوع • \(store.campaignStatus(c))")
                            .font(.caption).foregroundStyle(.secondary)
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
