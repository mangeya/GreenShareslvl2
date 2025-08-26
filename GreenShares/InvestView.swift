import SwiftUI
import SwiftData

struct InvestView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var projects: [CarbonProject]
    let user: User
    @StateObject private var portfolioManager: PortfolioManager
    
    init(user: User) {
        self.user = user
        self._portfolioManager = StateObject(wrappedValue: PortfolioManager(user: user))
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 15) {
                    ForEach(projects) { project in
                        ProjectCard(project: project, isSelected: false) {
                            // No selection needed for InvestView
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Impact Projects")
            .onAppear {
                portfolioManager.setModelContext(modelContext)
            }
        }
    }
}

#Preview {
    InvestView(user: User(email: "test@example.com"))
}
