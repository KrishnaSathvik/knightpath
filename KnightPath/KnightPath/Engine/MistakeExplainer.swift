import KnightEngine

/// What went wrong with a move: what it did, what the rival could do about it, and what would have been better.
struct MistakeExplanation: Equatable {
    enum Kind: String { case missedMate, allowedMate, stalemate, guardLeft, intoDanger, threatIgnored, lineOpened, leftOpen, fork, mateComing, lineLoses, missedWin, fallback }

    let kind: Kind
    let problem: String
    var consequence: String?
    let better: String

    var text: String { [problem, consequence, better].compactMap { $0 }.joined(separator: " ") }
}

/// Reads the reason off the board, and off the lines the engine worked out during the game. Whatever can't be checked isn't said.
enum MistakeExplainer {
    /// Nil for moves that gave nothing much away.
    static func explain(_ review: MoveReview, rival: String) -> MistakeExplanation? {
        guard ![.best, .good].contains(review.verdict), let before = ChessPosition(fen: review.fenBefore),
              let move = before.legalMove(uci: review.uci), let after = before.playing(move),
              let best = before.legalMove(uci: review.bestUCI) else { return nil }
        return Case(review: review, rival: rival, before: before, move: move, after: after, best: best).explanation
    }

    private struct Case {
        let review: MoveReview
        let rival: String
        let before: ChessPosition
        let move: ChessMove
        let after: ChessPosition
        let best: ChessMove

        private var me: Side { before.side }
        private var reply: ChessMove? { review.reply?.first.flatMap { after.legalMove(uci: $0) } }
        private var afterBest: ChessPosition { before.playing(best) ?? before }
        private var bestWords: String { BoardFacts.sentence(BoardFacts.words(best)) }

        var explanation: MistakeExplanation {
            missedMate ?? stalemate ?? allowedMate ?? lostPiece ?? fork ?? mateComing ?? lineLoses ?? missedWin ?? fallback
        }

        // MARK: - The king

        private func mate(in position: ChessPosition) -> ChessMove? { position.legalMoves().first { position.playing($0)?.isCheckmate == true } }

        private var missedMate: MistakeExplanation? {
            guard afterBest.isCheckmate else { return nil }
            return .init(kind: .missedMate, problem: "You could have won on the spot.", better: "\(bestWords) was checkmate.")
        }

        private var stalemate: MistakeExplanation? {
            guard after.isStalemate else { return nil }
            return .init(kind: .stalemate, problem: "This left \(rival) with no move to make, but not in check.",
                         consequence: "That's stalemate, so the game is a draw.", better: "\(bestWords) would have kept the game going.")
        }

        private var allowedMate: MistakeExplanation? {
            let first = reply.flatMap { after.playing($0)?.isCheckmate == true ? $0 : nil }
            guard let mating = first ?? mate(in: after) else { return nil }
            let wasThere = ExchangeMath.passed(before).flatMap { mate(in: $0) } != nil
            return .init(kind: .allowedMate, problem: wasThere ? "\(rival) was already threatening checkmate, and this move didn't stop it." : "This move allowed checkmate.",
                         consequence: "\(rival) could play \(BoardFacts.words(mating)), and your king has no way out.",
                         better: mate(in: afterBest) == nil ? "\(bestWords) would have prevented it." : "\(bestWords) was stronger.")
        }

        private var mateComing: MistakeExplanation? {
            guard let line = review.reply, let reply else { return nil }
            let played = BoardFacts.play(line, from: after)
            guard played.end.isCheckmate, played.end.side == me else { return nil }
            return .init(kind: .mateComing, problem: "This move left your king in serious trouble.",
                         consequence: "Starting with \(BoardFacts.words(reply)), \(rival) could reach checkmate in \((played.moves.count + 1) / 2) moves.",
                         better: "\(bestWords) was stronger.")
        }

        // MARK: - A piece lost

        /// The capture that punishes the move. Without the engine's reply, the best one on the board.
        private var punishment: (move: ChessMove, gain: Int)? {
            let paid = (move.captured?.points ?? 0) + (move.promotion.map { $0.points - Kind.pawn.points } ?? 0)
            if let reply {
                let gain = reply.isCapture ? ExchangeMath.gain(of: reply, in: after) : 0
                return gain > paid ? (reply, gain) : nil
            }
            return ExchangeMath.winning(in: after).first { $0.gain >= paid + 2 }
        }

        private var lostPiece: MistakeExplanation? {
            guard let (taking, _) = punishment, let target = taking.captured, !taking.isEnPassant else { return nil }
            let square = taking.to, name = "your \(target.spokenName) on \(ChessPosition.name(square))", mover = "your \(move.kind.spokenName)"
            let kind: MistakeExplanation.Kind, problem: String
            let guardsBefore = before.attackerSquares(of: square, by: me), guardsAfter = after.attackerSquares(of: square, by: me)
            let attackedBefore = before.attackerSquares(of: square, by: me.other).contains(taking.from)
            if square == move.to {
                kind = .intoDanger
                problem = move.captured.map { "You took a \($0.spokenName), but the \(target.spokenName) you took it with can be taken." }
                    ?? "You moved \(mover) to \(ChessPosition.name(square)), where it can be taken."
            } else if ExchangeMath.passed(before).map({ now in ExchangeMath.winning(in: now).contains { $0.move.to == square } }) == true {
                kind = .threatIgnored
                problem = "\(BoardFacts.sentence(name)) was already under attack, and this move left it there."
            } else if guardsBefore.contains(move.from), !guardsAfter.contains(move.to) {
                kind = .guardLeft
                problem = "Moving \(mover) left \(name) \(guardsAfter.isEmpty ? "without a guard" : "with one guard fewer")."
            } else if !attackedBefore, after.attackerSquares(of: square, by: me.other).contains(taking.from) {
                kind = .lineOpened
                problem = "Moving \(mover) opened the line to \(name)."
            } else {
                kind = .leftOpen
                problem = "After this move, \(name) can be taken."
            }
            let answers = after.playing(taking)?.legalMoves().contains { $0.to == square && $0.isCapture } ?? false
            let bare = square == move.to && !answers
            let tail = answers ? ", and taking back wouldn't make up for it." : bare ? ", and nothing of yours could take back." : "."
            return .init(kind: kind, problem: problem, consequence: "\(rival) could take it with the \(taking.kind.spokenName)\(tail)",
                         better: rescue(of: target, on: square, from: taking))
        }

        /// How the better move would have kept the piece, if that's what it does.
        private func rescue(of target: Kind, on square: Int, from taking: ChessMove) -> String {
            let threats = ExchangeMath.winning(in: afterBest)
            func isSafe(_ spot: Int) -> Bool { !threats.contains { $0.move.to == spot } }
            // Where the piece stood before this move.
            let home = square == move.to ? move.from : square
            if best.from == home {
                guard isSafe(best.to), !best.isCastle, best.promotion == nil else { return "\(bestWords) was stronger." }
                if best.isCapture { return "\(bestWords) was stronger, and safe." }
                return square == move.to ? "Your \(target.spokenName) would have been safe on \(ChessPosition.name(best.to))."
                    : "Moving your \(target.spokenName) to \(ChessPosition.name(best.to)) would have kept it safe."
            }
            if best.to == taking.from, isSafe(home) {
                return "Taking that \(taking.kind.spokenName) with your \(best.kind.spokenName) would have ended the danger."
            }
            guard isSafe(home) else { return "\(bestWords) was stronger." }
            let guarded = afterBest.attackerSquares(of: home, by: me).contains(best.to) && !before.attackerSquares(of: home, by: me).contains(best.from)
            if guarded { return "\(bestWords) would have guarded your \(target.spokenName)." }
            return threats.isEmpty ? "\(bestWords) would have kept your pieces safe." : "\(bestWords) was stronger."
        }

        // MARK: - What comes next

        private var fork: MistakeExplanation? {
            guard let reply else { return nil }
            let targets = BoardFacts.doubleAttack(by: reply, in: after)
            guard targets.count > 1 else { return nil }
            let names = targets.prefix(3).map { $0.kind == .king ? "your king" : "your \($0.kind.spokenName) on \(ChessPosition.name($0.square))" }
            let isPrevented = afterBest.legalMove(uci: reply.uci).map { BoardFacts.doubleAttack(by: $0, in: afterBest).count < 2 } ?? true
            return .init(kind: .fork, problem: "This move allowed a double attack.",
                         consequence: "\(rival) could play \(BoardFacts.words(reply)), attacking \(BoardFacts.list(Array(names))) at the same time.",
                         better: "\(bestWords) \(isPrevented ? "would have avoided it" : "was stronger").")
        }

        private var lineLoses: MistakeExplanation? {
            guard let line = review.reply, let reply else { return nil }
            let paid = (move.captured?.points ?? 0) + (move.promotion.map { $0.points - Kind.pawn.points } ?? 0)
            let lost = -BoardFacts.gain(for: me, over: line, from: after) - paid
            let other = review.bestLine.map { BoardFacts.gain(for: me, over: $0, from: before) } ?? 0
            guard lost >= 2, other + lost >= 2 else { return nil }
            return .init(kind: .lineLoses, problem: "This move gave \(rival) a way to win pieces.",
                         consequence: "It starts with \(BoardFacts.words(reply)). Even with good answers, you'd lose about \(BoardFacts.worth(lost)).",
                         better: "\(bestWords) was stronger.")
        }

        // MARK: - What was there to win

        private var missedWin: MistakeExplanation? {
            let problem = "You had a chance to win something here."
            if let captured = best.captured, ExchangeMath.gain(of: best, in: before) >= 2 {
                return .init(kind: .missedWin, problem: problem,
                             better: "Your \(best.kind.spokenName) could have taken the \(captured.spokenName) on \(ChessPosition.name(best.to)).")
            }
            let targets = BoardFacts.doubleAttack(by: best, in: before)
            if targets.count > 1 {
                let names = targets.prefix(3).map { "the \($0.kind.spokenName)" }
                return .init(kind: .missedWin, problem: problem, better: "\(bestWords) attacks \(BoardFacts.list(Array(names))) at the same time.")
            }
            guard let line = review.bestLine else { return nil }
            let gain = BoardFacts.gain(for: me, over: line, from: before)
            guard gain >= 2 else { return nil }
            return .init(kind: .missedWin, problem: problem, better: "\(bestWords) starts a line that wins about \(BoardFacts.worth(gain)).")
        }

        private var fallback: MistakeExplanation {
            let from = Int(review.chanceBefore.rounded()), to = Int(review.chanceAfter.rounded())
            return .init(kind: .fallback, problem: "Your chance of winning went from \(from)% to \(to)%.", better: "\(bestWords) was stronger.")
        }
    }
}

/// Why a puzzle's answer works, once it's solved.
enum PuzzleReason {
    /// Nil when there's nothing certain to say.
    static func text(for puzzle: PuzzleDefinition) -> String? {
        guard let start = ChessPosition(fen: puzzle.fen), let first = puzzle.solution.first.flatMap({ start.legalMove(uci: $0) }) else { return nil }
        let me = start.side
        let (end, moves) = BoardFacts.play(puzzle.solution, from: start)
        guard moves.count == puzzle.solution.count, let last = moves.last else { return nil }
        if end.isCheckmate { return mate(end, last, winner: me, isFirst: moves.count == 1) }
        let gain = BoardFacts.gain(for: me, over: puzzle.solution, from: start)
        let queened = moves.enumerated().contains { $0.offset.isMultiple(of: 2) && $0.element.promotion == .queen }
        let won = queened ? "got a new queen" : gain >= 2 ? "came out about \(BoardFacts.worth(gain)) ahead" : nil
        let targets = BoardFacts.doubleAttack(by: first, in: start)
        if targets.count > 1 {
            let names = targets.prefix(3).map { "the \($0.kind.spokenName)" }
            return "Your \((first.promotion ?? first.kind).spokenName) attacked \(BoardFacts.list(Array(names))) at the same time" + (won.map { ", and you \($0)." } ?? ".")
        }
        if let hidden = BoardFacts.uncovered(by: first, in: start), let won {
            return "Moving your \(first.kind.spokenName) uncovered your \(hidden.by.spokenName)'s attack on the \(hidden.target.spokenName), and you \(won)."
        }
        if let line = BoardFacts.inLine(with: first, in: start).first(where: { $0.front != .pawn && $0.back != .pawn }), let won {
            return "Your \((first.promotion ?? first.kind).spokenName) lined up on the \(line.front.spokenName) with the \(line.back.spokenName) behind it, and you \(won)."
        }
        return won.map { "It started with \(BoardFacts.words(first)), and you \($0)." }
    }

    private static func mate(_ end: ChessPosition, _ last: ChessMove, winner: Side, isFirst: Bool) -> String {
        let king = end.king(of: end.side), checkers = end.attackerSquares(of: king, by: winner)
        let backRow = end.side == .white ? 0 : 7
        let attacker = checkers.first.flatMap { end.piece(at: $0)?.kind.spokenName } ?? "piece"
        if checkers.count > 1 { return "Checkmate! Two pieces give check at once, so only the king could move, and he has nowhere to go." }
        let ahead = [-1, 0, 1].compactMap { step -> Int? in
            let column = king & 7 + step
            return (0..<8).contains(column) ? (end.side == .white ? 8 : 48) + column : nil
        }
        let isWalled = king >> 3 == backRow && checkers.first.map { $0 >> 3 == backRow } == true
            && ahead.allSatisfy { end.piece(at: $0)?.side == end.side }
        if isWalled { return "Checkmate! The king was shut in behind his own pieces, and your \(attacker) came in along the last row." }
        let isGuarded = checkers.first.map { abs($0 & 7 - king & 7) <= 1 && abs($0 >> 3 - king >> 3) <= 1 } == true
        if isGuarded { return "Checkmate! Your \(attacker) is right beside the king, but it's guarded, so he can't take it or get away." }
        return "Checkmate! Your \(attacker) attacks the king, and nobody can block it, take it or give him a safe square."
    }
}
