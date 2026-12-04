/// Correo electrónico validado y normalizado (sin espacios y en minúsculas).
///
/// Se usa para iniciar sesión y para el contacto de los cuidadores, de modo que
/// nunca se guarde un correo con formato inválido.
///
/// ```dart
/// final correo = Correo.tryParse('  Ana@Correo.MX ');
/// print(correo);                  // ana@correo.mx
/// print(Correo.tryParse('ana@')); // null
/// ```
class Correo {
  const Correo._(this.valor);

  /// El correo ya normalizado, por ejemplo `ana@correo.mx`.
  final String valor;

  static final RegExp _patron = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// Devuelve el correo si [texto] tiene formato válido, o `null` si no.
  static Correo? tryParse(String texto) {
    final limpio = texto.trim().toLowerCase();
    return _patron.hasMatch(limpio) ? Correo._(limpio) : null;
  }

  /// Crea el correo o lanza [ArgumentError] si [texto] no es válido.
  factory Correo(String texto) {
    final correo = tryParse(texto);
    if (correo == null) {
      throw ArgumentError.value(texto, 'texto', 'Correo inválido');
    }
    return correo;
  }

  @override
  bool operator ==(Object other) => other is Correo && other.valor == valor;

  @override
  int get hashCode => valor.hashCode;

  @override
  String toString() => valor;
}
