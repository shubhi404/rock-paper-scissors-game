import 'dart:async';
import 'dart:convert';

import 'package:serverpod/serverpod.dart';

import '../../game/game_service.dart';

Response _jsonResponse(
  int statusCode,
  Map<String, dynamic> body,
) {
  return Response(
    statusCode,
    body: Body.fromString(
      jsonEncode(body),
      mimeType: MimeType.json,
    ),
  );
}

Future<Map<String, dynamic>?> _readJsonBody(Request request) async {
  final raw = await request.readAsString();
  if (raw.trim().isEmpty) {
    return {};
  }
  final decoded = jsonDecode(raw);
  if (decoded is Map<String, dynamic>) {
    return decoded;
  }
  if (decoded is Map) {
    return decoded.map((k, v) => MapEntry(k.toString(), v));
  }
  return null;
}

/// GET /api/health
class HealthRoute extends Route {
  HealthRoute() : super(methods: {Method.get});

  @override
  FutureOr<Result> handleCall(Session session, Request request) {
    return _jsonResponse(200, {
      'status': 'ok',
      'service': 'rock-paper-scissors',
      'framework': 'Serverpod 4',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    });
  }
}

/// GET /api/score?sessionId=...
class ScoreRoute extends Route {
  ScoreRoute(this.gameService) : super(methods: {Method.get});

  final GameService gameService;

  @override
  FutureOr<Result> handleCall(Session session, Request request) {
    final sessionId = request.url.queryParameters['sessionId'];
    return _jsonResponse(200, gameService.getScore(sessionId));
  }
}

/// POST /api/play
/// Body: { "choice": 1|2|3|"rock"|"paper"|"scissors", "sessionId"?: "..." }
class PlayRoute extends Route {
  PlayRoute(this.gameService) : super(methods: {Method.post});

  final GameService gameService;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final Map<String, dynamic>? body;
    try {
      body = await _readJsonBody(request);
    } on FormatException {
      return _jsonResponse(400, {
        'error': 'Invalid JSON body.',
      });
    }

    if (body == null) {
      return _jsonResponse(400, {
        'error': 'Request body must be a JSON object.',
      });
    }

    final rawSessionId = body['sessionId']?.toString();
    final choice = GameChoice.parse(body['choice']);
    if (choice == null) {
      return _jsonResponse(400, {
        'error': 'Invalid choice! Try again.',
        'validChoices': [
          {'id': 1, 'name': 'Rock'},
          {'id': 2, 'name': 'Paper'},
          {'id': 3, 'name': 'Scissors'},
        ],
      });
    }

    final result = gameService.playRound(
      playerChoice: choice,
      rawSessionId: rawSessionId,
    );
    return _jsonResponse(200, result);
  }
}

/// POST /api/quit
/// Body: { "sessionId"?: "..." }
class QuitRoute extends Route {
  QuitRoute(this.gameService) : super(methods: {Method.post});

  final GameService gameService;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final Map<String, dynamic>? body;
    try {
      body = await _readJsonBody(request);
    } on FormatException {
      return _jsonResponse(400, {
        'error': 'Invalid JSON body.',
      });
    }

    final rawSessionId = body?['sessionId']?.toString();
    return _jsonResponse(200, gameService.quitGame(rawSessionId));
  }
}

/// POST /api/reset
/// Body: { "sessionId"?: "..." }
class ResetRoute extends Route {
  ResetRoute(this.gameService) : super(methods: {Method.post});

  final GameService gameService;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final Map<String, dynamic>? body;
    try {
      body = await _readJsonBody(request);
    } on FormatException {
      return _jsonResponse(400, {
        'error': 'Invalid JSON body.',
      });
    }

    final rawSessionId = body?['sessionId']?.toString();
    return _jsonResponse(200, gameService.resetGame(rawSessionId));
  }
}
