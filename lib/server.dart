import 'dart:io';

import 'package:serverpod/serverpod.dart';

import 'src/game/game_service.dart';
import 'src/generated/endpoints.dart';
import 'src/generated/protocol.dart';
import 'src/web/routes/api_routes.dart';

/// Launches the Serverpod 4 server for Rock Paper Scissors.
Future<void> run(List<String> args) async {
  final pod = Serverpod(
    args,
    Protocol(),
    Endpoints(),
  );

  final gameService = GameService();

  // REST API routes (every mutating route explicitly declares its HTTP methods).
  pod.webServer.addRoute(HealthRoute(), '/api/health');
  pod.webServer.addRoute(ScoreRoute(gameService), '/api/score');
  pod.webServer.addRoute(PlayRoute(gameService), '/api/play');
  pod.webServer.addRoute(QuitRoute(gameService), '/api/quit');
  pod.webServer.addRoute(ResetRoute(gameService), '/api/reset');

  // Serve SPA frontend at '/' (never attach SpaRoute at '/**').
  pod.webServer.addRoute(
    SpaRoute(
      Directory('web'),
      fallback: File('web/index.html'),
    ),
    '/',
  );

  await pod.start();
}
