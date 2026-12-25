import SwiftUI

struct StatCard: View {
    let title: String; let value: Int; let icon: String; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.title2).foregroundStyle(color)
            Text("\(value)").font(.largeTitle.bold())
            Text(title).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""

    var searchResults: [(String, String, Int, String?)] {
        guard !query.isEmpty else { return [] }
        var out: [(String, String, Int, String?)] = []
        for i in store.data.incidents where i.plateNumber.contains(query) || i.location.contains(query) {
            out.append(("حادث — لوحة إعلانية \(i.plateNumber)", i.status, 1, nil))
        }
        for s in store.data.sites where s.plateNumber.contains(query) || s.network.contains(query) {
            out.append(("موقع لوحة إعلانية \(s.plateNumber)", "شبكة \(s.network) • \(s.plateType)", 2, nil))
        }
        for w in store.data.workers where w.name.contains(query) {
            out.append(("عامل — \(w.name)", w.department, 4, "workers"))
        }
        for c in store.data.cars where c.employeeName.contains(query) {
            out.append(("سيارة — \(c.employeeName)", c.idNumber, 4, "cars"))
        }
        for c in store.data.campaigns where c.name.contains(query) || c.network.contains(query) || c.posterNumber.contains(query) {
            out.append(("حملة — \(c.name)", store.campaignStatus(c), 4, "campaigns"))
        }
        for t in store.data.tasks where t.plateNumber.contains(query) {
            out.append(("مهمة — لوحة إعلانية \(t.plateNumber)", t.currentWork, 3, nil))
        }
        return out
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !query.isEmpty {
                        ForEach(Array(searchResults.enumerated()), id: \.offset) { _, r in
                            Button { store.go(toTab: r.2, more: r.3) } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(r.0).foregroundStyle(.primary)
                                        Text(r.1).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.left").foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        if searchResults.isEmpty {
                            Text("لا نتائج").foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("العربية").font(.largeTitle.bold()).foregroundStyle(.white)
                        Text("al arabia • مدير فرع جازان").foregroundStyle(.white.opacity(0.85))
                        Text("مرحباً مصعب محمد عثمان — فرع جيزان").font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Theme.purple, in: RoundedRectangle(cornerRadius: 20))

                    Text("إجراءات سريعة").font(.title3.bold())
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                        GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        QuickAction(title: "حملة جديدة", icon: "megaphone.fill") {
                            store.go(toTab: 4, more: "campaigns")
                        }
                        QuickAction(title: "الحوادث", icon: "exclamationmark.triangle.fill") {
                            store.go(toTab: 1)
                        }
                        QuickAction(title: "اللوحات", icon: "mappin.and.ellipse") {
                            store.go(toTab: 2)
                        }
                        QuickAction(title: "الصيانة", icon: "calendar") {
                            store.go(toTab: 3)
                        }
                        QuickAction(title: "العهد", icon: "banknote.fill") {
                            store.go(toTab: 4, more: "custodies")
                        }
                        QuickAction(title: "السيارات", icon: "car.fill") {
                            store.go(toTab: 4, more: "cars")
                        }
                        QuickAction(title: "العمال", icon: "person.2.fill") {
                            store.go(toTab: 4, more: "workers")
                        }
                        QuickAction(title: "تقارير", icon: "doc.text.fill") {
                            store.go(toTab: 4, more: "reports")
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        Button { store.go(toTab: 4, more: "campaigns") } label: {
                            StatCard(title: "الحملات النشطة", value: store.activeCampaignsCount,
                                     icon: "megaphone.fill", color: Theme.purpleLight)
                        }
                        Button { store.go(toTab: 2) } label: {
                            StatCard(title: "المواقع الفعلية", value: store.data.sites.count,
                                     icon: "mappin.and.ellipse", color: Theme.purple)
                        }
                        Button { store.go(toTab: 4, more: "custodies") } label: {
                            StatCard(title: "العهد النشطة",
                                     value: store.data.custodies.filter { $0.status != "تم التسوية" }.count,
                                     icon: "banknote.fill", color: .green)
                        }
                        Button { store.go(toTab: 2) } label: {
                            StatCard(title: "لوحات بدون ملاحظة",
                                     value: store.data.sites.filter { $0.notes.isEmpty }.count,
                                     icon: "checkmark.seal.fill", color: .teal)
                        }
                        Button { store.go(toTab: 1) } label: {
                            StatCard(title: "حوادث قيد المعالجة",
                                     value: store.data.incidents.filter { $0.processingStatus != "تمت المعالجة" }.count,
                                     icon: "exclamationmark.triangle.fill", color: .red)
                        }
                        Button { store.go(toTab: 4, more: "workers") } label: {
                            StatCard(title: "العمال", value: store.data.workers.count,
                                     icon: "person.2.fill", color: .indigo)
                        }
                    }
                    .buttonStyle(.plain)

                    Text("إشعارات مهمة").font(.title3.bold())
                    if store.alerts.isEmpty {
                        Text("لا إشعارات مهمة حالياً").foregroundStyle(.secondary)
                    }
                    ForEach(store.alerts) { a in
                        Button { store.go(toTab: a.tab, more: a.more) } label: {
                            HStack(spacing: 12) {
                                Image(systemName: a.icon).foregroundStyle(.orange)
                                VStack(alignment: .leading) {
                                    Text(a.title).foregroundStyle(.primary)
                                    Text(a.detail).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.left").foregroundStyle(.secondary)
                            }
                            .padding()
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("مدير فرع جازان")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { AlertsView() } label: {
                        Image(systemName: store.alerts.isEmpty ? "bell" : "bell.badge.fill")
                            .foregroundStyle(Theme.purple)
                    }
                }
            }
            .searchable(text: $query, prompt: "بحث في كل الأقسام")
        }
    }
}


struct QuickAction: View {
    let title: String
    let icon: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon).font(.title3).foregroundStyle(Theme.purple)
                Text(title).font(.caption).foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(Theme.lavender, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

struct AlertsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            if store.alerts.isEmpty {
                Text("لا إشعارات مهمة حالياً").foregroundStyle(.secondary)
            }
            ForEach(store.alerts) { a in
                Button { store.go(toTab: a.tab, more: a.more) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: a.icon).foregroundStyle(.orange)
                        VStack(alignment: .leading) {
                            Text(a.title).foregroundStyle(.primary)
                            Text(a.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("الإشعارات")
    }
}
