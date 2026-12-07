import SwiftUI

/// First-run setup: pick the grid size. 4x4 is selected for you, so one tap on Start is enough.
/// The choice is stored on the device only and can be changed later in Settings.
/// Smaller grids hide words; they never move them.
struct SetupView: View {
    @ObservedObject var settings: AppSettings
    @State private var selection: GridPreset = .default

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("setup.explanation")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)

                VStack(spacing: BoardMetrics.spacing) {
                    ForEach(GridPreset.allCases, id: \.self) { preset in
                        option(preset)
                    }
                }

                Spacer(minLength: 0)

                Button {
                    settings.completeSetup(with: selection)
                } label: {
                    Text("setup.start")
                        .font(.title2.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("setup-start")
            }
            .padding()
            .frame(maxWidth: 640)
            .navigationTitle(Text("setup.title"))
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func option(_ preset: GridPreset) -> some View {
        Button {
            selection = preset
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selection == preset ? "checkmark.circle.fill" : "circle")
                    .font(.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.setupTitle).font(.title2.weight(.semibold))
                    Text(preset.setupDetail).font(.body).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
            .background(selection == preset ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == preset ? .isSelected : [])
        .accessibilityIdentifier("setup-\(preset.rawValue)")
    }
}

extension GridPreset {
    /// "4 × 4", localised as a plain string key per size.
    var setupTitle: LocalizedStringKey {
        switch self {
        case .grid4x4: return "setup.option.4x4"
        case .grid6x6: return "setup.option.6x6"
        case .grid8x8: return "setup.option.8x8"
        }
    }

    var setupDetail: LocalizedStringKey {
        switch self {
        case .grid4x4: return "setup.detail.4x4"
        case .grid6x6: return "setup.detail.6x6"
        case .grid8x8: return "setup.detail.8x8"
        }
    }

    /// Short name for pickers.
    var pickerTitle: LocalizedStringKey {
        switch self {
        case .grid4x4: return "settings.grid.4x4"
        case .grid6x6: return "settings.grid.6x6"
        case .grid8x8: return "settings.grid.8x8"
        }
    }
}
