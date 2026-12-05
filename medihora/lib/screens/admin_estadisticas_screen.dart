import 'package:flutter/material.dart';

import '../domain/entities/notificacion.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Panel de estadísticas del administrador con exportación a Excel (CSV).
class AdminEstadisticasScreen extends StatefulWidget {
  /// Crea [AdminEstadisticasScreen] con los datos indicados.
  const AdminEstadisticasScreen({super.key});

  @override
  State<AdminEstadisticasScreen> createState() => _AdminEstadisticasScreenState();
}

class _AdminEstadisticasScreenState extends State<AdminEstadisticasScreen> {
  Future<Map<String, int>>? _notifs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _notifs ??= AppScope.leer(context).estadisticasNotificaciones();
  }

  Future<void> _exportar(String tipo) async {
    final app = AppScope.leer(context);
    final archivo = app.exportarCsv(tipo);
    if (archivo == null) return;
    final ok = await Plataforma.compartirArchivo(archivo.bytes, archivo.nombre);
    if (mounted && !ok) avisar(context, 'No se pudo compartir el archivo en este dispositivo.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final roles = app.usuariosPorRol;
    final dias = app.cumplimientoGlobal(30);
    final prog = dias.fold<int>(0, (s, d) => s + d.tomadas + d.omitidas);
    final tom = dias.fold<int>(0, (s, d) => s + d.tomadas);

    return MediPagina(
      ancho: 980,
      titulo: 'Estadísticas',
      subtitulo: 'Resumen general (sin datos de salud individuales)',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Cuadricula(anchoMinimo: 200, children: [
            for (final r in RolUsuario.values)
              MediTarjeta(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.etiqueta, style: Tema.etiqueta(color: c.textoSuave)),
                  const SizedBox(height: 4),
                  Text('${roles[r] ?? 0}', style: Tema.subtitulo(tamano: 26)),
                ]),
              ),
          ]),
          const SizedBox(height: 14),
          TarjetaConTitulo(
            titulo: 'Cumplimiento general · 30 días',
            icono: Icons.insights_rounded,
            accion: Text(prog == 0 ? '-' : '${(tom * 100 / prog).round()} %', style: Tema.subtitulo(tamano: 18)),
            children: [
              GraficaCumplimiento(dias: dias.length > 14 ? dias.sublist(dias.length - 14) : dias),
              Text('Últimos 14 días en la gráfica; el archivo incluye los 30.',
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
            ],
          ),
          TarjetaConTitulo(
            titulo: 'Notificaciones',
            icono: Icons.notifications_rounded,
            children: [
              FutureBuilder<Map<String, int>>(
                future: _notifs,
                builder: (context, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
                  }
                  final m = s.data ?? const {};
                  if (s.hasError || m.isEmpty) {
                    return Text('Sin datos todavía.', style: Tema.cuerpo(color: c.textoSuave));
                  }
                  final colores = {
                    EstadoNotificacion.leida: c.verde,
                    EstadoNotificacion.entregada: c.primario,
                    EstadoNotificacion.enviada: c.azul,
                    EstadoNotificacion.pendiente: c.ambar,
                    EstadoNotificacion.programada: c.violeta,
                    EstadoNotificacion.fallida: c.rojo,
                  };
                  final enviadas = m['envio_enviada'] ?? 0;
                  final fallidas = m['envio_fallida'] ?? 0;
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    BarrasHorizontales(datos: [
                      for (final e in EstadoNotificacion.values)
                        (etiqueta: e.etiqueta, valor: m[e.name] ?? 0, color: colores[e]!),
                    ]),
                    if (enviadas + fallidas > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Envíos push: $enviadas correctos, $fallidas con error '
                        '(${(enviadas * 100 / (enviadas + fallidas)).round()} % de éxito).',
                        style: Tema.cuerpo(tamano: 14),
                      ),
                    ],
                  ]);
                },
              ),
            ],
          ),
          TarjetaConTitulo(
            titulo: 'Exportar a Excel',
            icono: Icons.table_view_rounded,
            color: c.verde,
            children: [
              Text('Archivos CSV que Excel abre directo. No incluyen contraseñas ni datos de salud.',
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: () => _exportar('usuarios'),
                    icon: const Icon(Icons.people_outline),
                    label: const Text('Usuarios')),
                OutlinedButton.icon(
                    onPressed: () => _exportar('cumplimiento'),
                    icon: const Icon(Icons.bar_chart_rounded),
                    label: const Text('Cumplimiento')),
                OutlinedButton.icon(
                    onPressed: () => _exportar('bitacora'),
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('Bitácora')),
              ]),
            ],
          ),
        ],
      ),
    );
  }
}
