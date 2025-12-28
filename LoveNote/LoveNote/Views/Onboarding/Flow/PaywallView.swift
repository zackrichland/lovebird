import SwiftUI

/// Screen 4: Hard paywall - NO SKIP option
/// Placeholder for SuperWall integration
/// Shows blurred doodle behind frosted glass with pricing options
struct PaywallView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @State private var selectedPlan: PricingPlan = .yearly
    @State private var contentOpacity: Double = 0
    @State private var isProcessing = false

    var body: some View {
        ZStack {
            // Blurred doodle background
            BlurredDoodleBackground(imageData: flowManager.doodleImageData)

            // Content
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    Spacer()
                        .frame(height: 60)

                    // Header
                    VStack(spacing: 8) {
                        Text("Send your love note")
                            .font(.title)
                            .fontWeight(.bold)

                        Text("Start your free trial to deliver unlimited notes, doodles & surprises")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 20)
                    }

                    // Doodle preview (small, blurred)
                    if let imageData = flowManager.doodleImageData,
                       let uiImage = UIImage(data: imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 120, height: 120)
                            .cornerRadius(16)
                            .blur(radius: 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Color.white.opacity(0.5), lineWidth: 2)
                            )
                            .shadow(color: .black.opacity(0.1), radius: 10)
                    }

                    // Pricing options
                    VStack(spacing: 12) {
                        PricingOptionCard(
                            plan: .yearly,
                            isSelected: selectedPlan == .yearly
                        ) {
                            selectedPlan = .yearly
                        }

                        PricingOptionCard(
                            plan: .monthly,
                            isSelected: selectedPlan == .monthly
                        ) {
                            selectedPlan = .monthly
                        }
                    }
                    .padding(.horizontal, 24)

                    // Features list
                    VStack(alignment: .leading, spacing: 12) {
                        FeatureRow(icon: "heart.fill", text: "Unlimited love notes")
                        FeatureRow(icon: "rectangle.on.rectangle", text: "Home screen widgets")
                        FeatureRow(icon: "lock.fill", text: "End-to-end encrypted")
                        FeatureRow(icon: "bell.fill", text: "Daily prompts")
                    }
                    .padding(.horizontal, 40)
                    .padding(.vertical, 16)

                    // CTA Button
                    Button {
                        startTrial()
                    } label: {
                        HStack {
                            if isProcessing {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Start Free Trial & Send")
                                    .fontWeight(.semibold)
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(Color.loveNotePink)
                        .cornerRadius(16)
                    }
                    .disabled(isProcessing)
                    .padding(.horizontal, 24)

                    // Legal text
                    Text(legalText)
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)

                    Spacer()
                        .frame(height: 40)
                }
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                contentOpacity = 1
            }
        }
    }

    private var legalText: String {
        if selectedPlan == .yearly {
            return "7-day free trial, then $29.99/year. Cancel anytime."
        } else {
            return "$4.99/month. Cancel anytime."
        }
    }

    private func startTrial() {
        isProcessing = true

        // TODO: Integrate with SuperWall
        // For now, simulate purchase and advance
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isProcessing = false
            flowManager.hasActiveSubscription = true
            flowManager.advance()
        }
    }
}

// MARK: - Pricing Plan

enum PricingPlan {
    case yearly
    case monthly

    var title: String {
        switch self {
        case .yearly: return "$29.99/year"
        case .monthly: return "$4.99/month"
        }
    }

    var subtitle: String {
        switch self {
        case .yearly: return "7-day free trial • Best value"
        case .monthly: return "Billed monthly"
        }
    }

    var badge: String? {
        switch self {
        case .yearly: return "BEST VALUE"
        case .monthly: return nil
        }
    }
}

// MARK: - Pricing Option Card

struct PricingOptionCard: View {
    let plan: PricingPlan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(plan.title)
                            .font(.headline)
                            .foregroundColor(.primary)

                        if let badge = plan.badge {
                            Text(badge)
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.loveNotePink)
                                .cornerRadius(4)
                        }
                    }

                    Text(plan.subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Selection indicator
                Circle()
                    .strokeBorder(
                        isSelected ? Color.loveNotePink : Color.secondary.opacity(0.3),
                        lineWidth: isSelected ? 6 : 2
                    )
                    .frame(width: 24, height: 24)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
                    .shadow(
                        color: isSelected ? Color.loveNotePink.opacity(0.2) : Color.black.opacity(0.05),
                        radius: isSelected ? 8 : 4
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isSelected ? Color.loveNotePink : Color.clear,
                        lineWidth: 2
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.loveNotePink)
                .frame(width: 20)

            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)

            Spacer()
        }
    }
}

// MARK: - Preview

#Preview {
    let manager = OnboardingFlowManager()
    // Create a simple pink square as mock doodle data
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200))
    let image = renderer.image { ctx in
        UIColor.systemPink.setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
    }
    manager.doodleImageData = image.pngData()

    return PaywallView()
        .environmentObject(manager)
}
