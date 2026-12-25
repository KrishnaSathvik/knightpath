/// Runs searches off the main thread, one at a time.
public actor MoveEngine {
    private let searcher = Searcher()

    public init() {}

    /// The best `count` moves for a position, strongest first. Empty for a finished game or an unreadable FEN.
    public func analyze(fen: String, count: Int = 1, limits: SearchLimits, earlier: [String] = []) -> [EngineLine] {
        guard let position = ChessPosition(fen: fen) else { return [] }
        return searcher.search(position, count: count, limits: limits, earlier: earlier.compactMap(ChessPosition.init(fen:)))
    }
}
