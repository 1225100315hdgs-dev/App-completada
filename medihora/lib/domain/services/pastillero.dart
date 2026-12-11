import '../../core/fechas.dart';
import '../entities/medicamento.dart';
import 'patrones_cumplimiento.dart';

/// Lo que va de un medicamento en un compartimento.
class PastillaEnCompartimento {
  /// Crea [PastillaEnCompartimento] con los datos indicados.
  const PastillaEnCompartimento({
    required this.medicamentoId,
    required this.nombre,
    required this.cantidad,
    required this.unidad,
    required this.horas,
  });

  /// Identificador del medicamento.
  final String medicamentoId;

  /// Nombre del medicamento.
  final String nombre;

  /// Cuántas unidades van (suma de las tomas de esa parte del día).
  final double cantidad;

  /// Unidad de la dosis.
  final String unidad;

  /// Horas de las tomas que cubre este compartimento.
  final List<DateTime> horas;

  /// «1½ tableta» (con fracciones fáciles de leer).
  String get cantidadTexto => '${Pastillero.fraccion(cantidad)} $unidad';
}

/// Un compartimento del pastillero: un día y una parte del día.
class Compartimento {
  /// Crea [Compartimento] con los datos indicados.
  const Compartimento({required this.dia, required this.franja, required this.pastillas});

  /// Día (sin hora).
  final DateTime dia;

  /// Parte del día.
  final FranjaDia franja;

  /// Medicamentos que van ahí, por nombre.
  final List<PastillaEnCompartimento> pastillas;

  /// Clave única para guardar si ya se llenó: «2026-12-14|manana».
  String get clave => '${dia.year}-${dia.month}-${dia.day}|${franja.name}';

  /// No lleva nada.
  bool get vacio => pastillas.isEmpty;
}

/// Total de un medicamento para toda la semana.
class TotalSemana {
  /// Crea [TotalSemana] con los datos indicados.
  const TotalSemana(this.medicamentoId, this.nombre, this.cantidad, this.unidad, this.existencias);

  /// Identificador del medicamento.
  final String medicamentoId;

  /// Nombre del medicamento.
  final String nombre;

  /// Unidades necesarias para llenar el pastillero.
  final double cantidad;

  /// Unidad de la dosis.
  final String unidad;

  /// Existencias registradas (null si no se lleva control).
  final double? existencias;

  /// Las existencias no alcanzan para llenarlo.
  bool get noAlcanza => existencias != null && existencias! < cantidad;
}

/// Guía para llenar un pastillero semanal (nueva en la versión 2.9).
///
/// Convierte los horarios registrados en una cuadrícula como la del pastillero
/// físico (días × mañana, tarde y noche) para que la persona o su cuidador lo
/// llenen sin equivocarse. Los medicamentos líquidos, inyectables, inhalados o
/// en parche no caben en un pastillero y se listan aparte.
class Pastillero {
  /// Crea [Pastillero] con los datos indicados.
  const Pastillero({
    required this.inicio,
    required this.dias,
    required this.compartimentos,
    required this.totales,
    required this.fueraDelPastillero,
  });

  /// Primer día del pastillero.
  final DateTime inicio;

  /// Días que cubre.
  final int dias;

  /// Compartimentos en orden: día por día, mañana, tarde y noche.
  final List<Compartimento> compartimentos;

  /// Total por medicamento, por nombre.
  final List<TotalSemana> totales;

  /// Medicamentos activos que no van en el pastillero (líquidos, inyecciones…).
  final List<String> fueraDelPastillero;

  static final RegExp _noSolido =
      RegExp(r'(ml|mililitro|gota|cucharad|inhalac|disparo|puff|aplicaci|parche|inyecc|ampolleta|sobre|ui\b|unidades)');

  /// La unidad no cabe en un pastillero.
  static bool esNoSolido(String unidad) => _noSolido.hasMatch(unidad.toLowerCase());

  /// 0.5 → «½», 1.25 → «1¼», 2 → «2».
  static String fraccion(double n) {
    final entero = n.floor();
    final resto = ((n - entero) * 100).round();
    const simbolos = {25: '¼', 50: '½', 75: '¾'};
    final s = simbolos[resto];
    if (resto == 0) return '$entero';
    if (s == null) return n.toStringAsFixed(2);
    return entero == 0 ? s : '$entero$s';
  }

  /// Compartimentos de un día.
  List<Compartimento> delDia(DateTime dia) => compartimentos.where((c) => mismoDia(c.dia, dia)).toList();

  /// Compartimentos que llevan algo.
  List<Compartimento> get conPastillas => compartimentos.where((c) => !c.vacio).toList();

  /// Arma el pastillero desde [inicio] por [dias] días con los medicamentos activos.
  static Pastillero armar(List<Medicamento> medicamentos, DateTime inicio, {int dias = 7}) {
    if (dias < 1 || dias > 14) throw ArgumentError.value(dias, 'dias', 'debe ser de 1 a 14');
    final dia0 = soloFecha(inicio);
    final activos = medicamentos.where((m) => m.activo).toList()
      ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    final solidos = activos.where((m) => !esNoSolido(m.dosis.unidad)).toList();
    final fuera = [for (final m in activos) if (esNoSolido(m.dosis.unidad)) m.nombre];

    final compartimentos = <Compartimento>[];
    final totales = <String, double>{};
    for (var i = 0; i < dias; i++) {
      final dia = sumarDias(dia0, i);
      for (final franja in FranjaDia.values) {
        final pastillas = <PastillaEnCompartimento>[];
        for (final m in solidos) {
          final horas = m.tomasDelDia(dia).where((t) => FranjaDiaX.de(t) == franja).toList();
          if (horas.isEmpty) continue;
          final cantidad = horas.length * m.dosis.cantidad;
          totales[m.id] = (totales[m.id] ?? 0) + cantidad;
          pastillas.add(PastillaEnCompartimento(
            medicamentoId: m.id,
            nombre: m.nombre,
            cantidad: cantidad,
            unidad: m.dosis.unidad,
            horas: horas,
          ));
        }
        compartimentos.add(Compartimento(dia: dia, franja: franja, pastillas: pastillas));
      }
    }
    return Pastillero(
      inicio: dia0,
      dias: dias,
      compartimentos: compartimentos,
      totales: [
        for (final m in solidos)
          if (totales[m.id] != null) TotalSemana(m.id, m.nombre, totales[m.id]!, m.dosis.unidad, m.existencias),
      ],
      fueraDelPastillero: fuera,
    );
  }
}
