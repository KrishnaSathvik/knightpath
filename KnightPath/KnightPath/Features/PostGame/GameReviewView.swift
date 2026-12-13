import SwiftUI
import ChessKit

struct MoveReviewItem: Identifiable, Hashable {
    let id = UUID()
    let plyIndex: Int
    let sanLabel: String
    let classification: String
    let centipawnLoss: Int
    let fenBefore: String?
}

struct GameReviewView: View {
    let startingFen: String
    let moves: [MoveReviewItem]
    let highlightPly: Int?
    let onClose: () -> Void
    
    @State private var cursor: Int
    
    init(startingFen: String = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
         moves: [MoveReviewItem],
         highlightPly: Int? = nil,
         onClose: @escaping () -> Void) {
        self.startingFen = startingFen
        self.moves = moves
        self.highlightPly = highlightPly
        self.onClose = onClose
        _cursor = State(initialValue: highlightPly ?? max(0, moves.count - 1))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: KPSpacing.md) {
                if moves.isEmpty {
                    Text("No move analysis available for this game.")
                        .font(KPFont.body())
                        .foregroundColor(KPColor.Text.secondary)
                        .padding()
                } else {
                    reviewBoard
                    scrubber
                    moveList
                }
            }
            .padding()
            .background(KPColor.Background.soft)
            .navigationTitle("Game Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", action: onClose)
                        .foregroundColor(KPColor.Brand.primary)
                }
            }
        }
    }
    
    private var reviewBoard: some View {
        let fen = fenAt(cursor: cursor)
        return ReviewBoardSnapshot(fen: fen)
            .padding(.horizontal, KPSpacing.sm)
    }
    
    private var scrubber: some View {
        VStack(spacing: KPSpacing.sm) {
            HStack {
                Button {
                    cursor = max(0, cursor - 1)
                    HapticsService.shared.tick()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: 44, height: 44)
                }
                .disabled(cursor <= 0)
                
                Spacer()
                
                Text(moves.indices.contains(cursor) ? moves[cursor].sanLabel : "Start")
                    .font(KPFont.bodyLarge())
                    .fontWeight(.semibold)
                    .foregroundColor(KPColor.Text.primary)
                
                Spacer()
                
                Button {
                    cursor = min(moves.count - 1, cursor + 1)
                    HapticsService.shared.tick()
                } label: {
                    Image(systemName: "chevron.right")
                        .frame(width: 44, height: 44)
                }
                .disabled(cursor >= moves.count - 1)
            }
            
            if !moves.isEmpty {
                Slider(
                    value: Binding(
                        get: { Double(cursor) },
                        set: { cursor = Int($0.rounded()) }
                    ),
                    in: 0...Double(max(0, moves.count - 1)),
                    step: 1
                )
                .tint(KPColor.Brand.primary)
            }
        }
    }
    
    private var moveList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: KPSpacing.xs) {
                    ForEach(Array(moves.enumerated()), id: \.element.id) { index, item in
                        Button {
                            cursor = index
                        } label: {
                            HStack {
                                Text("\(item.plyIndex).")
                                    .font(KPFont.captionLarge())
                                    .foregroundColor(KPColor.Text.secondary)
                                    .frame(width: 28, alignment: .leading)
                                
                                Text(item.sanLabel)
                                    .font(KPFont.body())
                                    .foregroundColor(KPColor.Text.primary)
                                
                                Spacer()
                                
                                Text(item.classification)
                                    .font(KPFont.captionSmall())
                                    .foregroundColor(classificationColor(item.classification))
                                
                                if item.centipawnLoss > 0 {
                                    Text("−\(item.centipawnLoss)")
                                        .font(KPFont.captionSmall())
                                        .foregroundColor(KPColor.Text.secondary)
                                }
                            }
                            .padding(KPSpacing.sm)
                            .background(
                                RoundedRectangle(cornerRadius: KPRadius.sm)
                                    .fill(index == cursor ? KPColor.Brand.primary.opacity(0.12) : Color.clear)
                            )
                        }
                        .buttonStyle(.plain)
                        .id(index)
                    }
                }
            }
            .onChange(of: cursor) { _, newValue in
                withAnimation {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }
    
    private func fenAt(cursor: Int) -> String {
        guard moves.indices.contains(cursor), let fen = moves[cursor].fenBefore else {
            return startingFen
        }
        return fen
    }
    
    private func classificationColor(_ value: String) -> Color {
        switch value.lowercased() {
        case "blunder": return KPColor.danger
        case "mistake": return KPColor.streak
        case "inaccuracy": return KPColor.Accent.gold
        case "brilliant", "great", "good": return KPColor.success
        default: return KPColor.Text.secondary
        }
    }
}

struct ReviewBoardSnapshot: View {
    let fen: String
    
    var body: some View {
        // Lightweight read-only board using a throwaway view model
        BoardView(viewModel: GameViewModel(fen: fen))
            .allowsHitTesting(false)
            .aspectRatio(1, contentMode: .fit)
    }
}

#Preview {
    GameReviewView(
        moves: [
            MoveReviewItem(plyIndex: 1, sanLabel: "e2e4", classification: "good", centipawnLoss: 5, fenBefore: nil),
            MoveReviewItem(plyIndex: 2, sanLabel: "e7e5", classification: "good", centipawnLoss: 8, fenBefore: nil),
            MoveReviewItem(plyIndex: 3, sanLabel: "d2d4", classification: "inaccuracy", centipawnLoss: 60, fenBefore: nil)
        ],
        highlightPly: 2,
        onClose: {}
    )
}
