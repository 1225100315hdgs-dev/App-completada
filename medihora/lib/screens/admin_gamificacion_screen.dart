import 'package:flutter/material.dart';

import '../domain/entities/gamificacion.dart';
import '../domain/services/gamificacion_service.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Administración de logros (insignias) y recompensas: puntos y activación.
class AdminGamificacionScreen extends StatelessWidget {
  /// Crea [AdminGamificacionScreen] con los datos indicados.
  const AdminGamificacionScreen({super.key});

  Future<void> _editarPuntos(
    BuildContext context, {
    required String titulo,
    required int actual,
    required Future<String?> Function(int puntos) guardar,
  }) async {
    final ctrl = TextEditingController(text: '$actual');
    String? error;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(titulo),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Puntos'),
              ),
              if (error != null) ...[const SizedBox(height: 10), MensajeError(error!)],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                final n = int.tryParse(ctrl.text.trim());
                final e = n == null ? 'Escribe un número.' : await guardar(n);
                if (e == null) {
                  if (ctx.mounted) Navigator.of(ctx).pop();
                } else {
                  setState(() => error = e);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final conf = app.configuracion;
    final logros = app.catalogoLogros;
    final recompensas = app.catalogoRecompensas;
    return MediPagina(
      ancho: 1000,
      titulo: 'Logros y recompensas',
      subtitulo: 'Motivación sin sustituir indicaciones médicas',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          MediTarjeta(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: conf.gamificacionActiva,
              onChanged: (v) => app.guardarConfiguracion(conf.copiarCon(gamificacionActiva: v)),
              title: Text('Sección "Mi progreso y recompensas"', style: Tema.subtitulo(tamano: 16)),
              subtitle: const Text('Si la apagas, los pacientes no verán puntos ni insignias.'),
            ),
          ),
          const SeccionTitulo('Reglas de puntos', icono: Icons.rule_rounded),
          MediTarjeta(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Pastilla(texto: 'Dosis registrada +${ReglasPuntos.dosis}', color: c.verde, fondo: c.verdeSuave),
                Pastilla(texto: 'A tiempo (±30 min) +${ReglasPuntos.bonoATiempo}', color: c.azul, fondo: c.azulSuave),
                Pastilla(texto: 'Día completo +${ReglasPuntos.diaCompleto}', color: c.primario, fondo: c.primarioSuave),
                Pastilla(
                    texto: 'Reto semanal +${ReglasPuntos.retoSemanalDias} / +${ReglasPuntos.retoSemanalPuntual}',
                    color: c.violeta,
                    fondo: c.violetaSuave),
                Pastilla(texto: 'Olvidos: nunca restan', color: c.textoSuave, fondo: c.campo),
              ],
            ),
          ),
          const SeccionTitulo('Insignias', icono: Icons.military_tech_rounded),
          for (final l in logros) ...[
            MediTarjeta(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: l.activo ? c.degradadoJuego : null,
                      color: l.activo ? null : c.campo,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(iconoDeNombre(l.icono), color: l.activo ? Colors.white : c.textoSuave, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.titulo, style: Tema.subtitulo(tamano: 15.5)),
                        Text('${l.criterio.etiqueta}: ${l.meta}', style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                      ],
                    ),
                  ),
                  ActionChip(
                    label: Text('+${l.puntos} pts'),
                    onPressed: () => _editarPuntos(
                      context,
                      titulo: 'Puntos de "${l.titulo}"',
                      actual: l.puntos,
                      guardar: (n) => app.editarLogro(l.codigo, puntos: n, activo: l.activo),
                    ),
                  ),
                  Switch(
                    value: l.activo,
                    onChanged: (v) => app.editarLogro(l.codigo, puntos: l.puntos, activo: v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SeccionTitulo('Recompensas', icono: Icons.card_giftcard_rounded),
          for (final Recompensa r in recompensas) ...[
            MediTarjeta(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: r.activo ? colorDeRecompensa(context, r.icono) : c.campo,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(iconoDeNombre(r.icono), color: r.activo ? Colors.white : c.textoSuave, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.titulo, style: Tema.subtitulo(tamano: 15.5)),
                        Text(r.descripcion, style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                      ],
                    ),
                  ),
                  ActionChip(
                    label: Text('${r.puntosRequeridos} pts'),
                    onPressed: () => _editarPuntos(
                      context,
                      titulo: 'Puntos para "${r.titulo}"',
                      actual: r.puntosRequeridos,
                      guardar: (n) => app.editarRecompensa(r.codigo, puntos: n, activo: r.activo),
                    ),
                  ),
                  Switch(
                    value: r.activo,
                    onChanged: (v) => app.editarRecompensa(r.codigo, puntos: r.puntosRequeridos, activo: v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
