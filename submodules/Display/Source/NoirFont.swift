import Foundation
import UIKit
import CoreText
import SGSimpleSettings

/// The app-wide font chosen in the NoirGram settings. Read once: a change applies after a restart.
public enum NoirFont {
    public static let systemId = ""
    public static let customId = "custom"

    /// Ids starting with "." are designs of the system font, the others are font families built into iOS.
    public static let builtinIds: [String] = [
        ".rounded", ".serif", ".monospaced",
        "Helvetica Neue", "Avenir Next", "Georgia", "Verdana", "Trebuchet MS"
    ]

    private enum Selection {
        case design(UIFontDescriptor.SystemDesign)
        case family(String)
    }

    private static let selection: Selection? = {
        let id = SGSimpleSettings.shared.noirFont
        switch id {
        case NoirFont.systemId:
            return nil
        case ".rounded":
            return .design(.rounded)
        case ".serif":
            return .design(.serif)
        case ".monospaced":
            return .design(.monospaced)
        case NoirFont.customId:
            let url = NoirFiles.font
            guard let family = NoirFont.familyName(url: url) else {
                return nil
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            return .family(family)
        default:
            return UIFont.familyNames.contains(id) ? .family(id) : nil
        }
    }()

    /// The family of the first font in a file, or nil when the file is not a font.
    public static func familyName(url: URL) -> String? {
        guard let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor], let descriptor = descriptors.first else {
            return nil
        }
        return CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute) as? String
    }

    static func font(size: CGFloat, weight: UIFont.Weight, italic: Bool = false, monospacedNumbers: Bool = false) -> UIFont? {
        guard let selection = self.selection else {
            return nil
        }
        var descriptor: UIFontDescriptor
        switch selection {
        case let .design(design):
            let system = UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor
            descriptor = system.withDesign(design) ?? system
            if italic {
                descriptor = descriptor.withSymbolicTraits(descriptor.symbolicTraits.union(.traitItalic)) ?? descriptor
            }
        case let .family(family):
            var traits: [UIFontDescriptor.TraitKey: Any] = [.weight: weight.rawValue]
            if italic {
                traits[.symbolic] = UIFontDescriptor.SymbolicTraits.traitItalic.rawValue
            }
            descriptor = UIFontDescriptor(fontAttributes: [.family: family, .traits: traits])
        }
        if monospacedNumbers {
            descriptor = descriptor.addingAttributes([.featureSettings: [[
                UIFontDescriptor.FeatureKey.type.rawValue: kNumberSpacingType,
                UIFontDescriptor.FeatureKey.selector.rawValue: kMonospacedNumbersSelector
            ]]])
        }
        return UIFont(descriptor: descriptor, size: size)
    }
}
