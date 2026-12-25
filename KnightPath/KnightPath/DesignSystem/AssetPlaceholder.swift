import SwiftUI
import UIKit

/// Draws a picture from the asset catalog, or a plain symbol while the picture doesn't exist yet.
/// Swap art by replacing the file behind the name; no code changes.
struct AssetPlaceholder: View {
    private let name: String
    private let systemIcon: String
    private let width: CGFloat?
    private let height: CGFloat?

    init(_ name: String, systemIcon: String, size: CGFloat) {
        self.init(name, systemIcon: systemIcon, width: size, height: size)
    }

    init(_ name: String, systemIcon: String, width: CGFloat? = nil, height: CGFloat? = nil) {
        self.name = name
        self.systemIcon = systemIcon
        self.width = width
        self.height = height
    }

    var body: some View {
        picture
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }

    private var picture: Image {
        UIImage(named: name) == nil ? Image(systemName: systemIcon) : Image(name)
    }
}
