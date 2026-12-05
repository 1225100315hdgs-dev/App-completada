import 'package:flutter/material.dart';

import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// El administrador revisa la cédula de los profesionales y decide si exige verificación.
class AdminProfesionalesScreen extends StatelessWidget {
  /// Crea [AdminProfesionalesScreen] con los datos indicados.
  const AdminProfesionalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final lista = app.profesionalesRegistrados;
    final exigir = app.configuracion.exigirVerificacion;

    return MediPagina(
      ancho: 860,
      titulo: 'Verificar profesionales',
      subtitulo: 'Revisa la cédula en el Registro Nacional de Profesionistas antes de verificar',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          MediTarjeta(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Exigir cédula verificada', style: Tema.subtitulo(tamano: 16)),
              subtitle: const Text('Sin verificación, un profesional no podrá ver a sus pacientes.'),
              value: exigir,
              onChanged: (v) async {
                if (v) {
                  final sinVerificar = lista.where((x) => !x.verificacion.verificada).length;
                  final ok = await confirmar(context,
                      titulo: '¿Exigir verificación?',
                      mensaje: sinVerificar == 0
                          ? 'Todos los profesionales ya están verificados.'
                          : '$sinVerificar ${sinVerificar == 1 ? 'profesional dejará' : 'profesionales dejarán'} '
                              'de ver a sus pacientes hasta que los verifiques.',
                      boton: 'Exigir');
                  if (!ok) return;
                }
                await app.guardarConfiguracion(app.configuracion.copiarCon(exigirVerificacion: v));
              },
            ),
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            const SizedBox(
              height: 240,
              child: EstadoVacio(icono: Icons.medical_services_outlined, titulo: 'No hay profesionales registrados'),
            ),
          for (final x in lista)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MediTarjeta(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(x.usuario.nombre, style: Tema.subtitulo(tamano: 16)),
                      Text(x.usuario.correo.valor, style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                      const SizedBox(height: 4),
                      Text(
                        x.verificacion.tieneCedula
                            ? 'Cédula ${x.verificacion.cedula}${x.verificacion.especialidad == null ? '' : ' · ${x.verificacion.especialidad}'}'
                            : 'Aún no registra su cédula',
                        style: Tema.cuerpo(tamano: 14),
                      ),
                      const SizedBox(height: 6),
                      x.verificacion.verificada
                          ? Pastilla(texto: 'Verificada', icono: Icons.verified_rounded, color: c.verde, fondo: c.verdeSuave)
                          : Pastilla(
                              texto: x.verificacion.tieneCedula ? 'Por revisar' : 'Sin cédula',
                              color: c.ambar,
                              fondo: c.ambarSuave),
                    ]),
                  ),
                  if (x.verificacion.verificada)
                    TextButton(
                      onPressed: () async {
                        final e = await app.verificarProfesional(x.usuario.id, verificar: false);
                        if (context.mounted && e != null) avisar(context, e);
                      },
                      child: const Text('Quitar'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: x.verificacion.tieneCedula
                          ? () async {
                              final e = await app.verificarProfesional(x.usuario.id);
                              if (context.mounted) avisar(context, e ?? 'Profesional verificado.');
                            }
                          : null,
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Verificar'),
                    ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
