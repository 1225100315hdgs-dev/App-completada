import 'package:flutter/services.dart';

import '../data/exportacion/reporte_pdf.dart';
import '../domain/value_objects/reporte_salud.dart';

/// Crea el PDF del reporte con las fuentes incluidas en la app (Fira Sans).
/// Las fuentes se cargan una sola vez.
class ExportadorPdf {
  ExportadorPdf._();

  static GeneradorReportePdf? _generador;

  static Future<GeneradorReportePdf> _cargar() async {
    final g = _generador;
    if (g != null) return g;
    final normal = await rootBundle.load('assets/fonts/FiraSans-Regular.ttf');
    final negrita = await rootBundle.load('assets/fonts/FiraSans-Bold.ttf');
    return _generador = GeneradorReportePdf(fuente: normal, fuenteNegrita: negrita);
  }

  /// Crea (operación de [ExportadorPdf]).
  static Future<Uint8List> crear(ReporteSalud reporte) async => (await _cargar()).generar(reporte);
}
