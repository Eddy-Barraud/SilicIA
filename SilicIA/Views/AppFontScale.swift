//
//  AppFontScale.swift
//  SilicIA
//
//  Centralized cross-platform font scaling driven by `AppSettings.fontSizeAdjustmentPercent`
//  (-20% to +50%, multiplier 0.80...1.50) via SwiftUI Environment.
//

import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

private struct AppFontScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1.0
}

extension EnvironmentValues {
    /// Multiplier applied to all text styles across the app (`0.80...1.50`).
    var appFontScale: CGFloat {
        get { self[AppFontScaleKey.self] }
        set { self[AppFontScaleKey.self] = newValue }
    }
}

/// Computes scaled `Font` values for standard `Font.TextStyle`s and fixed point sizes
/// on both macOS and iOS (respecting iOS Dynamic Type while applying the user's percentage scale).
enum AppFont {
    static func basePointSize(for style: Font.TextStyle) -> CGFloat {
        #if os(macOS)
        return NSFont.preferredFont(forTextStyle: nsTextStyle(for: style)).pointSize
        #elseif canImport(UIKit)
        return UIFont.preferredFont(forTextStyle: uiTextStyle(for: style)).pointSize
        #else
        switch style {
        case .largeTitle: return 26
        case .title: return 22
        case .title2: return 17
        case .title3: return 15
        case .headline: return 13
        case .subheadline: return 11
        case .body: return 13
        case .callout: return 12
        case .footnote: return 10
        case .caption: return 10
        case .caption2: return 10
        @unknown default: return 13
        }
        #endif
    }

    static func font(
        _ style: Font.TextStyle,
        scale: CGFloat,
        weight: Font.Weight? = nil,
        design: Font.Design = .default
    ) -> Font {
        let resolvedWeight = weight ?? (style == .headline ? .semibold : nil)
        return Font.system(size: max(6, basePointSize(for: style) * scale), weight: resolvedWeight, design: design)
    }

    static func fixed(
        size: CGFloat,
        scale: CGFloat,
        weight: Font.Weight? = nil,
        design: Font.Design = .default
    ) -> Font {
        Font.system(size: max(6, size * scale), weight: weight, design: design)
    }

    #if os(macOS)
    private static func nsTextStyle(for style: Font.TextStyle) -> NSFont.TextStyle {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .body: return .body
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        @unknown default: return .body
        }
    }
    #elseif canImport(UIKit)
    private static func uiTextStyle(for style: Font.TextStyle) -> UIFont.TextStyle {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .body: return .body
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        @unknown default: return .body
        }
    }
    #endif
}

private struct ScaledTextStyleModifier: ViewModifier {
    @Environment(\.appFontScale) private var appFontScale
    let style: Font.TextStyle
    let weight: Font.Weight?
    let design: Font.Design

    func body(content: Content) -> some View {
        content.font(AppFont.font(style, scale: appFontScale, weight: weight, design: design))
    }
}

private struct ScaledFixedFontModifier: ViewModifier {
    @Environment(\.appFontScale) private var appFontScale
    let size: CGFloat
    let weight: Font.Weight?
    let design: Font.Design

    func body(content: Content) -> some View {
        content.font(AppFont.fixed(size: size, scale: appFontScale, weight: weight, design: design))
    }
}

extension View {
    /// Applies a semantic `Font.TextStyle` scaled by the environment's `appFontScale`.
    func scaledFont(
        _ style: Font.TextStyle,
        weight: Font.Weight? = nil,
        design: Font.Design = .default
    ) -> some View {
        modifier(ScaledTextStyleModifier(style: style, weight: weight, design: design))
    }

    /// Applies an explicit point size scaled by the environment's `appFontScale`.
    func scaledSystemFont(
        size: CGFloat,
        weight: Font.Weight? = nil,
        design: Font.Design = .default
    ) -> some View {
        modifier(ScaledFixedFontModifier(size: size, weight: weight, design: design))
    }
}
