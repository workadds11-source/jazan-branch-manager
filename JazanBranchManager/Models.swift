import Foundation

struct Incident: Identifiable, Codable, Hashable {
    var id = UUID()
    var plateNumber: String = ""
    var plateType: String = ""
    var descriptionText: String = ""
    var location: String = ""
    var status: String = "جاري الإزالة" // تمت الإزالة / جاري الإزالة / ضرر قابل للمعالجة
    var baseStatus: String = "سليمة" // سليمة / تالفة
    var processingStatus: String = "قيد المعالجة" // تمت المعالجة / قيد المعالجة
    var photoBefore: Data? = nil
    var photoAfter: Data? = nil
    var createdAt: Date = Date()
}

struct PlateSite: Identifiable, Codable, Hashable {
    var id = UUID()
    var plateNumber: String = ""
    var plateType: String = ""
    var latitude: Double = 16.8892
    var longitude: Double = 42.5511
    var notes: String = ""
    var status: String = "سليمة"
}

struct Custody: Identifiable, Codable, Hashable {
    var id = UUID()
    var requestDate: Date = Date()
    var purpose: String = ""
    var amount: Double = 0
    var status: String = "تم الاستلام" // تم الاستلام / تم التسوية
    var settlementDate: Date? = nil
}

struct Car: Identifiable, Codable, Hashable {
    var id = UUID()
    var employeeName: String = ""
    var idNumber: String = ""
    var licenseExpiry: Date = Date()
    var authorizationExpiry: Date = Date()
    var inspectionExpiry: Date = Date()
}

struct Worker: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = ""
    var employeeNumber: String = ""
    var idNumber: String = ""
    var idExpiry: Date = Date()
    var contractExpiry: Date = Date()
    var department: String = "إدارة الصيانة"
}

struct DailyTask: Identifiable, Codable, Hashable {
    var id = UUID()
    var date: Date = Date()
    var plateNumber: String = ""
    var plateType: String = ""
    var team: String = "Team 1"
    var latitude: Double = 16.8892
    var longitude: Double = 42.5511
    var previousWork: String = "نظافة"
    var currentWork: String = "نظافة"
    var branch: String = "جازان"
    var supervisor: String = "مصعب محمد عثمان"
    var responsibleNames: [String] = []
}

struct Campaign: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = ""
    var network: String = ""
    var startDate: Date = Date()
    var endDate: Date = Date()
    var manualStatus: String = "" // "" = تلقائي، أو سارية / جاري التركيب / منتهية / قديمة
    var weeks: Int {
        let days = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        return max(1, Int(ceil(Double(max(days, 1)) / 7.0)))
    }
}

struct AppData: Codable {
    var incidents: [Incident] = []
    var sites: [PlateSite] = []
    var custodies: [Custody] = []
    var cars: [Car] = []
    var workers: [Worker] = []
    var tasks: [DailyTask] = []
    var campaigns: [Campaign] = []
}

enum Options {
    static let incidentStatuses = ["تمت الإزالة", "جاري الإزالة", "ضرر قابل للمعالجة"]
    static let baseStatuses = ["سليمة", "تالفة"]
    static let processingStatuses = ["تمت المعالجة", "قيد المعالجة"]
    static let custodyStatuses = ["تم الاستلام", "تم التسوية"]
    static let teams = ["Team 1", "Team 2", "Team 3", "Team 4"]
    static let workTypes = ["نظافة", "صيانة كهرباء", "حادث", "تركيب", "إزالة"]
    static let campaignStatuses = ["سارية", "جاري التركيب", "منتهية / قديمة"]
    static let departments = ["إدارة الصيانة", "إدارة التشغيل", "الإدارة"]
}
