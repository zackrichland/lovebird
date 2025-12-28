import SwiftUI

struct ConversationView: View {
    @ObservedObject var viewModel: HomeViewModel
    let userId: UUID
    
    var body: some View {
        ZStack {
            Image("CloudBG")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .ignoresSafeArea()
            
            if viewModel.isLoading && viewModel.doodles.isEmpty {
                ProgressView("Loading Doodles...")
            } else if viewModel.doodles.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "heart.slash")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    Text("No doodles yet.")
                        .foregroundColor(.secondary)
                }
            } else {
                List(viewModel.doodles) { doodle in
                    DoodleRow(doodle: doodle, currentUserId: userId, partnerName: viewModel.partnerName)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                .listStyle(.plain)
                .refreshable {
                    viewModel.refresh(for: userId)
                }
            }
        }
        .navigationTitle("You & \(viewModel.partnerName ?? "Partner")")
    }
}
