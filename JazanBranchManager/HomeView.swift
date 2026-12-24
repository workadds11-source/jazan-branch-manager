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
            out.append(("حادث — لوحة \(i.plateNumber)", i.status, 1, nil))
        }
        for s in store.data.sites where s.plateNumber.contains(query) {
            out.append(("موقع لوحة \(s.plateNumber)", s.plateType, 2, nil))
        }
        for w in store.data.workers where w.name.contains(query) {
            out.append(("عامل — \(w.name)", w.department, 4, "workers"))
        }
        for c in store.data.cars where c.employeeName.contains(query) {
            out.append(("سيارة — \(c.employeeName)", c.idNumber, 4, "cars"))
        }
        for c in store.data.campaigns where c.name.contains(query) || c.network.contains(query) {
            out.append(("حملة — \(c.name)", store.campaignStatus(c), 4, "campaigns"))
        }
        for t in store.data.tasks where t.plateNumber.contains(query) {
            out.append(("مهمة — لوحة \(t.plateNumber)", t.currentWork, 3, nil))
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

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        Button { store.go(toTab: 4, more: "campaigns") } label: {
                            StatCard(title: "الحملات النشطة", value: store.activeCampaignsCount,
                                     icon: "megaphone.fill", color: Theme.gold)
                        }
                        Button { store.go(toTab: 2) } label: {
                            StatCard(title: "المواقع الفعلية", value: store.data.sites.count,
                                     icon: "mappin.and.ellipse", color: Theme.navy)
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
            .navigationTitle("Jazan Branch Manager")
            .searchable(text: $query, prompt: "بحث في كل الأقسام")
        }
    }
}
