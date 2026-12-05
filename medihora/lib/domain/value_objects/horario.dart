import '../../core/fechas.dart';

/// Valores posibles de frecuencia horario.
enum FrecuenciaHorario {
  /// Frecuencia horario: diaria.
  diaria,
}

/// Hora de la primera toma y el intervalo entre tomas.
///
/// A partir de este valor la app calcula todas las tomas del día y la próxima
/// toma pendiente; nunca cambia el horario por su cuenta.
///
/// Ejemplo: primera toma a las 8:00 y después cada 8 horas.
/// ```dart
/// const horario = Horario(hora: 8, minuto: 0, intervaloHoras: 8);
/// horario.tomasDelDia(DateTime(2026, 12, 4));
/// // [2026-12-04 08:00, 2026-12-04 16:00]
/// horario.proximaDesde(DateTime(2026, 12, 4, 10, 30));
/// // 2026-12-04 16:00
/// ```
class Horario {
  /// Crea [Horario] con los datos indicados.
  const Horario({
    required this.hora,
    required this.minuto,
    this.intervaloHoras = 24,
    this.frecuencia = FrecuenciaHorario.diaria,
  });

  /// Número de intervalos disponibles.
  static const List<int> intervalosDisponibles = [4, 6, 8, 12, 24];

  /// Hora de [Horario].
  final int hora;
  /// Minuto de [Horario].
  final int minuto;
  /// Número de intervalo horas.
  final int intervaloHoras;
  /// Frecuencia de [Horario].
  final FrecuenciaHorario frecuencia;

  /// Interpreta el texto; devuelve `null` si no es válido.
  static Horario? tryParse(String texto) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(texto.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return null;
    return Horario(hora: h, minuto: min);
  }

  /// La fecha y hora de esta toma en el día indicado.
  DateTime en(DateTime dia) =>
      DateTime(dia.year, dia.month, dia.day, hora, minuto);

  /// Toma programada más próxima a [ahora], usando la hora elegida como inicio.
  DateTime proximaDesde(DateTime ahora) {
    final inicio = en(ahora);
    final hoy = _tomasDelDia(ahora, desde: ahora, inicio: inicio);
    if (hoy.isNotEmpty) return hoy.first;
    return _tomasDelDia(ahora.add(const Duration(days: 1)), inicio: inicio)
        .first;
  }

  /// Devuelve tomas del día.
  List<DateTime> tomasDelDia(DateTime dia,
          {DateTime? desde, DateTime? inicio}) =>
      _tomasDelDia(dia, desde: desde, inicio: inicio);

  List<DateTime> _tomasDelDia(DateTime dia,
      {DateTime? desde, DateTime? inicio}) {
    final inicioDia = DateTime(dia.year, dia.month, dia.day);
    final finDia = inicioDia.add(const Duration(days: 1));
    final ancla = inicio ?? en(inicioDia);
    final intervalo = Duration(hours: intervaloHoras);
    final diferencia = inicioDia.difference(ancla);
    final pasos = diferencia.isNegative
        ? 0
        : (diferencia.inMicroseconds + intervalo.inMicroseconds - 1) ~/
            intervalo.inMicroseconds;
    var toma = ancla.add(intervalo * pasos);
    final tomas = <DateTime>[];
    while (toma.isBefore(finDia)) {
      if (desde == null || !toma.isBefore(desde)) tomas.add(toma);
      toma = toma.add(intervalo);
    }
    return tomas;
  }

  /// Descripción frecuencia de [Horario].
  String get descripcionFrecuencia =>
      intervaloHoras == 24 ? 'Una vez al día' : 'Cada $intervaloHoras horas';

  /// Formato24 de [Horario].
  String get formato24 =>
      '${hora.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}';

  /// Formato12 de [Horario].
  String get formato12 => formatoHora12(hora, minuto);

  @override
  bool operator ==(Object other) =>
      other is Horario &&
      other.hora == hora &&
      other.minuto == minuto &&
      other.intervaloHoras == intervaloHoras &&
      other.frecuencia == frecuencia;

  @override
  int get hashCode => Object.hash(hora, minuto, intervaloHoras, frecuencia);

  @override
  String toString() => formato24;
}
