import Foundation
import UIKit
import SGSimpleSettings

/// Moonlight: black bubbles with a thin white outline and a soft white glow, on top of whichever theme is selected.
func noirTheme(_ theme: PresentationTheme) -> PresentationTheme {
    guard SGSimpleSettings.shared.noirGlow else {
        return theme
    }
    let intensity = CGFloat(max(0, min(100, SGSimpleSettings.shared.noirGlowIntensity))) / 100.0
    // Black bubbles need the light text colors of a dark theme, also when the selected theme is a light one.
    let base = makeDefaultDarkPresentationTheme(extendingThemeReference: nil, preview: false).chat.message.incoming
    let colors = base.bubble.withWallpaper
    let components = PresentationThemeBubbleColorComponents(
        fill: [UIColor(rgb: 0x000000)],
        highlightedFill: UIColor(rgb: 0x2a2a2a),
        stroke: UIColor(rgb: 0xffffff, alpha: 0.35 + 0.5 * intensity),
        shadow: PresentationThemeBubbleShadow(color: UIColor(rgb: 0xffffff, alpha: 0.85 * intensity), radius: 8.0, verticalOffset: 0.0),
        reactionInactiveBackground: colors.reactionInactiveBackground,
        reactionInactiveForeground: colors.reactionInactiveForeground,
        reactionActiveBackground: colors.reactionActiveBackground,
        reactionActiveForeground: colors.reactionActiveForeground,
        reactionStarsInactiveBackground: colors.reactionStarsInactiveBackground,
        reactionStarsInactiveForeground: colors.reactionStarsInactiveForeground,
        reactionStarsActiveBackground: colors.reactionStarsActiveBackground,
        reactionStarsActiveForeground: colors.reactionStarsActiveForeground,
        reactionInactiveMediaPlaceholder: colors.reactionInactiveMediaPlaceholder,
        reactionActiveMediaPlaceholder: colors.reactionActiveMediaPlaceholder
    )
    let bubble = PresentationThemeBubbleColor(withWallpaper: components, withoutWallpaper: components)
    let side = base.withUpdated(bubble: bubble)
    let message = theme.chat.message.withUpdated(incoming: side, outgoing: side, outgoingCheckColor: UIColor(rgb: 0xffffff))
    return theme.withUpdated(chat: theme.chat.withUpdated(message: message))
}
