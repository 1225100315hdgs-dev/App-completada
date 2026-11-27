import 'estados.dart';

/// Vista calculada: qué comidas se registraron en un día (no se guarda).
class ResumenComidas {
  const ResumenComidas({required this.fecha, required this.tipos});

  final DateTime fecha;

  /// Tipo de cada registro del día (puede repetirse, por ejemplo dos colaciones).
  final List<TipoComida> tipos;

  int get registros => tipos.length;

  /// Las comidas principales (desayuno, comida y cena) que ya se registraron.
  Set<TipoComida> get principalesRegistradas =>
      tipos.where((t) => t.esPrincipal).toSet();

  int get principales => principalesRegistradas.length;

  /// Las comidas principales que todavía faltan.
  List<TipoComida> get faltantes => [
        for (final t in const [
          TipoComida.desayuno,
          TipoComida.comida,
          TipoComida.cena,
        ])
          if (!principalesRegistradas.contains(t)) t,
      ];

  bool get completo => principales == 3;
}
