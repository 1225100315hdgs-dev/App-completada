import '../entities/medicamento.dart';

/// Lo que la persona le pide al asistente de voz.
enum IntencionVoz {
  /// «¿Ya me tomé la metformina?»
  yaTome,

  /// «¿Qué me toca?», «¿qué sigue?»
  queSigue,

  /// «Ya me tomé la pastilla»: registrar una toma (siempre pide confirmar en pantalla).
  confirmarToma,

  /// «¿Cuántas me quedan de losartán?»
  existencias,

  /// «Llama a mi hija»
  llamarCuidador,

  /// «Emergencia», «auxilio», «me siento mal»
  emergencia,

  /// «Anota una pregunta para el doctor: …»
  anotarPregunta,

  /// «¿Qué puedo decirte?»
  ayuda,

  /// No se entendió.
  desconocida,
}

/// Resultado de interpretar una frase.
class OrdenVoz {
  /// Crea [OrdenVoz] con los datos indicados.
  const OrdenVoz(this.intencion, {this.medicamento, this.texto = ''});

  /// Qué pidió.
  final IntencionVoz intencion;

  /// Medicamento mencionado (si se reconoció alguno).
  final Medicamento? medicamento;

  /// Texto libre (por ejemplo, la pregunta que hay que anotar).
  final String texto;
}

/// Entiende frases habladas en español (nuevo en la versión 2.9).
///
/// Funciona sin internet y sin inteligencia artificial externa: normaliza la
/// frase (minúsculas, sin acentos ni signos) y busca patrones. El reconocimiento
/// de voz del teléfono no pone signos de interrogación, así que se usan otras
/// pistas («no sé si», «o no») para distinguir preguntas de afirmaciones.
class InterpreteVoz {
  InterpreteVoz._();

  static const Map<String, String> _acentos = {
    'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n',
    'Á': 'a', 'É': 'e', 'Í': 'i', 'Ó': 'o', 'Ú': 'u', 'Ü': 'u', 'Ñ': 'n',
  };

  /// Minúsculas, sin acentos y con signos cambiados por espacios. Conserva el
  /// largo de la frase para poder recortar el texto original por posición.
  static String normalizar(String frase) {
    final b = StringBuffer();
    for (final ch in frase.split('')) {
      final sin = _acentos[ch] ?? ch.toLowerCase();
      b.write(sin.length == 1 && RegExp(r'[a-z0-9]').hasMatch(sin) ? sin : ' ');
    }
    return b.toString();
  }

  static bool _tiene(String t, String patron) => RegExp(patron).hasMatch(t);

  /// Distancia de edición (para tolerar errores del reconocimiento de voz).
  static int distancia(String a, String b) {
    if (a == b) return 0;
    var previa = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final actual = List<int>.filled(b.length + 1, 0)..[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final costo = a[i - 1] == b[j - 1] ? 0 : 1;
        actual[j] = [previa[j] + 1, actual[j - 1] + 1, previa[j - 1] + costo].reduce((x, y) => x < y ? x : y);
      }
      previa = actual;
    }
    return previa[b.length];
  }

  /// Medicamento activo mencionado en la frase (null si ninguno).
  ///
  /// Compara cada palabra de la frase con la primera palabra del nombre de cada
  /// medicamento y acepta pequeñas diferencias («metformin» → «Metformina»).
  static Medicamento? buscarMedicamento(String frase, List<Medicamento> medicamentos) {
    final palabras = normalizar(frase).split(' ').where((p) => p.length >= 4).toList();
    Medicamento? mejor;
    var mejorDistancia = 99;
    for (final m in medicamentos.where((m) => m.activo)) {
      final clave = normalizar(m.nombre).trim().split(RegExp(r'\s+')).first;
      if (clave.length < 4) continue;
      final tolerancia = clave.length >= 8 ? 2 : (clave.length >= 5 ? 1 : 0);
      for (final p in palabras) {
        final d = distancia(p, clave);
        if (d <= tolerancia && d < mejorDistancia) {
          mejor = m;
          mejorDistancia = d;
        }
      }
    }
    return mejor;
  }

  /// Interpreta la frase dicha (o escrita) por la persona.
  static OrdenVoz interpretar(String frase, List<Medicamento> medicamentos) {
    final t = ' ${normalizar(frase).replaceAll(RegExp(r'\s+'), ' ').trim()} ';
    if (t.trim().isEmpty) return const OrdenVoz(IntencionVoz.desconocida);
    final med = buscarMedicamento(frase, medicamentos);
    final pregunta = frase.contains('?') || frase.contains('¿');

    // 1. Anotar una pregunta (va primero porque el texto libre puede contener cualquier cosa).
    final anotar = RegExp(r'\b(anota|apunta|guarda|agrega)\b( una| otra)? pregunta').firstMatch(normalizar(frase));
    if (anotar != null) {
      var resto = frase.substring(anotar.end);
      resto = resto.replaceFirst(
          RegExp(r'^\s*(para|a)\s+(el|la|mi)\s+(doctor|doctora|m[eé]dico|m[eé]dica)\b', caseSensitive: false), '');
      resto = resto.replaceFirst(RegExp(r'^\s*(que dice|que es|:|,|\.)+', caseSensitive: false), '');
      return OrdenVoz(IntencionVoz.anotarPregunta, texto: resto.trim());
    }

    // 2. Emergencia.
    if (_tiene(t, r' (emergencia|auxilio|ayudame|socorro) ') || _tiene(t, r' me siento (muy )?mal ')) {
      return const OrdenVoz(IntencionVoz.emergencia);
    }

    // 3. Llamar al cuidador.
    if (_tiene(t, r' (llama|llamale|llamar|marca|marcale|comunicame) ')) {
      return const OrdenVoz(IntencionVoz.llamarCuidador);
    }

    // 4. Existencias.
    if (_tiene(t, r' cuant[ao]s? .*(quedan|queda|tengo|hay) ') || _tiene(t, r' (me queda|se me acaba|se acabo) ')) {
      return OrdenVoz(IntencionVoz.existencias, medicamento: med);
    }

    // 5. ¿Ya me la tomé? / Ya me la tomé.
    final mencionaTomar = _tiene(t, r' (ya )?(me )?(la |lo |las |los )?tome ');
    final dudas = _tiene(t, r' (no se|no recuerdo|no me acuerdo|se me olvido|olvide) si ') ||
        _tiene(t, r' o no ') ||
        _tiene(t, r' (verdad|cierto) $') ||
        _tiene(t, r'^ (si|me) ');
    if (_tiene(t, r' (registra|registrala|confirma|confirmala|marca como tomada|apunta que) ')) {
      return OrdenVoz(IntencionVoz.confirmarToma, medicamento: med);
    }
    if (mencionaTomar) {
      return OrdenVoz(pregunta || dudas ? IntencionVoz.yaTome : IntencionVoz.confirmarToma, medicamento: med);
    }

    // 6. Qué sigue.
    if (_tiene(t, r' (que|cual) (me )?(toca|sigue|tengo que tomar|debo tomar) ') ||
        _tiene(t, r' (siguiente|proxima|pendiente|pendientes) ') ||
        _tiene(t, r' (a que hora|cuando) (me )?(toca|tomo|sigue) ')) {
      return OrdenVoz(IntencionVoz.queSigue, medicamento: med);
    }

    // 7. Ayuda.
    if (_tiene(t, r' (ayuda|que puedo decir|que puedes hacer|que haces|como funciona|como te uso) ')) {
      return const OrdenVoz(IntencionVoz.ayuda);
    }

    return OrdenVoz(IntencionVoz.desconocida, medicamento: med);
  }
}
