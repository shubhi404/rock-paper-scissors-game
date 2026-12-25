// Minimal EndpointDispatch for server-only web/API Serverpod 4 project.
import 'package:serverpod/serverpod.dart' as sp;

class Endpoints extends sp.EndpointDispatch {
  @override
  void initializeEndpoints(sp.Server server) {
    // All game routes are exposed as REST routes on pod.webServer.
  }

  @override
  void initializeOwnEndpoints(sp.Server server) {
    // No RPC endpoints defined.
  }
}
