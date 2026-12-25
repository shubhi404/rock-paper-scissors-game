// Minimal Protocol for server-only Serverpod 4 project without custom models.
// Delegates table lookups and serialization fallback to package:serverpod/protocol.dart.
import 'package:serverpod/protocol.dart' as isp;
import 'package:serverpod/serverpod.dart' as sp;

class Protocol extends sp.DatabaseSerializationManager
    implements sp.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  final isp.Protocol _serverpodProtocol = isp.Protocol();

  @override
  sp.ProtocolDeserialization get deserializationMetadata =>
      sp.ProtocolDeserialization.cached(
        this,
        types: const [],
        modules: const [isp.Protocol.new],
      );

  @override
  String? getClassNameForObject(Object? data) {
    final className = _serverpodProtocol.getClassNameForObject(data);
    if (className != null) {
      return 'serverpod.$className';
    }
    return super.getClassNameForObject(data);
  }

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    try {
      return _serverpodProtocol.deserialize<T>(data, t);
    } on sp.DeserializationTypeNotFoundException catch (_) {
      return super.deserialize<T>(data, t);
    }
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    final className = data['className'];
    if (className is String && className.startsWith('serverpod.')) {
      return _serverpodProtocol.deserializeByClassName({
        ...data,
        'className': className.substring('serverpod.'.length),
      });
    }
    try {
      return _serverpodProtocol.deserializeByClassName(data);
    } on sp.DeserializationClassNameNotFoundException catch (_) {}
    return super.deserializeByClassName(data);
  }

  @override
  sp.Table? getTableForType(Type t) {
    return _serverpodProtocol.getTableForType(t);
  }

  @override
  List<isp.TableDefinition> getTargetTableDefinitions() {
    return _serverpodProtocol.getTargetTableDefinitions();
  }

  @override
  List<isp.TableDefinition> getOwnTableDefinitions() {
    return _serverpodProtocol.getOwnTableDefinitions();
  }

  @override
  String getModuleName() => 'rock_paper_scissors';
}
