import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/entities/alerta_detalle.dart';
import '../domain/value_objects/estados.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// "Alertas a cuidadores": solo consulta. Muestra la toma, el cuidador,
/// cuándo se envió y el estado. Las alertas enviadas no se editan ni se borran.
class AlertasScreen extends StatelessWidget {
  /// Crea [AlertasScreen] con los datos indicados.
  const AlertasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lista = app.misAlertas;

    return MediPagina(
      titulo: 'Alertas a cuidadores',
      subtitulo: 'Solo consulta',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          BotonSecundario(
            texto: 'Configurar avisos',
            icono: Icons.tune,
            onPressed: () => Navigator.of(context).pushNamed(rutaConfigAvisos),
          ),
          const SizedBox(height: 14),
          if (lista.isEmpty)
            const SizedBox(
              height: 260,
              child: EstadoVacio(
                icono: Icons.notifications_off_outlined,
                titulo: 'Aún no se ha enviado ninguna alerta',
                mensaje: 'Se envían solas según tus reglas de aviso.',
              ),
            )
          else
            for (final d in lista)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TarjetaAlerta(detalle: d),
              ),
        ],
      ),
    );
  }
}

class _TarjetaAlerta extends StatelessWidget {
  const _TarjetaAlerta({required this.detalle});

  final AlertaDetalle detalle;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final a = detalle.alerta;
    final prog = detalle.toma.fechaHoraProgramada;
    final Color color;
    switch (a.estado) {
      case EstadoAlerta.enviada:
        color = c.verde;
      case EstadoAlerta.pendiente:
        color = c.ambar;
      case EstadoAlerta.fallida:
        color = c.rojo;
    }
    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(detalle.medicamento.nombre,
                    style: Tema.subtitulo(tamano: 20)),
              ),
              Text(a.estado.etiqueta,
                  style: TextStyle(
                      color: color, fontSize: 15, fontWeight: FontWeight.w800)),
            ],
          ),
          Text(
            'Toma de ${formatoFecha(prog)} · ${formatoHora12(prog.hour, prog.minute)}',
            style: Tema.cuerpo(color: c.textoSuave, tamano: 15),
          ),
          const SizedBox(height: 6),
          Text(
            'Cuidador: ${detalle.cuidador.nombre} (${detalle.cuidador.parentesco.valor})',
            style: Tema.cuerpo(tamano: 15),
          ),
          Text(
            'Enviada: ${formatoFecha(a.fechaHoraEnvio)} · ${formatoHora12(a.fechaHoraEnvio.hour, a.fechaHoraEnvio.minute)}',
            style: Tema.cuerpo(tamano: 15),
          ),
          Text('Motivo: ${a.tipo.etiqueta}',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
          if (a.atendida)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Atendida${a.medio == null ? '' : ' por ${a.medio!.etiqueta.toLowerCase()}'}.',
                style: Tema.cuerpo(color: c.verde, tamano: 14),
              ),
            ),
        ],
      ),
    );
  }
}
