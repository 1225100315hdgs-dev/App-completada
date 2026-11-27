/// Error al leer o guardar datos (sin conexión, permiso denegado, etc.).
/// El mensaje ya está listo para mostrarse a la persona.
class ErrorDatos implements Exception {
  const ErrorDatos(this.mensaje, {this.causa});

  final String mensaje;
  final Object? causa;

  @override
  String toString() => mensaje;
}
