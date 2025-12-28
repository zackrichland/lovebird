import SwiftUI

struct DoodleRow: View {
    let doodle: Doodle
    let currentUserId: UUID
    let partnerName: String?

    var isFromCurrentUser: Bool {
        doodle.senderId == currentUserId
    }
    
    var body: some View {
        HStack {
            AsyncImage(url: doodle.fullImageUrl) { phase in
                switch phase {
                case .empty:
                    Color.gray.opacity(0.2)
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                        .background(Color.white)
                case .failure:
                    Image(systemName: "exclamationmark.triangle")
                @unknown default:
                    EmptyView()
                }
            }
            .frame(width: 80, height: 80)
            .cornerRadius(8)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.2)))
            
            VStack(alignment: .leading) {
                Text(isFromCurrentUser ? "You" : (partnerName ?? "Partner"))
                    .font(.headline)
                Text(doodle.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
