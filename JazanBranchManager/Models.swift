import Foundation

struct Incident: Identifiable, Codable, Hashable {
    var id = UUID()
    var plateNumber: String = "" // رقم اللوحة الإعلانية
    var plateType: String = ""
    var network: String = "" // رقم الشبكة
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
    var plateNumber: String = "" // رقم اللوحة الإعلانية
    var plateType: String = ""
    var network: String = "" // رقم الشبكة
    var locationName: String = ""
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
    var branch: String = "جيزان"
    var supervisor: String = "مصعب محمد عثمان"
    var responsibleNames: [String] = []
}

struct Campaign: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String = "" // اسم العميل
    var network: String = "" // رقم الشبكة
    var posterNumber: String = "" // رقم البوستر
    var posterCount: Int = 0 // عدد البوستر
    var designCount: Int = 0 // عدد التصاميم
    var notes: String = "" // ملاحظات
    var workerNames: [String] = [] // العمال المسؤولون عن التركيب
    var team: String = "Team 1"
    var installDate: Date = Date()
    var photoData: Data? = nil // صورة مستوردة (جاهزة للقراءة OCR)
    var startDate: Date = Date()
    var endDate: Date = Date()
    var manualStatus: String = "جاري التركيب" // تم التركيب / جاري التركيب / تمت الإزالة / منتهية / تعديل
    var weeks: Int {
        let days = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        return max(1, Int(ceil(Double(max(days, 1)) / 7.0)))
    }
    enum CodingKeys: String, CodingKey {
        case id, name, network, posterNumber, posterCount, designCount, notes,
             workerNames, team, installDate, photoData, startDate, endDate, manualStatus
    }
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        network = try c.decodeIfPresent(String.self, forKey: .network) ?? ""
        posterNumber = try c.decodeIfPresent(String.self, forKey: .posterNumber) ?? ""
        posterCount = try c.decodeIfPresent(Int.self, forKey: .posterCount) ?? 0
        designCount = try c.decodeIfPresent(Int.self, forKey: .designCount) ?? 0
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        workerNames = try c.decodeIfPresent([String].self, forKey: .workerNames) ?? []
        team = try c.decodeIfPresent(String.self, forKey: .team) ?? "Team 1"
        installDate = try c.decodeIfPresent(Date.self, forKey: .installDate) ?? Date()
        photoData = try c.decodeIfPresent(Data.self, forKey: .photoData)
        startDate = try c.decodeIfPresent(Date.self, forKey: .startDate) ?? Date()
        endDate = try c.decodeIfPresent(Date.self, forKey: .endDate) ?? Date()
        manualStatus = try c.decodeIfPresent(String.self, forKey: .manualStatus) ?? "جاري التركيب"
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
    static let campaignStatuses = ["تم التركيب", "جاري التركيب", "تمت الإزالة", "منتهية", "تعديل"]
    static let departments = ["إدارة الصيانة", "إدارة التشغيل", "الإدارة"]
}

// تحمل البيانات القديمة عند إضافة حقول جديدة
extension Incident {
    enum CodingKeys: String, CodingKey {
        case id, plateNumber, plateType, network, descriptionText, location, status,
             baseStatus, processingStatus, photoBefore, photoAfter, createdAt
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        plateNumber = try c.decodeIfPresent(String.self, forKey: .plateNumber) ?? ""
        plateType = try c.decodeIfPresent(String.self, forKey: .plateType) ?? ""
        network = try c.decodeIfPresent(String.self, forKey: .network) ?? ""
        descriptionText = try c.decodeIfPresent(String.self, forKey: .descriptionText) ?? ""
        location = try c.decodeIfPresent(String.self, forKey: .location) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "جاري الإزالة"
        baseStatus = try c.decodeIfPresent(String.self, forKey: .baseStatus) ?? "سليمة"
        processingStatus = try c.decodeIfPresent(String.self, forKey: .processingStatus) ?? "قيد المعالجة"
        photoBefore = try c.decodeIfPresent(Data.self, forKey: .photoBefore)
        photoAfter = try c.decodeIfPresent(Data.self, forKey: .photoAfter)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

extension PlateSite {
    enum CodingKeys: String, CodingKey {
        case id, plateNumber, plateType, network, locationName, latitude, longitude, notes, status
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        plateNumber = try c.decodeIfPresent(String.self, forKey: .plateNumber) ?? ""
        plateType = try c.decodeIfPresent(String.self, forKey: .plateType) ?? ""
        network = try c.decodeIfPresent(String.self, forKey: .network) ?? ""
        locationName = try c.decodeIfPresent(String.self, forKey: .locationName) ?? ""
        latitude = try c.decodeIfPresent(Double.self, forKey: .latitude) ?? 16.8892
        longitude = try c.decodeIfPresent(Double.self, forKey: .longitude) ?? 42.5511
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        status = try c.decodeIfPresent(String.self, forKey: .status) ?? "سليمة"
    }
}
