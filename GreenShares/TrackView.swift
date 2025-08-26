import SwiftUI
import SwiftData
import Charts

struct TrackView: View {
    @Environment(\.modelContext) private var modelContext
    let user: User
    @StateObject private var portfolioManager: PortfolioManager
    @State private var showingSheet = false
    
    init(user: User) {
        self.user = user
        self._portfolioManager = StateObject(wrappedValue: PortfolioManager(user: user))
    }
    
    var data: [(String, Double)] {
        let categories = FootprintEntry.FootprintCategory.allCases
        return categories.map { category in
            let total = user.footprintEntries
                .filter { $0.category == category.rawValue }
                .reduce(0) { $0 + $1.carbonTons }
            return (category.rawValue.capitalized, total)
        }.filter { $1 > 0 }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    GroupBox(label: Text("Set Your Goal")) {
                        TextField("Enter year to go net-zero", text: .constant(""))
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    GroupBox(label: Text("Historical Tracking")) {
                        Chart {
                            ForEach(data, id: \.0) { item in
                                SectorMark(angle: .value("Tons", item.1))
                                    .foregroundStyle(by: .value("Category", item.0))
                            }
                        }
                        .frame(height: 200)
                        Text("Estimated CO₂ Emissions: \(data.reduce(0) { $0 + $1.1 }, specifier: "%.2f") tons/year")
                    }
                }
                .padding()
                .toolbar {
                    Button(action: { showingSheet.toggle() }) {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingSheet) {
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            GroupBox(label: Text("Identity Verification")) {
                                Text("Upload ID or connect to financial provider.")
                                Button("Verify Identity") {
                                    try? portfolioManager.addIdentityVerification(type: .document)
                                }
                            }
                            GroupBox(label: Text("Carbon Footprint Input")) {
                                Text("Take a quiz or upload your utility bill.")
                                Button("Start Quiz") { }
                                Button("Upload Utility Bill") { }
                            }
                            GroupBox(label: Text("Manual Input")) {
                                TextField("Miles driven", text: .constant(""))
                                TextField("Utility kWh", text: .constant(""))
                                TextField("Flights taken", text: .constant(""))
                            }
                            GroupBox(label: Text("API Integrations")) {
                                Button("Connect Utility Account") {
                                    try? portfolioManager.addAPIConnection(provider: "pge", type: .oauth)
                                }
                                Button("Connect Tesla Account") {
                                    try? portfolioManager.addAPIConnection(provider: "tesla", type: .oauth)
                                }
                                Button("Connect Bank") {
                                    try? portfolioManager.addAPIConnection(provider: "chase_bank", type: .oauth)
                                }
                            }
                        }
                        .padding()
                    }
                    .navigationTitle("Add Carbon Data")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        Button("Cancel") {
                            showingSheet.toggle()
                        }
                    }
                }
            }
            .navigationTitle("Carbon Tracker")
            .onAppear {
                portfolioManager.setModelContext(modelContext)
            }
        }
    }
}

#Preview {
    TrackView(user: User(email: "test@example.com"))
}
