import 'package:flutter/material.dart';

import '../tema.dart';
import 'componentes.dart';

/// Piezas pequeñas compartidas por las pantallas de la versión 2.3.

const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

String horaTexto(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'a.m.' : 'p.m.'}';
}

String fechaTexto(DateTime d) => '${_dias[d.weekday - 1]} ${d.day} ${_meses[d.month - 1]}';

String fechaHoraTexto(DateTime d) => '${fechaTexto(d)} · ${horaTexto(d)}';

/// Tarjeta con título e ícono, como las de ajustes.
class TarjetaConTitulo extends StatelessWidget {
  const TarjetaConTitulo({
    super.key,
    required this.titulo,
    required this.icono,
    required this.children,
    this.color,
    this.accion,
  });

  final String titulo;
  final IconData icono;
  final List<Widget> children;
  final Color? color;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MediTarjeta(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: color ?? c.primario, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text(titulo, style: Tema.subtitulo(tamano: 16.5))),
                if (accion != null) accion!,
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Muestra un mensaje breve abajo.
void avisar(BuildContext context, String texto) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));
}
