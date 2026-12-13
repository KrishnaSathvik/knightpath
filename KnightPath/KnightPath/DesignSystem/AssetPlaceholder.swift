import SwiftUI
import UIKit

/// Renders a named image asset when present; otherwise a clearly marked SF Symbol placeholder.
struct AssetPlaceholder: View {
    let assetName: String
    let systemIcon: String
    let size: CGFloat
    
    init(_ assetName: String, systemIcon: String, size: CGFloat = 48) {
        self.assetName = assetName
        self.systemIcon = systemIcon
        self.size = size
    }
    
    var body: some View {
        if UIImage(named: assetName) != nil {
            Image(assetName)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: max(6, size * 0.15))
                    .fill(KPColor.Brand.primary.opacity(0.12))
                    .frame(width: size, height: size)
                
                Image(systemName: systemIcon)
                    .font(.system(size: size * 0.45))
                    .foregroundColor(KPColor.Brand.primary)
            }
            .overlay(alignment: .bottom) {
                if size >= 48 {
                    Text(assetName)
                        .font(.system(size: 8, design: .rounded))
                        .foregroundColor(KPColor.Text.secondary)
                        .lineLimit(1)
                        .padding(.bottom, 2)
                }
            }
            .accessibilityLabel(assetName)
        }
    }
}

#Preview {
    HStack {
        AssetPlaceholder("piece-w-knight", systemIcon: "star.fill", size: 64)
        AssetPlaceholder("missing-asset", systemIcon: "questionmark", size: 64)
    }
}
