import 'planificador_recordatorios.dart';

/// Notificaciones del sistema operativo programadas en el propio dispositivo
/// (llegan aunque la app esté cerrada y sin conexión).
abstract class NotificadorDispositivo {
  /// El dispositivo puede programar avisos (en web no se programan: se usa Web Push).
  bool get puedeProgramar;

  /// Inicializa (operación de [NotificadorDispositivo]).
  Future<void> inicializar({void Function(String? payload)? alTocar});

  /// Pide permiso al sistema (Android 13+, iOS, navegador). true si quedó concedido.
  Future<bool> pedirPermiso();

  /// Reemplaza los avisos programados por [lista] (los que ya no aplican se cancelan).
  Future<void> programar(List<RecordatorioProgramado> lista);

  /// Muestra un aviso ahora (por ejemplo, un push recibido con la app abierta).
  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String mensaje,
    String? payload,
    bool importante = false,
  });

  /// Cancela todo (operación de [NotificadorDispositivo]).
  Future<void> cancelarTodo();
}

/// Para pruebas y plataformas sin soporte: no hace nada.
class NotificadorNulo implements NotificadorDispositivo {
  /// Crea [NotificadorNulo] con los datos indicados.
  const NotificadorNulo();

  @override
  bool get puedeProgramar => false;

  @override
  Future<void> inicializar({void Function(String? payload)? alTocar}) async {}

  @override
  Future<bool> pedirPermiso() async => false;

  @override
  Future<void> programar(List<RecordatorioProgramado> lista) async {}

  @override
  Future<void> mostrarAhora({
    required int id,
    required String titulo,
    required String mensaje,
    String? payload,
    bool importante = false,
  }) async {}

  @override
  Future<void> cancelarTodo() async {}
}
