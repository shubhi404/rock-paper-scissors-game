import 'dart:math';

/// Faithful Dart port of the original RockPaperScissor.cpp game logic.
///
/// Choices match the original C++ console menu:
/// - 1: Rock
/// - 2: Paper
/// - 3: Scissors
/// - 0: Quit Game (handled via [quit])
class GameChoice {
  final int id;
  final String name;
  final String emoji;

  const GameChoice(this.id, this.name, this.emoji);

  static const rock = GameChoice(1, 'Rock', '🪨');
  static const paper = GameChoice(2, 'Paper', '📄');
  static const scissors = GameChoice(3, 'Scissors', '✂️');

  static const List<GameChoice> all = [rock, paper, scissors];

  static GameChoice? parse(dynamic raw) {
    if (raw is int) {
      return fromId(raw);
    }
    if (raw is num && raw == raw.toInt()) {
      return fromId(raw.toInt());
    }
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      final asInt = int.tryParse(normalized);
      if (asInt != null) {
        return fromId(asInt);
      }
      return switch (normalized) {
        'rock' => rock,
        'paper' => paper,
        'scissors' || 'scissor' => scissors,
        _ => null,
      };
    }
    return null;
  }

  static GameChoice? fromId(int id) => switch (id) {
        1 => rock,
        2 => paper,
        3 => scissors,
        _ => null,
      };
}

class RoundRecord {
  final int roundNumber;
  final GameChoice playerChoice;
  final GameChoice computerChoice;
  final String outcome; // 'win' | 'loss' | 'draw'
  final String message;
  final DateTime playedAt;

  const RoundRecord({
    required this.roundNumber,
    required this.playerChoice,
    required this.computerChoice,
    required this.outcome,
    required this.message,
    required this.playedAt,
  });

  Map<String, dynamic> toJson() => {
        'roundNumber': roundNumber,
        'playerChoice': playerChoice.id,
        'playerChoiceName': playerChoice.name,
        'computerChoice': computerChoice.id,
        'computerChoiceName': computerChoice.name,
        'outcome': outcome,
        'message': message,
        'playedAt': playedAt.toIso8601String(),
      };
}

class GameSession {
  int playerScore = 0;
  int computerScore = 0;
  int draws = 0;
  int roundCount = 0;
  final List<RoundRecord> history = [];
  DateTime lastUpdated = DateTime.now().toUtc();

  int get totalRounds => playerScore + computerScore + draws;

  Map<String, dynamic> scoreboardJson() => {
        'playerScore': playerScore,
        'computerScore': computerScore,
        'draws': draws,
        'totalRounds': totalRounds,
      };

  List<Map<String, dynamic>> historyJson() =>
      history.reversed.take(10).map((r) => r.toJson()).toList();

  void reset() {
    playerScore = 0;
    computerScore = 0;
    draws = 0;
    roundCount = 0;
    history.clear();
    lastUpdated = DateTime.now().toUtc();
  }
}

/// In-memory session store for Rock Paper Scissors matches.
///
/// The original C++ program tracks scores purely in memory for the active run,
/// so no database is required (`--no-enable-db`). Sessions are bounded to keep
/// memory usage predictable.
class GameService {
  GameService({Random? random, this.maxSessions = 1000})
      : _random = random ?? Random();

  final Random _random;
  final int maxSessions;
  final Map<String, GameSession> _sessions = {};

  static final RegExp _validSessionId = RegExp(r'^[a-zA-Z0-9_-]{1,64}$');

  String normalizeSessionId(String? raw) {
    if (raw != null && _validSessionId.hasMatch(raw.trim())) {
      return raw.trim();
    }
    return 'default';
  }

  GameSession _getOrCreateSession(String sessionId) {
    final existing = _sessions[sessionId];
    if (existing != null) {
      existing.lastUpdated = DateTime.now().toUtc();
      return existing;
    }

    if (_sessions.length >= maxSessions) {
      String? oldestKey;
      DateTime? oldestTime;
      for (final entry in _sessions.entries) {
        if (oldestTime == null || entry.value.lastUpdated.isBefore(oldestTime)) {
          oldestTime = entry.value.lastUpdated;
          oldestKey = entry.key;
        }
      }
      if (oldestKey != null) {
        _sessions.remove(oldestKey);
      }
    }

    final created = GameSession();
    _sessions[sessionId] = created;
    return created;
  }

  Map<String, dynamic> getScore(String? rawSessionId) {
    final sessionId = normalizeSessionId(rawSessionId);
    final session = _getOrCreateSession(sessionId);
    return {
      'sessionId': sessionId,
      'scoreboard': session.scoreboardJson(),
      'history': session.historyJson(),
    };
  }

  Map<String, dynamic> playRound({
    required GameChoice playerChoice,
    String? rawSessionId,
  }) {
    final sessionId = normalizeSessionId(rawSessionId);
    final session = _getOrCreateSession(sessionId);

    // Matches: computerChoice = rand() % 3 + 1;
    final computerChoice = GameChoice.fromId(_random.nextInt(3) + 1)!;

    final String outcome;
    final String message;

    // Decide the winner (exact match to RockPaperScissor.cpp)
    if (playerChoice.id == computerChoice.id) {
      outcome = 'draw';
      message = "It's a Draw!";
      session.draws++;
    } else if ((playerChoice.id == 1 && computerChoice.id == 3) ||
        (playerChoice.id == 2 && computerChoice.id == 1) ||
        (playerChoice.id == 3 && computerChoice.id == 2)) {
      outcome = 'win';
      message = 'Congratulations! You Win!';
      session.playerScore++;
    } else {
      outcome = 'loss';
      message = 'Computer Wins!';
      session.computerScore++;
    }

    session.roundCount++;
    final record = RoundRecord(
      roundNumber: session.roundCount,
      playerChoice: playerChoice,
      computerChoice: computerChoice,
      outcome: outcome,
      message: message,
      playedAt: DateTime.now().toUtc(),
    );
    session.history.add(record);
    if (session.history.length > 50) {
      session.history.removeAt(0);
    }

    return {
      'sessionId': sessionId,
      'roundNumber': record.roundNumber,
      'playerChoice': playerChoice.id,
      'playerChoiceName': playerChoice.name,
      'computerChoice': computerChoice.id,
      'computerChoiceName': computerChoice.name,
      'outcome': outcome,
      'message': message,
      'scoreboard': session.scoreboardJson(),
      'history': session.historyJson(),
    };
  }

  Map<String, dynamic> quitGame(String? rawSessionId) {
    final sessionId = normalizeSessionId(rawSessionId);
    final session = _getOrCreateSession(sessionId);

    final playerWins = session.playerScore;
    final computerWins = session.computerScore;
    final draws = session.draws;
    final totalRounds = session.totalRounds;

    // Exact match to RockPaperScissor.cpp final results logic
    final String overallWinner;
    final String winnerMessage;
    if (playerWins > computerWins) {
      overallWinner = 'player';
      winnerMessage = 'You are the Overall Winner!';
    } else if (computerWins > playerWins) {
      overallWinner = 'computer';
      winnerMessage = 'Computer is the Overall Winner!';
    } else {
      overallWinner = 'tie';
      winnerMessage = 'The Game Ends in a Tie!';
    }

    final finalResults = {
      'playerWins': playerWins,
      'computerWins': computerWins,
      'draws': draws,
      'totalRounds': totalRounds,
      'overallWinner': overallWinner,
      'message': winnerMessage,
      'farewell': 'Thank you for playing!',
    };

    session.reset();

    return {
      'sessionId': sessionId,
      'finalResults': finalResults,
      'scoreboard': session.scoreboardJson(),
      'history': session.historyJson(),
    };
  }

  Map<String, dynamic> resetGame(String? rawSessionId) {
    final sessionId = normalizeSessionId(rawSessionId);
    final session = _getOrCreateSession(sessionId);
    session.reset();
    return {
      'sessionId': sessionId,
      'message': 'Scoreboard reset.',
      'scoreboard': session.scoreboardJson(),
      'history': session.historyJson(),
    };
  }
}
