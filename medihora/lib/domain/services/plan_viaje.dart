import '../../core/fechas.dart';
import '../entities/medicamento.dart';

/// Cómo queda un medicamento frente a lo que hay que llevar al viaje.
enum EstadoItemViaje {
  /// Las existencias registradas alcanzan para todo el viaje (y la reserva).
  alcanza,

  /// Las existencias registradas no alcanzan: hay que surtir antes de salir.
  falta,

  /// El medicamento no lleva control de existencias; hay que revisarlo a mano.
  sinControl,
}

/// Un medicamento de la lista para empacar.
class ItemViaje {
  /// Crea [ItemViaje] con los datos indicados.
  const ItemViaje({
    required this.medicamentoId,
    required this.nombre,
    required this.unidad,
    required this.tomasViaje,
    required this.tomasReserva,
    required this.cantidad,
    required this.existencias,
  });

  /// Identificador del medicamento.
  final String medicamentoId;

  /// Nombre del medicamento.
  final String nombre;

  /// Unidad de la dosis registrada (tableta, ml, cápsula…).
  final String unidad;

  /// Tomas programadas entre la salida y el regreso.
  final int tomasViaje;

  /// Tomas de los días de reserva (por si el regreso se retrasa).
  final int tomasReserva;

  /// Unidades que hay que llevar: (tomas del viaje + reserva) × dosis registrada.
  final double cantidad;

  /// Unidades que el paciente tiene registradas (null si no lleva control).
  final double? existencias;

  /// Unidades que faltan para completar lo que hay que llevar (0 si alcanza).
  double? get faltante {
    final e = existencias;
    if (e == null) return null;
    final f = cantidad - e;
    return f > 0 ? f : 0;
  }

  /// Si las existencias alcanzan, faltan o no se llevan.
  EstadoItemViaje get estado {
    final f = faltante;
    if (f == null) return EstadoItemViaje.sinControl;
    return f > 0 ? EstadoItemViaje.falta : EstadoItemViaje.alcanza;
  }

  /// "14 tableta" o "7.5 ml".
  String get cantidadTexto => '${PlanViaje.numero(cantidad)} $unidad';
}

/// Lista de medicamentos para un viaje (nueva en la versión 2.6).
///
/// Cuenta las tomas que ya están programadas en la app para los días del viaje
/// y las convierte en unidades. No sugiere dosis ni cambia horarios: solo suma
/// lo que el paciente ya tiene registrado.
class PlanViaje {
  /// Crea [PlanViaje] con los datos indicados.
  const PlanViaje({
    required this.salida,
    required this.regreso,
    required this.diasReserva,
    required this.items,
    required this.errores,
  });

  /// Lo más largo que se permite planear.
  static const int maxDias = 90;

  /// Lo más que se permite de días de reserva.
  static const int maxReserva = 7;

  /// Día de salida (sin hora).
  final DateTime salida;

  /// Día de regreso (sin hora).
  final DateTime regreso;

  /// Días extra que se cuentan después del regreso.
  final int diasReserva;

  /// Medicamentos que hay que llevar, ordenados por nombre.
  final List<ItemViaje> items;

  /// Problemas con las fechas; si hay alguno, [items] viene vacío.
  final List<String> errores;

  /// Las fechas son válidas.
  bool get valido => errores.isEmpty;

  /// Días del viaje contando salida y regreso.
  int get dias => regreso.difference(salida).inDays + 1;

  /// Medicamentos cuyas existencias no alcanzan.
  List<ItemViaje> get porSurtir => items.where((i) => i.estado == EstadoItemViaje.falta).toList();

  /// Medicamentos sin control de existencias.
  List<ItemViaje> get sinControl => items.where((i) => i.estado == EstadoItemViaje.sinControl).toList();

  /// Muestra 14 como "14" y 7.5 como "7.5".
  static String numero(double n) =>
      n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  /// Revisa las fechas del viaje; devuelve la lista de errores (vacía si están bien).
  static List<String> validar({
    required DateTime salida,
    required DateTime regreso,
    required int diasReserva,
    required DateTime ahora,
  }) {
    final s = soloFecha(salida);
    final r = soloFecha(regreso);
    final errores = <String>[];
    if (s.isBefore(soloFecha(ahora))) errores.add('La fecha de salida no puede ser antes de hoy.');
    if (r.isBefore(s)) {
      errores.add('La fecha de regreso no puede ser antes de la salida.');
    } else if (r.difference(s).inDays + 1 > maxDias) {
      errores.add('El viaje no puede durar más de $maxDias días.');
    }
    if (diasReserva < 0 || diasReserva > maxReserva) {
      errores.add('Los días de reserva deben ser de 0 a $maxReserva.');
    }
    return errores;
  }

  /// Arma la lista para empacar con los medicamentos activos.
  ///
  /// Si la salida es hoy, solo cuenta las tomas que faltan a partir de [ahora].
  static PlanViaje calcular({
    required DateTime salida,
    required DateTime regreso,
    required List<Medicamento> medicamentos,
    required DateTime ahora,
    int diasReserva = 2,
  }) {
    final s = soloFecha(salida);
    final r = soloFecha(regreso);
    final errores = validar(salida: s, regreso: r, diasReserva: diasReserva, ahora: ahora);
    if (errores.isNotEmpty) {
      return PlanViaje(salida: s, regreso: r, diasReserva: diasReserva, items: const [], errores: errores);
    }
    final dias = r.difference(s).inDays + 1;
    final items = <ItemViaje>[];
    for (final m in medicamentos.where((m) => m.activo)) {
      final viaje = _contar(m, s, dias, ahora);
      final reserva = _contar(m, sumarDias(s, dias), diasReserva, ahora);
      if (viaje + reserva == 0) continue; // el tratamiento termina antes de salir
      items.add(ItemViaje(
        medicamentoId: m.id,
        nombre: m.nombre,
        unidad: m.dosis.unidad,
        tomasViaje: viaje,
        tomasReserva: reserva,
        cantidad: (viaje + reserva) * m.dosis.cantidad,
        existencias: m.existencias,
      ));
    }
    items.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    return PlanViaje(salida: s, regreso: r, diasReserva: diasReserva, items: items, errores: const []);
  }

  static int _contar(Medicamento m, DateTime desde, int dias, DateTime ahora) {
    var total = 0;
    for (var i = 0; i < dias; i++) {
      final dia = sumarDias(desde, i);
      total += m.tomasDelDia(dia, desde: mismoDia(dia, ahora) ? ahora : null).length;
    }
    return total;
  }

  /// Texto para compartir (por ejemplo con el cuidador) o imprimir.
  String textoCompartir({Set<String> empacados = const {}}) {
    final b = StringBuffer()
      ..writeln('Medicamentos para mi viaje · MediHora')
      ..writeln('Del ${formatoFecha(salida)} al ${formatoFecha(regreso)} ($dias días'
          '${diasReserva > 0 ? ' + $diasReserva de reserva' : ''})')
      ..writeln();
    for (final i in items) {
      final marca = empacados.contains(i.medicamentoId) ? '[x]' : '[ ]';
      b.write('$marca ${i.nombre}: ${i.cantidadTexto}');
      if (i.estado == EstadoItemViaje.falta) b.write(' (faltan ${numero(i.faltante!)})');
      b.writeln();
    }
    if (items.isEmpty) b.writeln('No hay medicamentos activos para esas fechas.');
    return b.toString().trimRight();
  }
}
