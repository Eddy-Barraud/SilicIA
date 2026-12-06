//
//  SourceToggleButtons.swift
//  SilicIA
//
//  Context source selector with three independent buttons:
//  Offline, Wiki, and Web.
//  Wiki and Web can be active at the same time; tapping Offline disables both.
//  Each button turns colored when active and exposes a large clickable hit area.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Context source selector displaying three independent buttons:
/// `Offline` (disables both Wiki and Web), `Wiki` (Wikipedia / wiki_fast retrieval),
/// and `Web` (live web search via DuckDuckGo).
///
/// `Wiki` and `Web` can be active simultaneously; tapping `Offline` disables both.
/// Each active button highlights in a distinct semantic color, and the full padded
/// button area is clickable for accessibility.
struct SourceToggleButtons: View {
    /// Observable settings store binding controlling active context selection.
    @Bindable var settingsStore: AppSettingsStore = .shared

    /// When true, buttons expand equally to fill available horizontal width (e.g. in Settings).
    var expandHorizontally: Bool = false

    #if canImport(UIKit)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private var isCompact: Bool {
        UIDevice.current.userInterfaceIdiom == .phone || horizontalSizeClass == .compact
    }
    #else
    private var isCompact: Bool { false }
    #endif

    private let buttonCornerRadius: CGFloat = 10

    var body: some View {
        HStack(spacing: isCompact ? 5 : 8) {
            ForEach(ContextSourceKind.allCases) { source in
                let isSelected = settingsStore.settings.isSourceActive(source)
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        settingsStore.settings.toggleSource(source)
                    }
                } label: {
                    buttonLabel(for: source, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .contentShape(RoundedRectangle(cornerRadius: buttonCornerRadius, style: .continuous))
                .help(source.displayName)
                .accessibilityLabel(source.displayName)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private func activeColor(for source: ContextSourceKind) -> Color {
        switch source {
        case .offline: return .orange
        case .wiki: return .purple
        case .web: return .blue
        }
    }

    @ViewBuilder
    private func buttonLabel(for source: ContextSourceKind, isSelected: Bool) -> some View {
        let tint = activeColor(for: source)
        let shape = RoundedRectangle(cornerRadius: buttonCornerRadius, style: .continuous)

        Group {
            if isCompact {
                VStack(spacing: 2) {
                    Image(systemName: source.systemImage)
                        .scaledFont(.caption)
                    Text(source.displayName)
                        .scaledFont(.caption2)
                        .fontWeight(isSelected ? .semibold : .medium)
                        .lineLimit(1)
                }
                .foregroundStyle(isSelected ? Color.white : Color.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(minWidth: 54, maxWidth: expandHorizontally ? .infinity : nil, minHeight: 44)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: source.systemImage)
                        .scaledFont(.subheadline)
                    Text(source.displayName)
                        .scaledFont(.subheadline)
                        .fontWeight(isSelected ? .semibold : .medium)
                }
                .foregroundStyle(isSelected ? Color.white : Color.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(minWidth: 72, maxWidth: expandHorizontally ? .infinity : nil, minHeight: 38)
            }
        }
        .background {
            if isSelected {
                shape
                    .fill(tint)
                    .shadow(color: tint.opacity(0.25), radius: 2, x: 0, y: 1)
            } else {
                shape
                    .fill(Color.primary.opacity(0.06))
                    .overlay(
                        shape.stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
                    )
            }
        }
        .contentShape(shape)
    }
}
