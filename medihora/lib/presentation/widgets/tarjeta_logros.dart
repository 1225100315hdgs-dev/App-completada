import 'package:flutter/material.dart';

import '../../domain/value_objects/logro.dart';
import '../tema.dart';
import 'componentes.dart';

/// Lista de logros: los desbloqueados en verde y los que faltan en gris.
class TarjetaLogros extends StatelessWidget {
  /// Crea [TarjetaLogros] con los datos indicados.
  const TarjetaLogros({super.key, required this.logros});

  /// Logros obtenidos de [TarjetaLogros].
  final List<Logro> logros;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final obtenidos = logros.where((l) => l.desbloqueado).length;
    return MediTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Logros ($obtenidos de ${logros.length})', style: Tema.subtitulo()),
          const SizedBox(height: 10),
          for (final l in logros)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    l.desbloqueado ? Icons.emoji_events : Icons.lock_outline,
                    color: l.desbloqueado ? c.verde : c.textoSuave,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.titulo,
                          style: Tema.cuerpo(
                            color: l.desbloqueado ? c.verde : c.textoSuave,
                            tamano: 17,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(l.descripcion,
                            style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
