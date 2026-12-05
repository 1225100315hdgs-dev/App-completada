import 'package:flutter/material.dart';

import '../domain/value_objects/ajustes_avisos.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// "Configuración de avisos": cuándo se avisa a un cuidador.
/// La alerta se genera sola según estas reglas.
class ConfigAvisosScreen extends StatelessWidget {
  /// Crea [ConfigAvisosScreen] con los datos indicados.
  const ConfigAvisosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final ajustes = app.ajustesAvisos;
    final cuidadores = app.cuidadores;
    final habilitados = cuidadores.where((x) => x.puedeRecibirAvisos).length;

    return MediPagina(
      titulo: 'Avisos a cuidadores',
      subtitulo: 'Elige cuándo avisar',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          MediTarjeta(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Column(
              children: [
                SwitchListTile(
                  value: ajustes.avisarSiOmitida,
                  onChanged: (v) =>
                      app.guardarAjustesAvisos(ajustes.copiarCon(avisarSiOmitida: v)),
                  title: Text('Si una toma se omite', style: Tema.subtitulo(tamano: 18)),
                  subtitle: const Text(
                      'Cuando pasan 30 minutos sin confirmar, o cuando la omites tú.'),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: ajustes.avisarSiSinConfirmar,
                  onChanged: (v) => app.guardarAjustesAvisos(
                      ajustes.copiarCon(avisarSiSinConfirmar: v)),
                  title: Text('Si una toma sigue sin confirmar',
                      style: Tema.subtitulo(tamano: 18)),
                  subtitle: Text(
                      'Un aviso previo a los ${AjustesAvisos.minutosSinConfirmar} minutos, antes de que se omita.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            color: c.primarioSuave,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: c.primarioOscuro),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    cuidadores.isEmpty
                        ? 'Aún no tienes cuidadores. Agrégalos en la pestaña Cuidadores.'
                        : '$habilitados de ${cuidadores.length} cuidadores pueden recibir avisos. '
                            'Solo reciben avisos quienes tienen tu consentimiento y su contacto verificado.',
                    style: Tema.cuerpo(tamano: 15),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BotonSecundario(
            texto: 'Ver alertas enviadas',
            icono: Icons.notifications_outlined,
            onPressed: () => Navigator.of(context).pushNamed(rutaAlertas),
          ),
        ],
      ),
    );
  }
}
