import '../entities/medicamento.dart';

/// Qué tan parecido es un medicamento ya registrado.
enum TipoCoincidencia {
  /// Mismo nombre (sin contar mayúsculas, acentos ni concentración).
  mismoNombre,

  /// Empieza con la misma sustancia, por ejemplo «Metformina» y «Metformina XR».
  parecido,
}

/// Medicamento activo que se parece al que se quiere registrar.
class Coincidencia {
  /// Crea [Coincidencia] con los datos indicados.
  const Coincidencia(this.medicamento, this.tipo);

  /// Medicamento ya registrado.
  final Medicamento medicamento;

  /// Qué tan parecido es.
  final TipoCoincidencia tipo;
}

/// Avisa si un medicamento nuevo ya está en la lista (nuevo en la versión 2.7).
///
/// Registrar dos veces el mismo medicamento hace que la app recuerde dos tomas
/// a la misma hora. El detector solo avisa: el paciente decide si lo guarda.
class DetectorDuplicados {
  DetectorDuplicados._();

  /// Palabras que no bastan para decir que dos medicamentos son el mismo.
  static const Set<String> _genericas = {
    'acido', 'vitamina', 'complejo', 'sulfato', 'cloruro', 'jarabe', 'gotas',
    'crema', 'tabletas', 'tableta', 'capsulas', 'suspension', 'solucion', 'insulina',
  };

  static const Map<String, String> _acentos = {
    'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u', 'ñ': 'n',
  };

  static final RegExp _concentracion =
      RegExp(r'\b\d+([.,]\d+)?\s*(mg|g|mcg|µg|ml|ui|u|%)?\b');

  /// «Metformina 850 mg» → «metformina».
  static String normalizar(String nombre) {
    var t = nombre.toLowerCase();
    _acentos.forEach((a, b) => t = t.replaceAll(a, b));
    t = t.replaceAll(_concentracion, ' ');
    t = t.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Medicamentos activos parecidos a [nombre]; ignora el que tiene [excluirId]
  /// (el que se está editando). Primero los de mismo nombre.
  static List<Coincidencia> buscar(String nombre, List<Medicamento> medicamentos, {String? excluirId}) {
    final nuevo = normalizar(nombre);
    if (nuevo.isEmpty) return const [];
    final primera = nuevo.split(' ').first;
    final resultado = <Coincidencia>[];
    for (final m in medicamentos) {
      if (!m.activo || m.id == excluirId) continue;
      final otro = normalizar(m.nombre);
      if (otro.isEmpty) continue;
      if (otro == nuevo) {
        resultado.add(Coincidencia(m, TipoCoincidencia.mismoNombre));
      } else if (primera.length >= 5 && !_genericas.contains(primera) && otro.split(' ').first == primera) {
        resultado.add(Coincidencia(m, TipoCoincidencia.parecido));
      }
    }
    resultado.sort((a, b) => a.tipo.index - b.tipo.index);
    return resultado;
  }

  /// Mensaje para el diálogo de confirmación (null si no hay coincidencias).
  static String? mensaje(List<Coincidencia> coincidencias) {
    if (coincidencias.isEmpty) return null;
    final c = coincidencias.first;
    final base = c.tipo == TipoCoincidencia.mismoNombre
        ? 'Ya tienes «${c.medicamento.nombre}» en tu lista de medicamentos activos.'
        : 'Ya tienes «${c.medicamento.nombre}», que parece el mismo medicamento.';
    final mas = coincidencias.length > 1 ? ' (y ${coincidencias.length - 1} más parecido)' : '';
    return '$base$mas Si lo registras otra vez, MediHora te recordará las dos tomas. '
        '¿Quieres guardarlo de todos modos?';
  }
}
