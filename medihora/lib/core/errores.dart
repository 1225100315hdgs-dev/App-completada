/// Error al leer o guardar datos (sin conexión, permiso denegado, etc.).
/// El mensaje ya está listo para mostrarse a la persona.
class ErrorDatos implements Exception {
  /// Crea [ErrorDatos] con los datos indicados.
  const ErrorDatos(this.mensaje, {this.causa});

  /// Mensaje que se muestra al usuario.
  final String mensaje;
  /// Causa original del error, si se conoce.
  final Object? causa;

  @override
  String toString() => mensaje;
}
