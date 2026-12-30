import AVFoundation
import SwiftUI

/// US-05 (Australian English voice picker) and US-06 (Rate and pitch controls).
/// Opened from locked Settings only.
struct VoiceSettingsView: View {
    @ObservedObject var settings: AppSettings
    let onPreview: (String, String?, Float, Float) -> Void

    @State private var installedVoices: [VoiceCandidate] = []

    private var australianVoices: [VoiceCandidate] {
        installedVoices.filter(\.isAustralianEnglish)
    }

    private var otherEnglishVoices: [VoiceCandidate] {
        installedVoices.filter { !$0.isAustralianEnglish }
    }

    var body: some View {
        List {
            Section {
                Button {
                    onPreview("Hello, I am ready to talk.",
                              settings.selectedVoiceIdentifier,
                              settings.speechRate,
                              settings.speechPitch)
                } label: {
                    Label("Test voice", systemImage: "speaker.wave.2.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("voice-preview-button")
            }

            // US-06: Speech rate and pitch
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Speaking rate")
                            .font(.headline)
                        Spacer()
                        Text("\(Int((settings.speechRate / AVSpeechUtteranceDefaultSpeechRate) * 100))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: $settings.speechRate,
                           in: AppSettings.minSpeechRate...AppSettings.maxSpeechRate,
                           step: 0.01)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityLabel("Speaking rate")
                        .accessibilityIdentifier("speech-rate-slider")
                    Button("Reset rate to default") {
                        settings.resetSpeechRate()
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("reset-rate-button")
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Voice pitch")
                            .font(.headline)
                        Spacer()
                        Text(String(format: "%.2fx", settings.speechPitch))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: $settings.speechPitch,
                           in: AppSettings.minSpeechPitch...AppSettings.maxSpeechPitch,
                           step: 0.05)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityLabel("Voice pitch")
                        .accessibilityIdentifier("speech-pitch-slider")
                    Button("Reset pitch to default") {
                        settings.resetSpeechPitch()
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("reset-pitch-button")
                }
            } header: {
                Text("Rate and pitch")
            } footer: {
                Text("The default rate is slightly slower than normal for beginning communicators.")
            }

            // US-05: Voice picker
            Section {
                voiceRow(title: "Automatic (Best Australian English)",
                         subtitle: "Prefers Karen or Lee (en-AU) when installed",
                         badge: nil,
                         isSelected: settings.selectedVoiceIdentifier == nil) {
                    settings.selectedVoiceIdentifier = nil
                }

                ForEach(australianVoices) { voice in
                    voiceRow(title: voice.name,
                             subtitle: "Australian English (\(voice.language))",
                             badge: voice.qualityLabel,
                             isSelected: settings.selectedVoiceIdentifier == voice.identifier) {
                        settings.selectedVoiceIdentifier = voice.identifier
                    }
                }
            } header: {
                Text("Australian English voices")
            } footer: {
                Text("To download free higher-quality voices on this iPad, open iPad Settings → Accessibility → Spoken Content → Voices → English → English (Australia), then choose Karen (Enhanced) or Lee (Enhanced). Works completely offline once downloaded.")
            }

            if !otherEnglishVoices.isEmpty {
                Section("Other English voices") {
                    ForEach(otherEnglishVoices) { voice in
                        voiceRow(title: voice.name,
                                 subtitle: voice.language,
                                 badge: voice.qualityLabel,
                                 isSelected: settings.selectedVoiceIdentifier == voice.identifier) {
                            settings.selectedVoiceIdentifier = voice.identifier
                        }
                    }
                }
            }
        }
        .navigationTitle("Voice & speech")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            installedVoices = VoiceSelector.sortedEnglishVoices(from: SpeechService.systemVoices())
        }
    }

    private func voiceRow(title: String,
                          subtitle: String,
                          badge: String?,
                          isSelected: Bool,
                          onSelect: @escaping () -> Void) -> some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(verbatim: title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if let badge {
                            Text(verbatim: badge)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.accentColor.opacity(0.15))
                                .clipShape(Capsule())
                        }
                    }
                    Text(verbatim: subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                }
            }
            .frame(minHeight: BoardMetrics.minTargetSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
