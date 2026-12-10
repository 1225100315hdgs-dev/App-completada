/// Datos de emergencia que el paciente decide mostrar en su tarjeta de emergencia.
///
/// Todo es opcional y lo escribe el propio paciente. La app no interpreta estos
/// datos ni da recomendaciones médicas: solo los muestra a quien atienda una
/// emergencia (paramédicos, personal de urgencias o un familiar).
///
/// ```dart
/// const ficha = FichaEmergencia(
///   tipoSangre: 'O+',
///   alergias: 'Penicilina',
///   contactoNombre: 'Ana (hija)',
///   contactoTelefono: '418 123 4567',
/// );
/// print(ficha.validar()); // [] (sin errores)
/// ```
class FichaEmergencia {
  /// Crea [FichaEmergencia] con los datos indicados.
  const FichaEmergencia({
    this.tipoSangre,
    this.alergias = '',
    this.padecimientos = '',
    this.contactoNombre = '',
    this.contactoTelefono = '',
    this.notas = '',
    this.incluirMedicamentos = true,
    this.actualizada,
  });

  /// Ficha sin datos (estado inicial).
  static const FichaEmergencia vacia = FichaEmergencia();

  /// Tipos de sangre que se pueden elegir.
  static const List<String> tiposSangre = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  /// Máximo de caracteres para alergias, padecimientos y notas.
  static const int maxTexto = 200;

  /// Tipo de sangre (`null` si el paciente no lo sabe).
  final String? tipoSangre;

  /// Alergias a medicamentos o alimentos, por ejemplo «Penicilina». Puede ser «Ninguna».
  final String alergias;

  /// Padecimientos que conviene saber en una urgencia, por ejemplo «Diabetes tipo 2».
  final String padecimientos;

  /// Nombre de la persona a quien llamar en una emergencia.
  final String contactoNombre;

  /// Teléfono de la persona a quien llamar (10 dígitos en México).
  final String contactoTelefono;

  /// Notas breves adicionales, por ejemplo «Usa marcapasos».
  final String notas;

  /// Indica si la tarjeta muestra la lista de medicamentos activos.
  final bool incluirMedicamentos;

  /// Fecha y hora en que el paciente guardó la ficha por última vez.
  final DateTime? actualizada;

  /// Indica si la ficha no tiene ningún dato escrito.
  bool get estaVacia =>
      tipoSangre == null &&
      alergias.trim().isEmpty &&
      padecimientos.trim().isEmpty &&
      contactoNombre.trim().isEmpty &&
      contactoTelefono.trim().isEmpty &&
      notas.trim().isEmpty;

  /// Teléfono sin espacios, guiones ni paréntesis; `null` si no es válido.
  ///
  /// Acepta 10 dígitos o el formato internacional de México (`+52` y 10 dígitos).
  String? get telefonoNormalizado => normalizarTelefono(contactoTelefono);

  /// Normaliza un teléfono mexicano; devuelve `null` si no tiene 10 dígitos.
  static String? normalizarTelefono(String texto) {
    var d = texto.replaceAll(RegExp(r'[\s\-().]'), '');
    if (d.startsWith('+52')) d = d.substring(3);
    if (d.length == 12 && d.startsWith('52')) d = d.substring(2);
    return RegExp(r'^\d{10}$').hasMatch(d) ? d : null;
  }

  /// Revisa los datos y devuelve la lista de errores (vacía si todo está bien).
  List<String> validar() {
    final errores = <String>[];
    if (tipoSangre != null && !tiposSangre.contains(tipoSangre)) {
      errores.add('Elige un tipo de sangre de la lista.');
    }
    final hayNombre = contactoNombre.trim().isNotEmpty;
    final hayTelefono = contactoTelefono.trim().isNotEmpty;
    if (hayNombre && !hayTelefono) {
      errores.add('Escribe el teléfono del contacto de emergencia.');
    }
    if (hayTelefono && telefonoNormalizado == null) {
      errores.add('El teléfono debe tener 10 dígitos.');
    }
    if (hayTelefono && !hayNombre) {
      errores.add('Escribe el nombre del contacto de emergencia.');
    }
    for (final (campo, valor) in [('alergias', alergias), ('padecimientos', padecimientos), ('notas', notas)]) {
      if (valor.length > maxTexto) errores.add('El texto de $campo es muy largo (máximo $maxTexto caracteres).');
    }
    return errores;
  }

  /// Datos importantes que todavía faltan para que la tarjeta sea útil.
  List<String> get faltantes => [
        if (tipoSangre == null) 'Tipo de sangre',
        if (alergias.trim().isEmpty) 'Alergias (escribe «Ninguna» si no tienes)',
        if (contactoNombre.trim().isEmpty || telefonoNormalizado == null) 'Contacto de emergencia',
      ];

  /// Devuelve una copia con los campos indicados cambiados.
  FichaEmergencia copiarCon({
    String? tipoSangre,
    bool borrarTipoSangre = false,
    String? alergias,
    String? padecimientos,
    String? contactoNombre,
    String? contactoTelefono,
    String? notas,
    bool? incluirMedicamentos,
    DateTime? actualizada,
  }) =>
      FichaEmergencia(
        tipoSangre: borrarTipoSangre ? null : (tipoSangre ?? this.tipoSangre),
        alergias: alergias ?? this.alergias,
        padecimientos: padecimientos ?? this.padecimientos,
        contactoNombre: contactoNombre ?? this.contactoNombre,
        contactoTelefono: contactoTelefono ?? this.contactoTelefono,
        notas: notas ?? this.notas,
        incluirMedicamentos: incluirMedicamentos ?? this.incluirMedicamentos,
        actualizada: actualizada ?? this.actualizada,
      );

  /// Convierte la ficha a un mapa para guardarla en el teléfono.
  Map<String, Object?> aMapa() => {
        'tipoSangre': tipoSangre,
        'alergias': alergias,
        'padecimientos': padecimientos,
        'contactoNombre': contactoNombre,
        'contactoTelefono': contactoTelefono,
        'notas': notas,
        'incluirMedicamentos': incluirMedicamentos,
        'actualizada': actualizada?.toIso8601String(),
      };

  /// Crea la ficha a partir de un mapa guardado; ignora valores inválidos.
  factory FichaEmergencia.deMapa(Map<String, Object?> m) {
    final sangre = m['tipoSangre'];
    final fecha = m['actualizada'];
    return FichaEmergencia(
      tipoSangre: sangre is String && tiposSangre.contains(sangre) ? sangre : null,
      alergias: (m['alergias'] as String?) ?? '',
      padecimientos: (m['padecimientos'] as String?) ?? '',
      contactoNombre: (m['contactoNombre'] as String?) ?? '',
      contactoTelefono: (m['contactoTelefono'] as String?) ?? '',
      notas: (m['notas'] as String?) ?? '',
      incluirMedicamentos: (m['incluirMedicamentos'] as bool?) ?? true,
      actualizada: fecha is String ? DateTime.tryParse(fecha) : null,
    );
  }
}
