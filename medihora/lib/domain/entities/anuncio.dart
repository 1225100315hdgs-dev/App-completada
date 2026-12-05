import '../value_objects/rol.dart';

/// Aviso general que publica el administrador (mantenimiento, novedades...).
class Anuncio {
  /// Crea [Anuncio] con los datos indicados.
  const Anuncio({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.fecha,
    required this.roles,
    this.autorId,
    this.destinatarios = 0,
  });

  /// Identificador único de [Anuncio].
  final String id;
  /// Título que se muestra.
  final String titulo;
  /// Mensaje que se muestra al usuario.
  final String mensaje;
  /// Fecha del registro.
  final DateTime fecha;

  /// A quién va dirigido.
  final Set<RolUsuario> roles;
  /// Identificador de quien lo escribió.
  final String? autorId;

  /// Cuántas personas lo recibieron.
  final int destinatarios;

  /// Valida los datos y devuelve el mensaje de error, o `null` si son correctos.
  static String? validar(String titulo, String mensaje, Set<RolUsuario> roles) {
    if (titulo.trim().length < 3) return 'Escribe un título.';
    if (titulo.trim().length > 80) return 'El título es demasiado largo (máximo 80).';
    if (mensaje.trim().length < 5) return 'Escribe el mensaje.';
    if (mensaje.trim().length > 400) return 'El mensaje es demasiado largo (máximo 400).';
    if (roles.isEmpty) return 'Elige al menos un tipo de usuario.';
    return null;
  }
}
