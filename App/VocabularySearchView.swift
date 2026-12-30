import SwiftUI
import UIKit

/// US-21: Offline vocabulary search across core words and all fringe/personal words.
/// Tapping a result speaks it (if speak-on-select is on) and adds it to the message bar without moving any buttons.
struct VocabularySearchView: View {
    @ObservedObject var model: BoardViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private var results: [VocabularySearchResult] {
        model.searchWords(matching: query)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search words…", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.title3)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("vocabulary-search-field")
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                                .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
                        }
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

                if results.isEmpty {
                    ContentUnavailableView("No matching words",
                                           systemImage: "magnifyingglass",
                                           description: Text("Try a different spelling. Hidden words are excluded from search."))
                } else {
                    List(results) { hit in
                        Button {
                            model.select(hit)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                resultIcon(hit)
                                    .frame(width: 52, height: 52)
                                    .background(model.fillColour(forKey: hit.colourKey))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.black.opacity(0.35), lineWidth: 2))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: hit.label)
                                        .font(.title3.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(verbatim: hit.locationLabel)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(hit.label), in \(hit.locationLabel)")
                        .accessibilityHint("Double-tap to add this word to the message")
                        .accessibilityIdentifier("search-result-\(hit.id)")
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Search words")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
        }
    }

    @ViewBuilder
    private func resultIcon(_ hit: VocabularySearchResult) -> some View {
        if let custom = model.customPhoto(for: hit.id) {
            Image(uiImage: custom).resizable().scaledToFill()
        } else if let symbol = hit.symbol, UIImage(named: symbol) != nil {
            Image(symbol).resizable().scaledToFit().padding(4)
        } else {
            Text(verbatim: String(hit.label.prefix(3)))
                .font(.headline.weight(.bold))
                .foregroundStyle(model.textColour)
        }
    }
}
