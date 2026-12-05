/// Mensaje push recibido (Firebase Cloud Messaging / Web Push).
class MensajePush {
  /// Crea [MensajePush] con los datos indicados.
  const MensajePush({this.notificacionId, this.tipo, this.referenciaId, this.titulo, this.mensaje});

  /// Identificador de notificación.
  final String? notificacionId;
  /// Tipo o categoría.
  final String? tipo;
  /// Identificador de referencia.
  final String? referenciaId;
  /// Título que se muestra.
  final String? titulo;
  /// Mensaje que se muestra al usuario.
  final String? mensaje;

  /// Payload de [MensajePush].
  String get payload => '${tipo ?? ''}|${referenciaId ?? ''}';

  /// Devuelve de datos.
  static MensajePush deDatos(Map<String, dynamic> datos, {String? titulo, String? mensaje}) => MensajePush(
        notificacionId: datos['notification_id'] as String?,
        tipo: datos['type'] as String?,
        referenciaId: datos['related_id'] as String?,
        titulo: titulo,
        mensaje: mensaje,
      );
}

/// Notificaciones push remotas (llegan aunque la app esté cerrada).
abstract class ServicioPush {
  /// Indica si está disponible.
  bool get disponible;

  /// Plataforma para la tabla `device_tokens`: android, ios, web, macos, windows o linux.
  String get plataforma;

  /// Pide permiso y devuelve el token del dispositivo (null si no se pudo).
  Future<String?> registrar();

  /// Token actual (si ya se registró).
  String? get token;

  /// Cambios de token (el servidor debe guardar el nuevo).
  Stream<String> get tokensNuevos;

  /// Mensajes recibidos con la app abierta.
  Stream<MensajePush> get recibidos;

  /// La persona tocó un push (con la app en segundo plano o cerrada).
  Stream<MensajePush> get abiertos;
}

/// Push nulo de [ServicioPush].
class PushNulo implements ServicioPush {
  /// Crea [PushNulo] con los datos indicados.
  const PushNulo();

  @override
  bool get disponible => false;

  @override
  String get plataforma => 'desconocida';

  @override
  Future<String?> registrar() async => null;

  @override
  String? get token => null;

  @override
  Stream<String> get tokensNuevos => const Stream<String>.empty();

  @override
  Stream<MensajePush> get recibidos => const Stream<MensajePush>.empty();

  @override
  Stream<MensajePush> get abiertos => const Stream<MensajePush>.empty();
}
