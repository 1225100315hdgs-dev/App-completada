/// Devuelve la misma fecha a las 00:00 (sin hora).
DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

/// Indica si [a] y [b] caen en el mismo día del calendario.
bool mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Suma (o resta, con n negativo) días calendario sin problemas de horario de verano.
DateTime sumarDias(DateTime d, int n) =>
    DateTime(d.year, d.month, d.day + n, d.hour, d.minute, d.second);

String _dos(int n) => n.toString().padLeft(2, '0');

/// Da formato `dd/mm/aaaa` a la fecha, por ejemplo `04/12/2026`.
String formatoFecha(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

/// 8:05 -> "08:05 a.m."   20:30 -> "08:30 p.m."
String formatoHora12(int hora, int minuto) {
  final h12 = hora % 12 == 0 ? 12 : hora % 12;
  final sufijo = hora < 12 ? 'a.m.' : 'p.m.';
  return '${_dos(h12)}:${_dos(minuto)} $sufijo';
}

/// Edad en años cumplidos en la fecha [hoy].
int edadEn(DateTime nacimiento, DateTime hoy) {
  var edad = hoy.year - nacimiento.year;
  final yaCumplio = hoy.month > nacimiento.month ||
      (hoy.month == nacimiento.month && hoy.day >= nacimiento.day);
  if (!yaCumplio) edad--;
  return edad;
}

/// Zona horaria como desplazamiento: "UTC-06:00".
String etiquetaZona(DateTime d) {
  final o = d.timeZoneOffset;
  final signo = o.isNegative ? '-' : '+';
  final min = o.inMinutes.abs();
  return 'UTC$signo${_dos(min ~/ 60)}:${_dos(min % 60)}';
}
