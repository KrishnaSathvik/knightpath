import SwiftUI

/// Version and the thanks the app owes, behind the gear on Profile.
struct AboutSheet: View {
    var body: some View {
        ScrollView {
            VStack(spacing: KPSpacing.md) {
                AssetPlaceholder("logo-shield", systemIcon: "shield.fill", height: 84)
                VStack(spacing: 2) {
                    Text("KnightPath").kpText(.wordmark).accessibilityAddTraits(.isHeader)
                    Text("Version \(version)").kpText(.caption, KPColor.Text.secondary)
                }
                credit("Puzzles", "From the Lichess puzzle database, free for everyone under CC0.")
                credit("Chess rules", "Checked by ChessKit.\n\n" + Self.chessKitLicense)
            }
            .padding(KPSpacing.lg)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func credit(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).kpText(.label, KPColor.Brand.dark)
            Text(text).kpText(.caption, KPColor.Text.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(KPSpacing.sm)
        .kpCard(KPColor.Background.soft)
        .accessibilityElement(children: .combine)
    }

    /// The MIT license asks for its text to travel with the app.
    private static let chessKitLicense = """
    MIT License

    Copyright (c) 2023 ChessKit (https://github.com/chesskit-app)

    Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
    """
}
