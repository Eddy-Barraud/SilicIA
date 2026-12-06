//
//  SharedSettingsView.swift
//  SilicIA
//
//  Unified settings view shared between SearchView and ChatView.
//

import SwiftUI

/// Unified settings view shared between `SearchView` and `ChatView`.
///
/// Provides configurable controls for:
/// - Temperature (randomness / creativity of model output)
/// - Token budget via unified `TokenBudgetSliderView`
/// - Multi-source context selection (`Offline`, `Wiki`, `Web`; `Wiki` and `Web` can be active together)
/// - Always-editable DuckDuckGo (including `0` = fast excerpts-only mode) and Wikipedia settings
/// - Wikipedia backend source (online vs. `wiki_fast`)
/// - Reader view & web summaries toggle (dependent on Apple Intelligence availability)
/// - Target model response language
struct SharedSettingsView: View {
    /// Binding controlling the presentation state of this modal settings sheet/overlay.
    @Binding var isPresented: Bool

    /// Mode of the presenting chat/search view; hides context source selection in `.pdfTalkme` mode.
    var mode: ChatViewMode = .full

    @Bindable private var settingsStore = AppSettingsStore.shared

    private var settings: AppSettings {
        settingsStore.settings
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: { isPresented = false }) {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text(L.t("common.back", language: settings.language))
                            .fontWeight(.medium)
                    }
                }
                .buttonStyle(.glass)
                .accessibilityLabel(L.t("common.back", language: settings.language))

                Spacer()
            }
            .padding()

            ScrollView {
                settingsPanel
                    .padding()
            }
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .environment(\.appFontScale, settings.fontScaleFactor)
        .font(AppFont.font(.body, scale: settings.fontScaleFactor))
    }

    private var settingsPanel: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text(L.t("common.settings", language: settings.language))
                    .scaledFont(.headline)
                    .fontWeight(.semibold)
                Spacer()
            }

            Divider()

            // Temperature Slider
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L.t("chat.settings.temperature", language: settings.language))
                        .scaledFont(.subheadline)
                    Spacer()
                    Text(String(format: "%.2f", settings.temperature))
                        .scaledFont(.subheadline)
                        .foregroundColor(.secondary)
                }
                Slider(value: $settingsStore.settings.temperature, in: AppSettings.temperatureRange, step: 0.05)
            }
            .disabled(!FoundationModelAvailability.check().isAvailable)
            .opacity(!FoundationModelAvailability.check().isAvailable ? 0.5 : 1.0)

            // Token Budget (Unified Input/Output Slider)
            TokenBudgetSliderView(
                settings: $settingsStore.settings,
                language: settings.language
            )

            // Context Sources (Offline, Wiki, Web — Wiki & Web can be active together; Web & Wiki settings always editable)
            if mode != .pdfTalkme {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L.t("chat.settings.searchSources", language: settings.language))
                        .scaledFont(.subheadline)
                        .fontWeight(.semibold)

                    SourceToggleButtons(settingsStore: settingsStore, expandHorizontally: true)

                    if settings.isOffline {
                        HStack(spacing: 4) {
                            Image(systemName: "wifi.slash")
                            Text(L.t("chat.settings.offlineMode", language: settings.language))
                        }
                        .scaledFont(.caption)
                        .foregroundStyle(.secondary)
                    }

                    // Web (DuckDuckGo) settings — always editable even when not activated
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L.t("chat.settings.maxDDG", language: settings.language))
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(settings.maxDuckDuckGoResults)")
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(settingsStore.settings.maxDuckDuckGoResults) },
                                set: {
                                    let clamped = min(max(Int($0.rounded()), AppSettings.maxDuckDuckGoResultsRange.lowerBound), AppSettings.maxDuckDuckGoResultsRange.upperBound)
                                    settingsStore.settings.maxDuckDuckGoResults = clamped
                                }
                            ),
                            in: Double(AppSettings.maxDuckDuckGoResultsRange.lowerBound)...Double(AppSettings.maxDuckDuckGoResultsRange.upperBound),
                            step: 1
                        )

                        if settings.isFastInternetSearchEnabled {
                            HStack(spacing: 5) {
                                Image(systemName: "bolt.fill")
                                Text(L.t("chat.settings.ddgFastMode", language: settings.language))
                                    .fontWeight(.medium)
                            }
                            .scaledFont(.caption)
                            .foregroundStyle(.orange)
                            .accessibilityElement(children: .combine)
                        }
                    }

                    Divider()

                    // Wiki (Wikipedia) settings — always editable even when not activated
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(L.t("chat.settings.wikiSource", language: settings.language))
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Picker("", selection: $settingsStore.settings.wikipediaSource) {
                                Text(L.t("chat.settings.wikiSource.online", language: settings.language))
                                    .tag(WikipediaSource.online)
                                Text(L.t("chat.settings.wikiSource.wikiFast", language: settings.language))
                                    .tag(WikipediaSource.wikiFast)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .frame(maxWidth: 200)
                        }

                        HStack {
                            Text(L.t("chat.settings.maxWiki", language: settings.language))
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(settings.maxWikipediaResults)")
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(settingsStore.settings.maxWikipediaResults) },
                                set: {
                                    let clamped = min(max(Int($0.rounded()), AppSettings.maxWikipediaResultsRange.lowerBound), AppSettings.maxWikipediaResultsRange.upperBound)
                                    settingsStore.settings.maxWikipediaResults = clamped
                                }
                            ),
                            in: Double(AppSettings.maxWikipediaResultsRange.lowerBound)...Double(AppSettings.maxWikipediaResultsRange.upperBound),
                            step: 1
                        )
                    }
                }
            }

            // Reader View and Summary Toggle
            if mode != .pdfTalkme {
                VStack(alignment: .leading, spacing: 4) {
                    let isModelAvailable = FoundationModelAvailability.check().isAvailable
                    Toggle(isOn: $settingsStore.settings.isReaderViewAndSummaryEnabled) {
                        Text(L.t("search.settings.readerViewAndSummaryToggle", language: settings.language))
                            .scaledFont(.subheadline)
                    }
                    .disabled(!isModelAvailable)
                    .opacity(!isModelAvailable ? 0.5 : 1.0)

                    if !isModelAvailable {
                        Text(FoundationModelAvailability.appleIntelligenceRequiredNotice(language: settings.language))
                            .scaledFont(.caption2)
                            .foregroundColor(.red)
                    }
                }
            }

            // App-wide Font Size Adjustment (-20% to +50%)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L.t("chat.settings.fontSize", language: settings.language))
                        .scaledFont(.subheadline)
                    Spacer()
                    if settings.fontSizeAdjustmentPercent != 0 {
                        Button(L.t("chat.settings.fontSizeReset", language: settings.language)) {
                            settingsStore.settings.fontSizeAdjustmentPercent = 0
                        }
                        .buttonStyle(.borderless)
                        .scaledFont(.caption)
                    }
                    Text(settings.formattedFontSizeAdjustment)
                        .scaledFont(.subheadline)
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                Slider(
                    value: Binding(
                        get: { Double(settingsStore.settings.fontSizeAdjustmentPercent) },
                        set: {
                            let snapped = Int(($0 / 5.0).rounded()) * 5
                            let clamped = min(
                                max(snapped, AppSettings.fontSizeAdjustmentPercentRange.lowerBound),
                                AppSettings.fontSizeAdjustmentPercentRange.upperBound
                            )
                            settingsStore.settings.fontSizeAdjustmentPercent = clamped
                        }
                    ),
                    in: Double(AppSettings.fontSizeAdjustmentPercentRange.lowerBound)...Double(AppSettings.fontSizeAdjustmentPercentRange.upperBound),
                    step: 5
                )
            }

            // Model Language
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(L.t("chat.settings.modelLanguage", language: settings.language))
                        .scaledFont(.subheadline)
                    Spacer()
                    Text(settings.language.rawValue)
                        .scaledFont(.subheadline)
                        .foregroundColor(.secondary)
                }
                Picker("Language", selection: $settingsStore.settings.language) {
                    ForEach(ModelLanguage.allCases, id: \.self) { lang in
                        Text(lang.rawValue).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .padding()
        .glassCard(cornerRadius: 16)
    }
}
