import Foundation
import ChessKit
import ChessKitEngine

/// UCI engine actor backed by ChessKitEngine's Stockfish binary.
actor StockfishEngine {
    private var engine: Engine?
    private var isReady = false
    
    init() {}
    
    func start() async throws {
        if isReady { return }
        
        let engine = Engine(type: .stockfish)
        self.engine = engine
        
        await engine.start(multipv: 3)
        
        // Wait briefly for readyok / initial setup
        if let stream = await engine.responseStream {
            let deadline = Date().addingTimeInterval(3)
            for await response in stream {
                if response == .readyok || Date() > deadline {
                    break
                }
                if case .uciok = response {
                    await engine.send(command: .isready)
                }
            }
        }
        
        isReady = true
    }
    
    func stop() async {
        await engine?.stop()
        engine = nil
        isReady = false
    }
    
    func newGame() async throws {
        guard let engine, isReady else { throw EngineError.notRunning }
        await engine.send(command: .ucinewgame)
        await engine.send(command: .isready)
    }
    
    func analyze(
        position: Position,
        multiPV: Int = 1,
        depth: Int = 15,
        moveTime: Int = 1000
    ) async throws -> [UCICandidate] {
        guard let engine, isReady else {
            return legalMoveFallback(position: position, multiPV: multiPV)
        }
        
        await engine.send(command: .setoption(id: "MultiPV", value: "\(multiPV)"))
        await engine.send(command: .position(.fen(position.fen)))
        
        let timeout = TimeInterval(moveTime) * 3.0 / 1000.0
        
        do {
            return try await withTimeout(seconds: timeout) {
                await engine.send(command: .go(depth: depth, movetime: moveTime))
                
                var candidates: [UCICandidate] = []
                guard let stream = await engine.responseStream else {
                    return self.legalMoveFallback(position: position, multiPV: multiPV)
                }
                
                for await response in stream {
                    switch response {
                    case .info(let info):
                        if let parsed = self.parseInfo(info) {
                            if let idx = candidates.firstIndex(where: { $0.multiPVIndex == parsed.multiPVIndex }) {
                                candidates[idx] = parsed
                            } else {
                                candidates.append(parsed)
                            }
                        }
                    case .bestmove:
                        if candidates.isEmpty {
                            return self.legalMoveFallback(position: position, multiPV: multiPV)
                        }
                        return candidates.sorted { $0.multiPVIndex < $1.multiPVIndex }
                    default:
                        continue
                    }
                }
                
                if candidates.isEmpty {
                    return self.legalMoveFallback(position: position, multiPV: multiPV)
                }
                return candidates.sorted { $0.multiPVIndex < $1.multiPVIndex }
            }
        } catch {
            await engine.send(command: .stop)
            let fallback = legalMoveFallback(position: position, multiPV: multiPV)
            if fallback.isEmpty { throw EngineError.timeout }
            return fallback
        }
    }
    
    func getBestMove(
        position: Position,
        skillLevel: Int = 20,
        moveTime: Int = 1000
    ) async throws -> Move? {
        await engine?.send(command: .setoption(id: "Skill Level", value: "\(skillLevel)"))
        let candidates = try await analyze(position: position, multiPV: 1, moveTime: moveTime)
        guard let best = candidates.first,
              let from = Square.fromUCI(best.from),
              let to = Square.fromUCI(best.to) else { return nil }
        
        var board = Board(position: position)
        return board.move(pieceAt: from, to: to)
    }
    
    private func parseInfo(_ info: EngineResponse.Info) -> UCICandidate? {
        guard let pv = info.pv, let first = pv.first, first.count >= 4 else { return nil }
        
        let from = String(first.prefix(2))
        let to = String(first.dropFirst(2).prefix(2))
        
        var centipawns = 0
        if let score = info.score {
            if let mate = score.mate {
                centipawns = mate > 0 ? 10_000 : -10_000
            } else if let cp = score.cp {
                centipawns = Int(cp)
            }
        }
        
        return UCICandidate(
            multiPVIndex: info.multipv ?? 1,
            from: from,
            to: to,
            centipawns: centipawns,
            depth: info.depth ?? 0
        )
    }
    
    private func legalMoveFallback(position: Position, multiPV: Int) -> [UCICandidate] {
        let board = Board(position: position)
        let side = position.sideToMove
        var pairs: [(from: Square, to: Square)] = []
        for square in Square.allCases {
            guard let piece = position.piece(at: square), piece.color == side else { continue }
            for end in board.legalMoves(forPieceAt: square) {
                pairs.append((square, end))
            }
        }
        return Array(pairs.prefix(max(1, multiPV))).enumerated().map { index, pair in
            UCICandidate(
                multiPVIndex: index + 1,
                from: pair.from.notation,
                to: pair.to.notation,
                centipawns: 0,
                depth: 0
            )
        }
    }
    
    private func withTimeout<T: Sendable>(
        seconds: TimeInterval,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            group.addTask {
                try await Task.sleep(for: .seconds(seconds))
                throw EngineError.timeout
            }
            guard let result = try await group.next() else {
                throw EngineError.timeout
            }
            group.cancelAll()
            return result
        }
    }
}
