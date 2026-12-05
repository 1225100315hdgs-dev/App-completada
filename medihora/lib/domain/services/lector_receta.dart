import '../entities/medicamento_catalogo.dart';
import '../value_objects/estados.dart';
import '../value_objects/horario.dart';

/// Un medicamento que se encontró en el texto de una receta.
///
/// Es solo una SUGERENCIA para llenar el formulario: la persona siempre revisa
/// y confirma antes de guardar. La app nunca inventa dosis ni horarios.
class MedicamentoDetectado {
  /// Crea [MedicamentoDetectado] con los datos indicados.
  const MedicamentoDetectado({
    required this.nombre,
    required this.textoOriginal,
    this.catalogoId,
    this.cantidad,
    this.unidad,
    this.cadaHoras,
    this.frecuenciaNoSoportada,
    this.dias,
    this.continuo = false,
    this.indicacion,
    this.horaSugerida,
  });

  /// Nombre con la concentración, por ejemplo "Paracetamol 500 mg".
  final String nombre;

  /// Las líneas de la receta de donde salió (para que la persona compare).
  final String textoOriginal;

  /// Id del catálogo si el nombre coincide con uno registrado.
  final String? catalogoId;

  /// Cuánto se toma cada vez: 1, 0.5, 5...
  final double? cantidad;

  /// tableta, cápsula, ml, gotas...
  final String? unidad;

  /// Cada cuántas horas (solo valores que la app maneja: 4, 6, 8, 12, 24).
  final int? cadaHoras;

  /// Texto de una frecuencia que se leyó pero la app no maneja (p. ej. "cada 48 horas").
  final String? frecuenciaNoSoportada;

  /// Días de tratamiento.
  final int? dias;

  /// La receta dice uso continuo / permanente.
  final bool continuo;

  /// Indicación de [MedicamentoDetectado].
  final IndicacionAlimento? indicacion;

  /// Hora del día que sugiere la receta ("en la noche" → 21), en horas.
  final int? horaSugerida;

  /// Qué datos no se pudieron leer (para pedir que los complete).
  List<String> get faltantes => [
        if (cantidad == null || unidad == null) 'dosis',
        if (cadaHoras == null) 'frecuencia',
        if (dias == null && !continuo) 'duración',
      ];

  /// Indica si está completo.
  bool get completo => faltantes.isEmpty;
}

/// Convierte el texto que se lee de la foto de una receta (OCR) en medicamentos.
///
/// Reconoce las formas más comunes en recetas de México:
///   "Paracetamol 500 mg tabletas. Tomar 1 tableta cada 8 horas por 5 días"
///   "Amoxicilina 500mg 1 cap c/8 hrs x 7 dias"
///   "Losartán 50 mg  una al día en la mañana, uso continuo"
/// No necesita internet: todo se hace con el texto, en el teléfono.
///
/// Ejemplo:
/// ```dart
/// final meds = LectorReceta.leer(
///   'Paracetamol 500 mg tabletas\nTomar 1 tableta cada 8 horas por 5 días',
/// );
/// final m = meds.first;
/// print(m.nombre);    // Paracetamol 500 mg
/// print(m.cadaHoras); // 8
/// print(m.dias);      // 5
/// ```
/// La persona siempre revisa los datos detectados antes de guardarlos.
class LectorReceta {
  const LectorReceta._();

  static const int _maxMedicamentos = 12;

  /// Lee el [texto] completo de la receta y devuelve hasta 12 medicamentos.
  ///
  /// Si el nombre coincide con uno del [catalogo], se liga su id.
  static List<MedicamentoDetectado> leer(String texto, {List<MedicamentoCatalogo> catalogo = const []}) {
    final lineas = texto
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // 1. Agrupa las líneas en bloques: una línea con nombre/concentración inicia
    //    un medicamento y las de instrucciones se le agregan.
    final bloques = <List<String>>[];
    for (final linea in lineas) {
      if (_esRuido(linea)) continue;
      final instruccion = _esInstruccion(linea);
      final encabezado = _pareceEncabezado(linea, catalogo);
      if (encabezado) {
        bloques.add([linea]);
      } else if (bloques.isEmpty) {
        continue; // instrucciones sueltas antes del primer medicamento
      } else if (instruccion) {
        bloques.last.add(linea);
      } else if (bloques.last.length == 1 && !_tieneDatos(bloques.last.first)) {
        // Encabezado partido en dos líneas ("Paracetamol" / "500 mg tabletas").
        bloques.last.add(linea);
      }
    }

    final resultado = <MedicamentoDetectado>[];
    for (final b in bloques) {
      final m = _leerBloque(b, catalogo);
      if (m != null) resultado.add(m);
      if (resultado.length >= _maxMedicamentos) break;
    }
    return resultado;
  }

  // ------------------------------------------------------------------
  // Clasificación de líneas
  // ------------------------------------------------------------------

  static final RegExp _concentracion =
      RegExp(r'(\d+(?:[.,]\d+)?)\s*(mg|mcg|µg|ug|g|gr|ml|ui|u\.?i\.?|%)(?![a-záéíóú])', caseSensitive: false);

  static final RegExp _numeracion = RegExp(r'^\s*(\d{1,2}\s*[.)\-]|[-•*·»>]|rp\.?|rx\.?)\s*', caseSensitive: false);

  static final RegExp _palabrasInstruccion = RegExp(
    r'\b(tomar|toma|tome|aplicar|aplique|administrar|dar|ingerir|cada|c/|horas?|hrs?|d[ií]as?|semanas?|durante|'
    r'veces|vez|diari[ao]|ayunas|alimentos|comidas?|desayuno|cena|noche|mañana|dormir|continuo|permanente|'
    r'tabletas?|tabs?|c[aá]psulas?|caps?|gotas?|cucharadas?|cucharaditas?|sobres?|inhalaciones?|disparos?)\b',
    caseSensitive: false,
  );

  static final RegExp _ruido = RegExp(
    r'\b(dr\.?|dra\.?|m[eé]dico|c[eé]dula|ced\.?|prof\.?|especialidad|paciente|nombre|edad|años|fecha|'
    r'tel[eé]fono|tel\.?|direcci[oó]n|domicilio|col\.?|c\.?p\.?|firma|diagn[oó]stico|dx|receta|consultorio|'
    r'hospital|cl[ií]nica|peso|talla|temp|ta:|fc:|alergias|universidad|s\.?s\.?a|cofepris|rfc|www|@)',
    caseSensitive: false,
  );

  static bool _esRuido(String linea) {
    final l = linea.toLowerCase();
    if (_letras(l).length < 3) return true;
    // Una línea de datos del médico/paciente sin nada de medicina.
    return _ruido.hasMatch(l) && !_concentracion.hasMatch(l) && !_patronFrecuencia(l);
  }

  static bool _esInstruccion(String linea) => _palabrasInstruccion.hasMatch(linea);

  static bool _tieneDatos(String linea) =>
      _concentracion.hasMatch(linea) || _patronFrecuencia(linea.toLowerCase()) || _dosis(linea.toLowerCase()) != null;

  static bool _pareceEncabezado(String linea, List<MedicamentoCatalogo> catalogo) {
    final l = linea.toLowerCase();
    final sinNum = linea.replaceFirst(_numeracion, '');
    final inicia = _empiezaConNombre(sinNum);
    if (!inicia) return false;
    if (_numeracion.hasMatch(linea)) return true;
    if (_concentracion.hasMatch(l)) return true;
    if (_coincideCatalogo(sinNum, catalogo) != null) return true;
    // "Paracetamol" solo en una línea, en mayúsculas o con mayúscula inicial y sin verbo de instrucción.
    final primera = _primeraPalabra(sinNum);
    return primera.length >= 5 && !_esInstruccion(primera) && RegExp(r'^[A-ZÁÉÍÓÚÑ]').hasMatch(primera) &&
        sinNum.split(' ').length <= 6 && !_esInstruccion(sinNum);
  }

  static bool _empiezaConNombre(String linea) {
    final p = _primeraPalabra(linea).toLowerCase();
    if (p.length < 3) return false;
    const verbos = {'tomar', 'toma', 'tome', 'aplicar', 'aplique', 'administrar', 'dar', 'cada', 'por', 'durante',
      'una', 'uno', 'dos', 'tres', 'media', 'medio', 'en', 'con', 'antes', 'después', 'despues', 'via', 'vía'};
    return !verbos.contains(p);
  }

  static String _primeraPalabra(String linea) {
    final m = RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]+').firstMatch(linea);
    return m?.group(0) ?? '';
  }

  static String _letras(String s) => s.replaceAll(RegExp(r'[^a-záéíóúüñ]'), '');

  // ------------------------------------------------------------------
  // Lectura de un bloque
  // ------------------------------------------------------------------

  static MedicamentoDetectado? _leerBloque(List<String> lineas, List<MedicamentoCatalogo> catalogo) {
    final original = lineas.join('\n');
    final encabezado = lineas.first.replaceFirst(_numeracion, '').trim();
    final todo = _normalizar(lineas.join(' ').replaceFirst(_numeracion, ''));

    var nombre = _nombreDe(encabezado, lineas.length > 1 ? lineas[1] : null);
    if (_letras(nombre.toLowerCase()).length < 3) return null;
    final enCatalogo = _coincideCatalogo(nombre, catalogo);
    if (enCatalogo != null) {
      // Usa el nombre del catálogo y conserva la concentración leída.
      final conc = _concentracion.firstMatch(nombre)?.group(0);
      nombre = conc == null || enCatalogo.nombre.toLowerCase().contains(conc.toLowerCase().replaceAll(' ', ''))
          ? enCatalogo.nombre
          : '${enCatalogo.nombre} ${_limpiarConcentracion(conc)}';
    }

    // La dosis se busca en las instrucciones (sin la concentración del nombre).
    final instrucciones = _normalizar(_sinConcentracionDelNombre(lineas.join(' ')));
    final dosis = _dosis(instrucciones);
    var unidad = dosis?.$2;
    final cantidad = dosis?.$1;
    unidad ??= cantidad == null ? null : _unidadPorPresentacion(todo);

    final (cadaHoras, noSoportada) = _frecuencia(todo);
    final continuo = RegExp(r'\b(uso continuo|continu[oa]|permanente|indefinid[oa]|cr[oó]nico|de por vida|sin suspender)\b')
        .hasMatch(todo);
    final dias = continuo ? null : _duracion(todo);
    final senal = cantidad != null || cadaHoras != null || dias != null || continuo || _concentracion.hasMatch(encabezado);
    if (!senal) return null;

    return MedicamentoDetectado(
      nombre: nombre,
      textoOriginal: original,
      catalogoId: enCatalogo?.id,
      cantidad: cantidad,
      unidad: unidad,
      cadaHoras: cadaHoras,
      frecuenciaNoSoportada: noSoportada,
      dias: dias,
      continuo: continuo,
      indicacion: _indicacion(todo),
      horaSugerida: _hora(todo),
    );
  }

  /// Minúsculas, sin acentos raros de OCR, con "c/8hrs" separado.
  static String _normalizar(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll('½', ' 1/2 ').replaceAll('¼', ' 1/4 ');
    t = t.replaceAllMapped(RegExp(r'c\s*/\s*(\d)'), (m) => 'cada ${m.group(1)}');
    t = t.replaceAllMapped(RegExp(r'(\d)(hrs?|horas?|h)\b'), (m) => '${m.group(1)} ${m.group(2)}');
    t = t.replaceAllMapped(RegExp(r'(\d)(d[ií]as?)\b'), (m) => '${m.group(1)} ${m.group(2)}');
    t = t.replaceAllMapped(RegExp(r'\bcada(\d)'), (m) => 'cada ${m.group(1)}');
    t = t.replaceAll(RegExp(r'\s+'), ' ');
    return t;
  }

  static const _presentaciones = r'(tabletas?|tab\.?|tabs|c[aá]psulas?|caps?\.?|grageas?|comprimidos?|jarabe|'
      r'suspensi[oó]n|soluci[oó]n|gotas|ampolletas?|ampolla|inyectable|crema|ung[uü]ento|pomada|gel|'
      r'parches?|[oó]vulos?|sobres?|polvo|spray|aerosol|inhalador|frasco|caja|envase|oral|v[ií]a oral|'
      r'liberaci[oó]n prolongada|pediátric[oa]|adulto)';

  static String _nombreDe(String encabezado, String? siguiente) {
    var base = encabezado;
    // Corta en la primera instrucción ("... 1 tableta cada 8 h" o "tomar ...").
    final corte = RegExp(
      r'\s(tomar|tome|aplicar|administrar|una?|dos|tres|media|\d+(?:[.,]\d+)?\s*(tabletas?|tabs?|c[aá]psulas?|caps?|grageas?|'
      r'comprimidos?|gotas?|cucharadas?|cucharaditas?|sobres?|inhalaciones?|disparos?)\b|cada\b|c/)',
      caseSensitive: false,
    ).firstMatch(' $base');
    if (corte != null && corte.start > 1) base = base.substring(0, corte.start - 1);

    final conc = _concentracion.firstMatch(base);
    String nombre;
    String? concentracion;
    if (conc != null) {
      nombre = base.substring(0, conc.start);
      concentracion = _limpiarConcentracion(conc.group(0)!);
      // "Paracetamol 500 mg / 5 ml"
      final extra = RegExp(r'^\s*/\s*(\d+(?:[.,]\d+)?\s*ml)', caseSensitive: false).firstMatch(base.substring(conc.end));
      if (extra != null) concentracion = '$concentracion/${extra.group(1)!.replaceAll(' ', ' ')}';
    } else {
      nombre = base;
      final c2 = siguiente == null ? null : _concentracion.firstMatch(siguiente);
      if (c2 != null && c2.start < 4) concentracion = _limpiarConcentracion(c2.group(0)!);
    }
    nombre = nombre
        .replaceAll(RegExp(_presentaciones, caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s\-+]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (nombre.isEmpty) return '';
    nombre = nombre.split(' ').map(_capitalizar).join(' ');
    return concentracion == null ? nombre : '$nombre $concentracion';
  }

  static String _capitalizar(String p) {
    if (p.length <= 2 && p.toLowerCase() != 'b12') return p.toLowerCase();
    final l = p.toLowerCase();
    return l[0].toUpperCase() + l.substring(1);
  }

  static String _limpiarConcentracion(String c) {
    final m = RegExp(r'(\d+(?:[.,]\d+)?)\s*([a-zµ%.]+)', caseSensitive: false).firstMatch(c);
    if (m == null) return c.trim();
    var u = m.group(2)!.toLowerCase().replaceAll('.', '');
    if (u == 'gr') u = 'g';
    if (u == 'ug' || u == 'µg') u = 'mcg';
    if (u == 'ui') u = 'UI';
    return u == '%' ? '${m.group(1)}%' : '${m.group(1)} $u';
  }

  static String _sinConcentracionDelNombre(String s) {
    // Quita "500 mg", "250mg/5ml" (no son la dosis a tomar).
    return s
        .replaceAll(RegExp(r'\d+(?:[.,]\d+)?\s*(mg|mcg|µg|ug|g|gr|ui|%)\s*(/\s*\d+(?:[.,]\d+)?\s*ml)?', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'(caja|frasco|envase)\s+(con|de|c/)\s*\d+\s*\w*', caseSensitive: false), ' ');
  }

  static const Map<String, double> _numeros = {
    'media': 0.5, 'medio': 0.5, '1/2': 0.5, '1/4': 0.25, 'un': 1, 'una': 1, 'uno': 1,
    'dos': 2, 'tres': 3, 'cuatro': 4, 'cinco': 5, 'diez': 10, 'quince': 15, 'veinte': 20,
  };

  static final RegExp _patronDosis = RegExp(
    r'(\d+\s*/\s*\d+|\d+(?:[.,]\d+)?|media|medio|una|uno|un|dos|tres|cuatro|cinco|diez|quince|veinte)\s*'
    r'(tabletas?|tabs?\.?|pastillas?|c[aá]psulas?|caps?\.?|grageas?|comprimidos?|gotas?|ml|mililitros?|'
    r'cucharadas?|cucharaditas?|sobres?|inhalaciones?|disparos?|puffs?|aplicaciones?|parches?|'
    r'ampolletas?|ampollas?|[oó]vulos?|supositorios?|unidades?|ui)\b',
  );

  /// (cantidad, unidad) de lo que se toma cada vez.
  static (double, String)? _dosis(String t) {
    for (final m in _patronDosis.allMatches(t)) {
      final bruto = m.group(1)!.replaceAll(' ', '');
      final unidadBruta = m.group(2)!;
      // "por 5 días" no es dosis; "caja con 20 tabletas" ya se quitó antes.
      final antes = t.substring(0, m.start).trimRight();
      if (RegExp(r'(con|de|c/|caja|frasco)$').hasMatch(antes)) continue;
      double? c;
      if (_numeros.containsKey(bruto)) {
        c = _numeros[bruto];
      } else if (bruto.contains('/')) {
        final p = bruto.split('/');
        final a = double.tryParse(p[0]);
        final b = double.tryParse(p[1]);
        if (a != null && b != null && b != 0) c = a / b;
      } else {
        c = double.tryParse(bruto.replaceAll(',', '.'));
      }
      if (c == null || c <= 0 || c > 100) continue;
      final u = _unidad(unidadBruta);
      if (u == 'ml' && c > 60) continue; // probablemente el tamaño del frasco
      return (c, u);
    }
    // "Tomar una al día" / "1 cada 8 horas" sin unidad: se deja la unidad por presentación.
    final suelta = RegExp(r'\b(tomar|tome|aplicar)?\s*(\d+(?:[.,]\d+)?|1/2|media|una|uno|dos|tres)\s+(cada|al d[ií]a|diari)').firstMatch(t);
    if (suelta != null) {
      final b = suelta.group(2)!;
      final c = _numeros[b] ?? double.tryParse(b.replaceAll(',', '.'));
      if (c != null && c > 0 && c <= 10) {
        final u = _unidadPorPresentacion(t);
        if (u != null) return (c, u);
      }
    }
    return null;
  }

  static String _unidad(String u) {
    final l = u.toLowerCase().replaceAll('.', '');
    if (l.startsWith('tab') || l.startsWith('past') || l.startsWith('comp') || l.startsWith('grag')) return 'tableta';
    if (l.startsWith('c')) {
      if (l.startsWith('cucharadit')) return 'cucharadita';
      if (l.startsWith('cuchara')) return 'cucharada';
      return 'cápsula';
    }
    if (l.startsWith('gota')) return 'gotas';
    if (l == 'ml' || l.startsWith('mililitro')) return 'ml';
    if (l.startsWith('sobre')) return 'sobre';
    if (l.startsWith('inhal') || l.startsWith('disparo') || l.startsWith('puff')) return 'inhalación';
    if (l.startsWith('aplic')) return 'aplicación';
    if (l.startsWith('parche')) return 'parche';
    if (l.startsWith('ampol')) return 'ampolleta';
    if (l.startsWith('ovulo') || l.startsWith('óvulo')) return 'óvulo';
    if (l.startsWith('supos')) return 'supositorio';
    if (l.startsWith('unidad') || l == 'ui') return 'unidades';
    return l;
  }

  static String? _unidadPorPresentacion(String t) {
    if (RegExp(r'\b(tabletas?|tabs?|comprimidos?|grageas?|pastillas?)\b').hasMatch(t)) return 'tableta';
    if (RegExp(r'\b(c[aá]psulas?|caps?)\b').hasMatch(t)) return 'cápsula';
    if (RegExp(r'\b(jarabe|suspensi[oó]n|soluci[oó]n oral)\b').hasMatch(t)) return 'ml';
    if (RegExp(r'\bgotas\b').hasMatch(t)) return 'gotas';
    if (RegExp(r'\bsobres?\b').hasMatch(t)) return 'sobre';
    return null;
  }

  static bool _patronFrecuencia(String t) => _frecuencia(_normalizar(t)).$1 != null || _frecuencia(_normalizar(t)).$2 != null;

  /// (cada cuántas horas, texto si es una frecuencia que la app no maneja).
  static (int?, String?) _frecuencia(String t) {
    final cada = RegExp(r'cada\s*(\d{1,2})\s*(h|hr|hrs|horas?)\b').firstMatch(t) ??
        RegExp(r'\b(\d{1,2})\s*(hrs|horas)\b').firstMatch(t);
    if (cada != null) {
      final h = int.parse(cada.group(1)!);
      if (Horario.intervalosDisponibles.contains(h)) return (h, null);
      return (null, 'cada $h horas');
    }
    final veces = RegExp(r'\b(\d|una|un|dos|tres|cuatro|seis)\s*(veces|vez)\s*(al|por|cada)\s*d[ií]a').firstMatch(t);
    if (veces != null) {
      const n = {'una': 1, 'un': 1, 'dos': 2, 'tres': 3, 'cuatro': 4, 'seis': 6};
      final v = n[veces.group(1)!] ?? int.tryParse(veces.group(1)!) ?? 0;
      if (v > 0 && 24 % v == 0 && Horario.intervalosDisponibles.contains(24 ~/ v)) return (24 ~/ v, null);
      return (null, veces.group(0));
    }
    if (RegExp(r'cada\s*(24 h|d[ií]a\b|tercer|semana|48|72|\d+\s*d[ií]as)').hasMatch(t)) {
      if (RegExp(r'cada\s*(24 h|d[ií]a\b)').hasMatch(t)) return (24, null);
      return (null, RegExp(r'cada\s*\S+(\s*\S+)?').firstMatch(t)?.group(0));
    }
    if (RegExp(r'\b(al d[ií]a|diari[ao]|por d[ií]a|cada mañana|cada noche|en la noche|por la noche|antes de dormir|'
            r'en la mañana|por la mañana|en ayunas|con el desayuno|con la cena)\b')
        .hasMatch(t)) {
      return (24, null);
    }
    return (null, null);
  }

  /// Días de tratamiento ("por 7 días", "x 2 semanas", "durante 1 mes").
  static int? _duracion(String t) {
    final m = RegExp(r'\b(por|durante|x|hasta completar|en)\s*(\d{1,3}|una|un|dos|tres|cuatro|cinco|siete|diez|catorce|quince|treinta)\s*'
            r'(d[ií]as?|semanas?|mes(es)?)\b')
        .firstMatch(t) ??
        RegExp(r'\b(\d{1,3})\s*(d[ií]as)\b').firstMatch(t);
    if (m == null) return null;
    final grupos = m.groupCount >= 3 ? [m.group(2), m.group(3)] : [m.group(1), m.group(2)];
    const palabras = {'una': 1, 'un': 1, 'dos': 2, 'tres': 3, 'cuatro': 4, 'cinco': 5, 'siete': 7, 'diez': 10,
      'catorce': 14, 'quince': 15, 'treinta': 30};
    final n = palabras[grupos[0]] ?? int.tryParse(grupos[0] ?? '');
    if (n == null || n <= 0) return null;
    final u = grupos[1] ?? '';
    final dias = u.startsWith('sem') ? n * 7 : (u.startsWith('mes') ? n * 30 : n);
    return dias <= 365 ? dias : null;
  }

  static IndicacionAlimento? _indicacion(String t) {
    if (RegExp(r'\b(en ayunas|antes de (los |las |cada )?(alimentos|comidas?|comer|desayun\w*|la comida))\b').hasMatch(t)) {
      return IndicacionAlimento.antesDeComer;
    }
    if (RegExp(r'\b(despu[eé]s de (los |las |cada )?(alimentos|comidas?|comer|desayun\w*|cenar)|con (los |las )?(alimentos|comidas?)|'
            r'con el desayuno|con la cena|junto con)\b')
        .hasMatch(t)) {
      return IndicacionAlimento.despuesDeComer;
    }
    return null;
  }

  static int? _hora(String t) {
    if (RegExp(r'\b(en la noche|por la noche|antes de dormir|al acostarse|con la cena|cada noche)\b').hasMatch(t)) return 21;
    if (RegExp(r'\b(en la mañana|por la mañana|en ayunas|al despertar|con el desayuno|cada mañana)\b').hasMatch(t)) return 8;
    if (RegExp(r'\b(con la comida|al mediod[ií]a)\b').hasMatch(t)) return 14;
    return null;
  }

  // ------------------------------------------------------------------
  // Catálogo
  // ------------------------------------------------------------------

  static String _sinAcentos(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[áà]'), 'a')
      .replaceAll(RegExp('[éè]'), 'e')
      .replaceAll(RegExp('[íì]'), 'i')
      .replaceAll(RegExp('[óò]'), 'o')
      .replaceAll(RegExp('[úùü]'), 'u');

  static MedicamentoCatalogo? _coincideCatalogo(String texto, List<MedicamentoCatalogo> catalogo) {
    if (catalogo.isEmpty) return null;
    final palabra = _sinAcentos(_primeraPalabra(texto));
    if (palabra.length < 4) return null;
    for (final c in catalogo) {
      if (!c.activo) continue;
      final p = _sinAcentos(_primeraPalabra(c.nombre));
      if (p == palabra || (p.length >= 6 && palabra.length >= 6 && _distancia(p, palabra) <= 1)) return c;
    }
    return null;
  }

  /// Distancia de edición pequeña para tolerar un error de lectura ("Paracetamo1").
  static int _distancia(String a, String b) {
    if ((a.length - b.length).abs() > 1) return 2;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final costo = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + costo].reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return prev[b.length];
  }
}
