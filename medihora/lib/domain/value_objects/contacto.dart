import 'correo.dart';

/// Valores posibles de tipo contacto.
enum TipoContacto {
  /// Tipo contacto: teléfono.
  telefono,
  /// Tipo contacto: correo.
  correo,
}

/// Funciones auxiliares de [TipoContacto].
extension TipoContactoX on TipoContacto {
  /// Texto que se muestra para este valor.
  String get etiqueta => this == TipoContacto.correo ? 'Correo' : 'Teléfono';
}

/// Cómo se avisa a un cuidador: teléfono (10 a 15 dígitos) o correo.
class Contacto {
  /// Crea [Contacto] con los datos indicados.
  const Contacto({required this.tipo, required this.valor});

  /// Tipo o categoría.
  final TipoContacto tipo;
  /// Valor que se muestra.
  final String valor;

  /// Interpreta el texto; devuelve `null` si no es válido.
  static Contacto? tryParse(String texto) {
    final t = texto.trim();
    if (t.contains('@')) {
      final correo = Correo.tryParse(t);
      if (correo == null) return null;
      return Contacto(tipo: TipoContacto.correo, valor: correo.valor);
    }
    final digitos = t.replaceAll(RegExp(r'[\s\-().+]'), '');
    if (RegExp(r'^\d{10,15}$').hasMatch(digitos)) {
      return Contacto(tipo: TipoContacto.telefono, valor: digitos);
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is Contacto && other.tipo == tipo && other.valor == valor;

  @override
  int get hashCode => Object.hash(tipo, valor);

  @override
  String toString() => valor;
}
