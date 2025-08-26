//
//  PortfolioManager.swift
//  GreenShares
//
//  Created by m kaushik on 8/26/25.
//

import SwiftUI
import SwiftData
import Foundation

@Observable
class PortfolioManager {
    private let user: User
    private var modelContext: ModelContext?
    
    init(user: User) {
        self.user = user
    }
    
    func setModelContext(_ context: ModelContext) {
        self.modelContext = context
    }
    
    var cash: Double {
        user.cash
    }
    
    var retiredCredits: Double {
        user.retiredCredits
    }
    
    var totalCarbonOffset: Double {
        user.holdings.filter { $0.status == "active" }.reduce(0) { $0 + $1.tons }
    }
    
    var activeHoldings: [CarbonHolding] {
        user.holdings.filter { $0.status == "active" }
    }
    
    var recentTransactions: [Transaction] {
        user.transactions.sorted { $0.timestamp > $1.timestamp }.prefix(10).map { $0 }
    }
    
    func buyCredits(from project: CarbonProject, tons: Double) throws -> Bool {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        let cost = project.pricePerTon * tons
        
        guard cost <= user.cash else {
            throw PortfolioError.insufficientFunds
        }
        
        guard tons <= project.availableCredits else {
            throw PortfolioError.insufficientCredits
        }
        
        user.cash -= cost
        project.availableCredits -= tons
        
        if let existingHolding = user.holdings.first(where: { $0.projectId == project.id && $0.status == "active" }) {
            let totalTons = existingHolding.tons + tons
            let weightedPrice = (existingHolding.purchasePrice * existingHolding.tons + project.pricePerTon * tons) / totalTons
            
            existingHolding.tons = totalTons
            existingHolding.purchasePrice = weightedPrice
            existingHolding.purchaseDate = Date()
        } else {
            let newHolding = CarbonHolding(
                projectId: project.id,
                projectName: project.name,
                tons: tons,
                purchasePrice: project.pricePerTon
            )
            newHolding.user = user
            context.insert(newHolding)
        }
        
        let transaction = Transaction(
            type: .buy,
            projectId: project.id,
            projectName: project.name,
            tons: tons,
            pricePerTon: project.pricePerTon
        )
        transaction.user = user
        context.insert(transaction)
        
        try context.save()
        return true
    }
    
    func sellCredits(from holding: CarbonHolding, tons: Double) throws -> Bool {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        guard holding.status == "active" else {
            throw PortfolioError.insufficientHoldings
        }
        
        guard tons <= holding.tons else {
            throw PortfolioError.insufficientHoldings
        }
        
        let projectDescriptor = FetchDescriptor<CarbonProject>(
            predicate: #Predicate<CarbonProject> { $0.id == holding.projectId }
        )
        guard let project = try context.fetch(projectDescriptor).first else {
            throw PortfolioError.insufficientCredits
        }
        
        let salePrice = project.pricePerTon
        user.cash += salePrice * tons
        
        if tons < holding.tons {
            holding.tons -= tons
        } else {
            holding.status = "sold"
        }
        
        project.availableCredits += tons
        
        let transaction = Transaction(
            type: .sell,
            projectId: holding.projectId,
            projectName: holding.projectName,
            tons: tons,
            pricePerTon: salePrice
        )
        transaction.user = user
        context.insert(transaction)
        
        try context.save()
        return true
    }
    
    func retireCredits(from holding: CarbonHolding, tons: Double) throws -> Bool {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        guard holding.status == "active" else {
            throw PortfolioError.insufficientHoldings
        }
        
        guard tons <= holding.tons else {
            throw PortfolioError.insufficientHoldings
        }
        
        if tons < holding.tons {
            holding.tons -= tons
        } else {
            holding.status = "retired"
        }
        
        user.retiredCredits += tons
        
        let transaction = Transaction(
            type: .retire,
            projectId: holding.projectId,
            projectName: holding.projectName,
            tons: tons,
            pricePerTon: holding.purchasePrice
        )
        transaction.user = user
        context.insert(transaction)
        
        try context.save()
        return true
    }
    
    func addFootprintEntry(category: FootprintEntry.FootprintCategory, subcategory: String, amount: Double, unit: String, dataSource: FootprintEntry.DataSource) throws {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        let carbonTons = calculateCarbonFootprint(category: category, subcategory: subcategory, amount: amount, unit: unit)
        
        let entry = FootprintEntry(
            category: category,
            subcategory: subcategory,
            amount: amount,
            unit: unit,
            dataSource: dataSource
        )
        entry.userEmail = user.email
        entry.carbonTons = carbonTons
        context.insert(entry)
        
        try context.save()
    }
    
    func addIdentityVerification(type: IdentityVerification.VerificationType) throws -> IdentityVerification {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        let verification = IdentityVerification(userEmail: user.email, verificationType: type)
        context.insert(verification)
        try context.save()
        
        simulateVerificationProcess(verification)
        return verification
    }
    
    func addAPIConnection(provider: String, type: APIConnection.ConnectionType) throws -> APIConnection {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        let connection = APIConnection(userEmail: user.email, provider: provider, connectionType: type)
        context.insert(connection)
        try context.save()
        
        simulateAPIConnection(connection)
        return connection
    }
    
    func syncDataFromConnection(_ connection: APIConnection) throws {
        guard let context = modelContext else {
            throw PortfolioError.noContext
        }
        
        try syncFromConnection(connection)
        try context.save()
    }
    
    private func calculateCarbonFootprint(category: FootprintEntry.FootprintCategory, subcategory: String, amount: Double, unit: String) -> Double {
        switch category {
        case .transportation:
            if subcategory == "driving" && unit == "miles" {
                return amount * 0.000404
            }
        case .energy:
            if subcategory == "electricity" && unit == "kWh" {
                return amount * 0.000707
            } else if unit == "therms" {
                return amount * 0.0053
            }
        case .travel:
            if subcategory == "flights" && unit == "miles" {
                return amount * 0.000249
            }
        case .food:
            return amount * 0.001
        }
        return 0
    }
    
    private func simulateVerificationProcess(_ verification: IdentityVerification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            verification.status = "verified"
            verification.verifiedAt = Date()
            self.user.isVerified = true
            try? self.modelContext?.save()
        }
    }
    
    private func simulateAPIConnection(_ connection: APIConnection) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            connection.status = "connected"
            connection.lastSyncDate = Date()
            try? self.modelContext?.save()
        }
    }
    
    private func syncFromConnection(_ connection: APIConnection) throws {
        switch connection.provider {
        case "tesla":
            try addFootprintEntry(
                category: .transportation,
                subcategory: "driving",
                amount: Double.random(in: 50...200),
                unit: "miles",
                dataSource: .teslaAPI
            )
        case "pge", "utility":
            try addFootprintEntry(
                category: .energy,
                subcategory: "electricity",
                amount: Double.random(in: 300...800),
                unit: "kWh",
                dataSource: .utilityAPI
            )
        default:
            break
        }
        
        connection.lastSyncDate = Date()
    }
}

enum PortfolioError: LocalizedError {
    case noContext
    case insufficientFunds
    case insufficientCredits
    case insufficientHoldings
    case syncFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .noContext:
            return "Database context not available"
        case .insufficientFunds:
            return "Insufficient funds for this transaction"
        case .insufficientCredits:
            return "Not enough credits available for purchase"
        case .insufficientHoldings:
            return "Insufficient holdings for this operation"
        case .syncFailed(let message):
            return "Data sync failed: \(message)"
        }
    }
}
