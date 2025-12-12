import SwiftUI

extension Font {
    // Fonts personnalisées Bulle! - Space Grotesk

    // Regular
    static func spaceGrotesk(_ size: CGFloat) -> Font {
        return .custom("SpaceGrotesk-Regular", size: size)
    }

    // Semi-Bold
    static func spaceGroteskSemiBold(_ size: CGFloat) -> Font {
        return .custom("SpaceGrotesk-SemiBold", size: size)
    }

    // Bold
    static func spaceGroteskBold(_ size: CGFloat) -> Font {
        return .custom("SpaceGrotesk-Bold", size: size)
    }

    // Tailles prédéfinies pour une utilisation cohérente

    // Titres
    static var bubbleLargeTitle: Font {
        return .spaceGroteskSemiBold(34)
    }

    static var bubbleTitle: Font {
        return .spaceGroteskSemiBold(28)
    }

    static var bubbleTitle2: Font {
        return .spaceGroteskSemiBold(22)
    }

    static var bubbleTitle3: Font {
        return .spaceGroteskSemiBold(20)
    }

    // Corps de texte
    static var bubbleHeadline: Font {
        return .spaceGroteskSemiBold(17)
    }

    static var bubbleBody: Font {
        return .spaceGrotesk(17)
    }

    static var bubbleCallout: Font {
        return .spaceGrotesk(16)
    }

    static var bubbleSubheadline: Font {
        return .spaceGrotesk(15)
    }

    static var bubbleFootnote: Font {
        return .spaceGrotesk(13)
    }

    static var bubbleCaption: Font {
        return .spaceGrotesk(12)
    }

    static var bubbleCaption2: Font {
        return .spaceGrotesk(11)
    }
}
