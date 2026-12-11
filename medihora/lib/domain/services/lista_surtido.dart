import '../entities/medicamento.dart';

/// Medicamentos de una persona a cargo del cuidador.
class MedicamentosDePaciente {
  /// Crea [MedicamentosDePaciente] con los datos indicados.
  const MedicamentosDePaciente({required this.pacienteId, required this.nombre, required this.medicamentos});

  /// Identificador del paciente.
  final String pacienteId;

  /// Nombre del paciente.
  final String nombre;

  /// Sus medicamentos (activos e inactivos).
  final List<Medicamento> medicamentos;
}

/// Un medicamento que hay que surtir.
class ItemSurtido {
  /// Crea [ItemSurtido] con los datos indicados.
  const ItemSurtido({
    required this.pacienteId,
    required this.paciente,
    required this.medicamento,
    required this.existencias,
    required this.unidad,
    required this.dias,
  });

  /// Identificador del paciente.
  final String pacienteId;

  /// Nombre del paciente.
  final String paciente;

  /// Nombre del medicamento.
  final String medicamento;

  /// Unidades que quedan.
  final double existencias;

  /// Unidad de la dosis.
  final String unidad;

  /// Días que alcanzan las existencias con los horarios registrados.
  final double dias;

  /// Ya no quedan unidades.
  bool get agotado => existencias <= 0;

  /// Se acaba en 3 días o menos.
  bool get urgente => dias <= 3;

  /// «quedan 4 tableta (2 días)» o «se acabó».
  String get descripcion {
    if (agotado) return 'se acabó';
    final d = dias.floor();
    final e = existencias % 1 == 0 ? existencias.toInt().toString() : existencias.toStringAsFixed(1);
    return 'quedan $e $unidad (${d < 1 ? 'menos de 1 día' : '$d ${d == 1 ? 'día' : 'días'}'})';
  }
}

/// Lista de surtido para el cuidador (nueva en la versión 2.8).
///
/// Junta en una sola lista los medicamentos que se están acabando de todas las
/// personas a su cuidado, para comprarlos en una sola visita a la farmacia.
/// Usa solo las existencias y horarios que ya están registrados.
class ListaSurtido {
  /// Crea [ListaSurtido] con los datos indicados.
  const ListaSurtido({required this.diasLimite, required this.items, required this.sinControl});

  /// Opciones de anticipación que se ofrecen en la pantalla.
  static const List<int> opcionesDias = [3, 7, 14];

  /// Se incluyen los que alcanzan para estos días o menos.
  final int diasLimite;

  /// Medicamentos por surtir, primero los que se acaban antes.
  final List<ItemSurtido> items;

  /// Medicamentos activos sin control de existencias: «Paciente · Medicamento».
  final List<String> sinControl;

  /// Cuántos se acaban en 3 días o menos.
  int get urgentes => items.where((i) => i.urgente).length;

  /// Arma la lista con los medicamentos activos de cada paciente.
  static ListaSurtido generar(List<MedicamentosDePaciente> pacientes, {int diasLimite = 7}) {
    if (diasLimite < 1 || diasLimite > 30) {
      throw ArgumentError.value(diasLimite, 'diasLimite', 'debe ser de 1 a 30');
    }
    final items = <ItemSurtido>[];
    final sinControl = <String>[];
    for (final p in pacientes) {
      for (final m in p.medicamentos.where((m) => m.activo)) {
        final e = m.existencias;
        if (e == null) {
          sinControl.add('${p.nombre} · ${m.nombre}');
          continue;
        }
        final dias = e <= 0 ? 0.0 : m.diasDeExistencias;
        if (dias == null || dias > diasLimite) continue;
        items.add(ItemSurtido(
          pacienteId: p.pacienteId,
          paciente: p.nombre,
          medicamento: m.nombre,
          existencias: e,
          unidad: m.dosis.unidad,
          dias: dias,
        ));
      }
    }
    items.sort((a, b) {
      final porDias = a.dias.compareTo(b.dias);
      return porDias != 0 ? porDias : a.paciente.compareTo(b.paciente);
    });
    return ListaSurtido(diasLimite: diasLimite, items: items, sinControl: sinControl);
  }

  /// Texto para compartir, agrupado por paciente.
  String textoCompartir() {
    final b = StringBuffer('Medicamentos por surtir · MediHora\n')
      ..writeln('Se acaban en $diasLimite días o menos')
      ..writeln();
    if (items.isEmpty) {
      b.writeln('No hay medicamentos por surtir.');
      return b.toString().trimRight();
    }
    final porPaciente = <String, List<ItemSurtido>>{};
    for (final i in items) {
      porPaciente.putIfAbsent(i.paciente, () => []).add(i);
    }
    porPaciente.forEach((paciente, lista) {
      b.writeln('$paciente:');
      for (final i in lista) {
        b.writeln('[ ] ${i.medicamento} — ${i.descripcion}');
      }
      b.writeln();
    });
    return b.toString().trimRight();
  }
}
