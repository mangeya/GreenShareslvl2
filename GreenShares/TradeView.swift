import SwiftUI
import SwiftData

struct RewardView: View {
    @Environment(\.modelContext) private var modelContext
    let user: User
    @StateObject private var portfolioManager: PortfolioManager
    @State private var showShareSheet = false
    
    init(user: User) {
        self.user = user
        self._portfolioManager = StateObject(wrappedValue: PortfolioManager(user: user))
    }
    
    private let coupons = [
        RewardCoupon(
            title: "5% Off Groceries",
            description: "Get 5% off at participating stores",
            discountPercentage: 5,
            imageName: "Trees",
            expiryDate: Date().addingTimeInterval(60*60*24*30)
        ),
        RewardCoupon(
            title: "10% Off Sustainable Brands",
            description: "Shop eco-friendly products at a discount",
            discountPercentage: 10,
            imageName: "PlantGrowing",
            expiryDate: Date().addingTimeInterval(60*60*24*30)
        ),
        RewardCoupon(
            title: "Free EV Charging",
            description: "One free charging session at partners",
            discountPercentage: 100,
            imageName: "MoneyPlant",
            expiryDate: Date().addingTimeInterval(60*60*24*15)
        )
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 25) {
                    let currentTier = RewardsTier.getCurrentTier(for: portfolioManager.retiredCredits)
                    let nextTier = RewardsTier.getNextTier(for: currentTier)
                    
                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.1))
                                .frame(width: 120, height: 120)
                            
                            VStack(spacing: 8) {
                                Image(systemName: "leaf.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.green)
                                
                                Text(currentTier.rawValue)
                                    .font(.title2)
                                    .fontWeight(.semibold)
                            }
                        }
                        
                        if let nextTier = nextTier {
                            VStack(spacing: 8) {
                                HStack {
                                    Text("Next Level: \(nextTier.rawValue)")
                                        .font(.headline)
                                    Spacer()
                                    Text("\(portfolioManager.retiredCredits, specifier: "%.2f")/\(nextTier.requiredTons, specifier: "%.2f") tons")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                ProgressView(value: portfolioManager.retiredCredits, total: nextTier.requiredTons)
                                    .accentColor(.green)
                            }
                        }
                        
                        Text("Keep retiring to unlock more rewards!")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom)
                    
                    VStack(spacing: 15) {
                        Text("Available Rewards")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 15) {
                                ForEach(coupons) { coupon in
                                    CouponCard(coupon: coupon)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    
                    Button(action: { showShareSheet = true }) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text "Share Your Progress")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Rewards")
            .sheet(isPresented: $showShareSheet) {
                let shareText = "I've achieved \(RewardsTier.getCurrentTier(for: portfolioManager.retiredCredits).rawValue) tier on GreenShares by retiring \(portfolioManager.retiredCredits, specifier: "%.2f") tons of carbon! Join me in fighting climate change. #GreenShares #ClimateAction"
                ShareSheet(activityItems: [shareText])
            }
            .onAppear {
                portfolioManager.setModelContext(modelContext)
            }
        }
    }
}

struct RewardCoupon: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let discountPercentage: Int
    let imageName: String
    let expiryDate: Date
}

struct CouponCard: View {
    let coupon: RewardCoupon
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(coupon.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 260, height: 120)
                .clipped()
                .cornerRadius(12, corners: [.topLeft, .topRight])
            
            HStack {
                Text("\(coupon.discountPercentage)% OFF")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green)
                    .cornerRadius(4)
                
                Spacer()
                
                Text("Expires: \(expiryDate(coupon.expiryDate))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            Text(coupon.title)
                .font(.headline)
                .lineLimit(1)
                .padding(.horizontal)
            
            Text(coupon.description)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)
                .padding(.horizontal)
                .padding(.bottom)
        }
        .frame(width: 260, height: 230)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private func expiryDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd/yy"
        return formatter.string(from: date)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat
    var corners: UIRectCorner
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

enum RewardsTier: String, CaseIterable {
    case seedling = "Seedling"
    case sapling = "Sapling"
    case tree = "Tree"
    case forest = "Forest"
    
    var requiredTons: Double {
        switch self {
        case
