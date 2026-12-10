/// Viaje guardado: fechas, días de reserva y qué ya se empacó.
class ViajeGuardado {
  /// Crea [ViajeGuardado] con los datos indicados.
  const ViajeGuardado({
    required this.salida,
    required this.regreso,
    this.diasReserva = 2,
    this.empacados = const <String>{},
  });

  /// Día de salida.
  final DateTime salida;

  /// Día de regreso.
  final DateTime regreso;

  /// Días extra por si el regreso se retrasa.
  final int diasReserva;

  /// Identificadores de los medicamentos ya empacados.
  final Set<String> empacados;

  /// Devuelve una copia con los campos indicados cambiados.
  ViajeGuardado copiarCon({Set<String>? empacados}) => ViajeGuardado(
        salida: salida,
        regreso: regreso,
        diasReserva: diasReserva,
        empacados: empacados ?? this.empacados,
      );

  /// Convierte a mapa para guardarlo.
  Map<String, Object?> aMapa() => {
        'salida': salida.toIso8601String(),
        'regreso': regreso.toIso8601String(),
        'diasReserva': diasReserva,
        'empacados': empacados.toList(),
      };

  /// Lee un mapa guardado; devuelve null si está incompleto.
  static ViajeGuardado? deMapa(Map<String, Object?> m) {
    final s = DateTime.tryParse('${m['salida']}');
    final r = DateTime.tryParse('${m['regreso']}');
    if (s == null || r == null) return null;
    final reserva = m['diasReserva'];
    final lista = m['empacados'];
    return ViajeGuardado(
      salida: s,
      regreso: r,
      diasReserva: reserva is int ? reserva : 2,
      empacados: lista is List ? lista.map((e) => '$e').toSet() : const <String>{},
    );
  }
}
