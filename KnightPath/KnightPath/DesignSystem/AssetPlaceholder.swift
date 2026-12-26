import SwiftUI
import UIKit

/// Draws a picture from the asset catalog, or a plain symbol while the picture doesn't exist yet.
/// Swap art by replacing the file behind the name; no code changes.
struct AssetPlaceholder: View {
    private let name: String
    private let systemIcon: String
    private let width: CGFloat?
    private let height: CGFloat?
    private let isStencil: Bool
    private let alignment: Alignment

    /// `isStencil` keeps only the outline and fills it with the surrounding style.
    init(_ name: String, systemIcon: String, size: CGFloat, isStencil: Bool = false) {
        self.init(name, systemIcon: systemIcon, width: size, height: size, isStencil: isStencil)
    }

    init(_ name: String, systemIcon: String, width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center, isStencil: Bool = false) {
        self.name = name
        self.systemIcon = systemIcon
        self.width = width
        self.height = height
        self.isStencil = isStencil
        self.alignment = alignment
    }

    var body: some View {
        picture
            .renderingMode(isStencil ? .template : nil)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: width, height: height, alignment: alignment)
            .accessibilityHidden(true)
    }

    private var picture: Image {
        UIImage(named: name) == nil ? Image(systemName: systemIcon) : Image(name)
    }
}
