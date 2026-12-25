import Foundation
import SwiftUI

final class Store: ObservableObject {
    @Published var data = AppData() { didSet { save() } }
    @Published var selectedTab: Int = 0
    @Published var moreSection: String? = nil

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("jazan-data.json")
    }

    init() { load() }

    func load() {
        guard let raw = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(AppData.self, from: raw) else { return }
        data = decoded
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) {
            try? raw.write(to: fileURL, options: .atomic)
        }
    }

    // Campaign effective status: manual override wins; otherwise a newer
    // campaign on the same network (or past end date) marks it old.
    func campaignStatus(_ c: Campaign) -> String {
        if c.manualStatus == "تمت الإزالة" || c.manualStatus == "منتهية" { return c.manualStatus }
        let newerExists = data.campaigns.contains {
            $0.id != c.id && !$0.network.isEmpty && $0.network == c.network && $0.startDate > c.startDate
        }
        if newerExists || c.endDate < Date() { return "منتهية" }
        return c.manualStatus.isEmpty ? "جاري التركيب" : c.manualStatus
    }

    // الحملة الحالية المرتبطة بلوحة إعلانية عبر رقم الشبكة
    func currentCampaign(for site: PlateSite) -> Campaign? {
        guard !site.network.isEmpty else { return nil }
        return data.campaigns
            .filter { $0.network == site.network }
            .filter { let st = campaignStatus($0); return st != "منتهية" && st != "تمت الإزالة" }
            .sorted { $0.startDate > $1.startDate }
            .first
    }

    func sites(inNetwork network: String) -> [PlateSite] {
        guard !network.isEmpty else { return [] }
        return data.sites.filter { $0.network == network }
    }

    var networks: [String] {
        Array(Set(data.sites.map(\.network) + data.campaigns.map(\.network)))
            .filter { !$0.isEmpty }.sorted()
    }

    var activeCampaignsCount: Int {
        data.campaigns.filter {
            let s = campaignStatus($0)
            return s == "تم التركيب" || s == "جاري التركيب" || s == "تعديل"
        }.count
    }

    // When an incident plate is chosen, sync matching site status.
    func syncSiteStatus(for incident: Incident) {
        for i in data.sites.indices where data.sites[i].plateNumber == incident.plateNumber {
            data.sites[i].status = incident.status
        }
    }

    func go(toTab tab: Int, more: String? = nil) {
        selectedTab = tab
        moreSection = more
    }
}

struct AlertItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
    let icon: String
    let tab: Int
    let more: String?
}

extension Store {
    var alerts: [AlertItem] {
        var out: [AlertItem] = []
        let soon = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        func check(_ date: Date, _ title: String, _ detail: String, _ tab: Int, _ more: String?) {
            if date <= soon {
                let f = DateFormatter(); f.dateStyle = .medium; f.locale = Locale(identifier: "ar")
                out.append(AlertItem(title: title, detail: "\(detail) — \(f.string(from: date))",
                                     icon: "exclamationmark.triangle.fill", tab: tab, more: more))
            }
        }
        for car in data.cars {
            check(car.licenseExpiry, "انتهاء رخصة", car.employeeName, 4, "cars")
            check(car.authorizationExpiry, "انتهاء تفويض", car.employeeName, 4, "cars")
            check(car.inspectionExpiry, "انتهاء الفحص الدوري", car.employeeName, 4, "cars")
        }
        for w in data.workers {
            check(w.idExpiry, "انتهاء هوية", w.name, 4, "workers")
            check(w.contractExpiry, "انتهاء عقد", w.name, 4, "workers")
        }
        for c in data.custodies where c.status != "تم التسوية" {
            out.append(AlertItem(title: "عهدة غير مسوّاة", detail: "\(c.purpose) — \(c.amount)",
                                 icon: "banknote.fill", tab: 4, more: "custodies"))
        }
        for i in data.incidents where i.processingStatus != "تمت المعالجة" {
            out.append(AlertItem(title: "حادث قيد المعالجة", detail: "لوحة إعلانية \(i.plateNumber) — \(i.status)",
                                 icon: "exclamationmark.triangle.fill", tab: 1, more: nil))
        }
        return out
    }
}
