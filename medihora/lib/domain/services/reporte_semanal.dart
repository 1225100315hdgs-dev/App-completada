import '../../core/fechas.dart';
import '../value_objects/resumen_agua.dart';
import '../value_objects/resumen_comidas.dart';
import '../value_objects/resumen_diario.dart';

/// Arma el texto del reporte de la semana para compartirlo con un médico o un cuidador.
String construirReporteSemanal({
  required String nombre,
  required List<ResumenDiario> dias,
  required List<ResumenAgua> agua,
  required int rachaDias,
  List<ResumenComidas> comidas = const [],
}) {
  final b = StringBuffer()
    ..writeln('Reporte semanal de MediHora')
    ..writeln('Paciente: $nombre');
  if (dias.isNotEmpty) {
    b.writeln(
        'Periodo: ${formatoFecha(dias.first.fecha)} al ${formatoFecha(dias.last.fecha)}');
  }

  b
    ..writeln()
    ..writeln('MEDICINAS');
  var programadas = 0;
  var tomadas = 0;
  var omitidas = 0;
  for (final d in dias) {
    programadas += d.programadas;
    tomadas += d.tomadas;
    omitidas += d.omitidas;
    final detalle = d.programadas == 0
        ? 'sin tomas'
        : '${d.tomadas} de ${d.programadas} tomadas'
            '${d.omitidas > 0 ? ' (${d.omitidas} omitidas)' : ''}';
    b.writeln('- ${formatoFecha(d.fecha)}: $detalle');
  }
  final porcentaje = programadas == 0 ? 0 : (tomadas * 100 / programadas).round();
  b
    ..writeln('Total: $tomadas de $programadas tomadas ($porcentaje%), $omitidas omitidas.')
    ..writeln('Racha actual: $rachaDias ${rachaDias == 1 ? 'día' : 'días'}.');

  b
    ..writeln()
    ..writeln('AGUA');
  for (final a in agua) {
    b.writeln('- ${formatoFecha(a.fecha)}: ${a.consumidoMl} ml de ${a.metaMl} ml');
  }
  final cumplidos = agua.where((a) => a.cumplida).length;
  final promedio = agua.isEmpty
      ? 0
      : (agua.fold<int>(0, (suma, a) => suma + a.consumidoMl) / agua.length)
          .round();
  b
    ..writeln('Meta cumplida $cumplidos de ${agua.length} días. Promedio: $promedio ml al día.')
    ..writeln();
  if (comidas.isNotEmpty) {
    b.writeln('COMIDAS');
    var completos = 0;
    for (final c in comidas) {
      if (c.completo) completos++;
      b.writeln('- ${formatoFecha(c.fecha)}: ${c.registros} '
          '${c.registros == 1 ? 'registro' : 'registros'}, '
          '${c.principales} de 3 comidas principales');
    }
    b
      ..writeln('Comidas principales completas $completos de ${comidas.length} días.')
      ..writeln();
  }
  b.writeln('Generado por MediHora. Es un registro personal y no sustituye '
        'las indicaciones de tu profesional de salud.');
  return b.toString();
}
