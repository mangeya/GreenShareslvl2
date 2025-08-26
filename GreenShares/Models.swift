
import SwiftData
import Foundation

@Model
final class User {
    @Attribute(.unique) var id: UUID
    var email: String
    var isVerified: Bool
    var createdAt: Date
    var cash: Double
    var retiredCredits: Double
    
    @Relationship(deleteRule: .cascade) var holdings: [CarbonHolding]
    @Relationship(deleteRule: .cascade) var footprintEntries: [FootprintEntry]
    @Relationship(deleteRule: .cascade) var transactions: [Transaction]
    
    init(email: String) {
        self.id = UUID()
        self.email = email
        self.isVerified = false
        self.createdAt = Date()
        self.cash = 1000.0
        self.retiredCredits = 0.0
        self.holdings = []
        self.footprintEntries = []
        self.transactions = []
    }
    
    var totalCarbonOffset: Double {
        holdings.reduce(0) { $0 + $1.tons }
    }
}

@Model
final class CarbonProject {
    @Attribute(.unique) var id: UUID
    var name: String
    var projectDescription: String
    var pricePerTon: Double
    var imageName: String
    var location: String
    var projectType: String
    var isActive: Bool
    var totalCapacity: Double
    var availableCredits: Double
    var verificationStandard: String
    var createdAt: Date
    
    init(name: String, description: String, pricePerTon: Double, imageName: String, location: String, projectType: ProjectType) {
        self.id = UUID()
        self.name = name
        self.projectDescription = description
        self.pricePerTon = pricePerTon
        self.imageName = imageName
        self.location = location
        self.projectType = projectType.rawValue
        self.isActive = true
        self.totalCapacity = 10000.0
        self.availableCredits = 10000.0
        self.verificationStandard = "VCS"
        self.createdAt = Date()
    }
    
    enum ProjectType: String, CaseIterable {
        case reforestation = "Reforestation"
        case solarEnergy = "Solar Energy"
        case windEnergy = "Wind Energy"
        case oceanConservation = "Ocean Conservation"
    }
}

@Model
final class CarbonHolding {
    @Attribute(.unique) var id: UUID
    var projectId: UUID
    var projectName: String
    var tons: Double
    var purchasePrice: Double
    var purchaseDate: Date
    var status: String
    var user: User?
    
    init(projectId: UUID, projectName: String, tons: Double, purchasePrice: Double) {
        self.id = UUID()
        self.projectId = projectId
        self.projectName = projectName
        self.tons = tons
        self.purchasePrice = purchasePrice
        self.purchaseDate = Date()
        self.status = "active"
    }
    
    var totalCost: Double {
        return tons * purchasePrice
    }
}

@Model
final class Transaction {
    @Attribute(.unique) var id: UUID
    var type: String
    var projectId: UUID
    var projectName: String
    var tons: Double
    var pricePerTon: Double
    var timestamp: Date
    var user: User?
    
    init(type: TransactionType, projectId: UUID, projectName: String, tons: Double, pricePerTon: Double) {
        self.id = UUID()
        self.type = type.rawValue
        self.projectId = projectId
        self.projectName = projectName
        self.tons = tons
        self.pricePerTon = pricePerTon
        self.timestamp = Date()
    }
    
    enum TransactionType: String {
        case buy = "buy"
        case sell = "sell"
        case retire = "retire"
    }
}

@Model
final class FootprintEntry {
    @Attribute(.unique) var id: UUID
    var userEmail: String
    var category: String
    var subcategory: String
    var amount: Double
    var unit: String
    var carbonTons: Double
    var dataSource: String
    var timestamp: Date
    var isVerified: Bool
    
    init(category: FootprintCategory, subcategory: String, amount: Double, unit: String, dataSource: DataSource) {
        self.id = UUID()
        self.userEmail = ""
        self.category = category.rawValue
        self.subcategory = subcategory
        self.amount = amount
        self.unit = unit
        self.carbonTons = 0.0
        self.dataSource = dataSource.rawValue
        self.timestamp = Date()
        self.isVerified = dataSource != .manual
    }
    
    enum FootprintCategory: String, CaseIterable {
        case transportation = "transportation"
        case energy = "energy"
        case food = "food"
        case travel = "travel"
    }
    
    enum DataSource: String {
        case manual = "manual"
        case utilityAPI = "utility_api"
        case teslaAPI = "tesla_api"
        case bankAPI = "bank_api"
    }
}

@Model
final class IdentityVerification {
    @Attribute(.unique) var id: UUID
    var userEmail: String
    var verificationType: String
    var status: String
    var submittedAt: Date
    var verifiedAt: Date?
    var documentPath: String?
    var verificationData: Data?
    
    init(userEmail: String, verificationType: VerificationType) {
        self.id = UUID()
        self.userEmail = userEmail
        self.verificationType = verificationType.rawValue
        self.status = "pending"
        self.submittedAt = Date()
    }
    
    enum VerificationType: String {
        case document = "document"
        case bankConnection = "bank_connection"
        case utilityConnection = "utility_connection"
    }
}

@Model
final class APIConnection {
    @Attribute(.unique) var id: UUID
    var userEmail: String
    var provider: String
    var connectionType: String
    var status: String
    var lastSyncDate: Date?
    var encryptedCredentials: Data?
    var refreshToken: String?
    var createdAt: Date
    
    init(userEmail: String, provider: String, connectionType: ConnectionType) {
        self.id = UUID()
        self.userEmail = userEmail
        self.provider = provider
        self.connectionType = connectionType.rawValue
        self.status = "disconnected"
        self.createdAt = Date()
    }
    
    enum ConnectionType: String {
        case oauth = "oauth"
        case apiKey = "api_key"
        case credentials = "credentials"
    }
}
