import 'dart:convert';
import 'dart:typed_data';

/// Genera archivos CSV que Excel abre directo (UTF-8 con BOM, para los acentos).
class ExportadorCsv {
  const ExportadorCsv._();

  static String _celda(Object? v) {
    if (v == null) return '';
    var t = v is DateTime ? _fecha(v) : '$v';
    // Evita que Excel interprete el contenido como fórmula (inyección CSV).
    if (t.isNotEmpty && '=+-@\t\r'.contains(t[0])) t = "'$t";
    if (t.contains(',') || t.contains('"') || t.contains('\n') || t.contains('\r')) {
      t = '"${t.replaceAll('"', '""')}"';
    }
    return t;
  }

  static String _fecha(DateTime d) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${dos(d.month)}-${dos(d.day)} ${dos(d.hour)}:${dos(d.minute)}';
  }

  /// Texto CSV (sin BOM).
  static String texto(List<String> encabezados, Iterable<List<Object?>> filas) {
    final b = StringBuffer()..writeln(encabezados.map(_celda).join(','));
    for (final f in filas) {
      b.writeln(f.map(_celda).join(','));
    }
    return b.toString();
  }

  /// Bytes listos para guardar o compartir como .csv.
  static Uint8List bytes(List<String> encabezados, Iterable<List<Object?>> filas) =>
      Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(texto(encabezados, filas))]);
}
