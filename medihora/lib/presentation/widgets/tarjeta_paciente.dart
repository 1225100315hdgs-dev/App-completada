import 'package:flutter/material.dart';

import '../../domain/entities/usuario.dart';
import '../../domain/value_objects/rol.dart';
import '../../domain/value_objects/semaforo.dart';
import '../../screens/rutas.dart';
import '../app_scope.dart';
import '../plataforma.dart';
import '../tema.dart';
import 'componentes.dart';
import 'ui_kit.dart';

/// Tarjeta de un paciente vinculado (para cuidadores y profesionales):
/// cumplimiento de 7 días, avance de hoy, racha y acceso al seguimiento.
class TarjetaPacienteVinculado extends StatelessWidget {
  /// Crea [TarjetaPacienteVinculado] con los datos indicados.
  const TarjetaPacienteVinculado({super.key, required this.paciente});

  /// Paciente relacionado de [TarjetaPacienteVinculado].
  final Usuario paciente;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final hoy = app.tomasDePaciente(paciente.id, dia: app.ahora);
    final tomadas = hoy.where((d) => d.toma.estado.name == 'tomada').length;
    final omitidas = hoy.where((d) => d.toma.estado.name == 'omitida').length;
    final cumplimiento = app.cumplimientoDe(paciente.id);
    final progreso = app.progresoDePaciente(paciente.id);
    final color = cumplimiento >= 80
        ? c.verde
        : cumplimiento >= 50
            ? c.ambar
            : c.rojo;
    final esCuidador = app.usuario?.rol == RolUsuario.cuidador;
    final esProfesional = app.usuario?.rol == RolUsuario.profesional;
    final semaforo = esCuidador ? app.semaforoDe(paciente.id) : null;
    final riesgo = esProfesional ? app.riesgoDe(paciente.id) : null;
    final colorSemaforo = switch (semaforo) {
      EstadoSemaforo.verde => c.verde,
      EstadoSemaforo.ambar => c.ambar,
      EstadoSemaforo.rojo => c.rojo,
      _ => c.textoSuave,
    };
    final colorRiesgo = switch (riesgo) {
      NivelRiesgo.alto => c.rojo,
      NivelRiesgo.medio => c.ambar,
      NivelRiesgo.bajo => c.verde,
      _ => c.textoSuave,
    };
    final tel = paciente.telefono;
    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      bordeColor: semaforo == EstadoSemaforo.rojo || riesgo == NivelRiesgo.alto ? c.rojo.withAlpha(120) : null,
      onTap: () => Navigator.of(context).pushNamed(rutaSeguimientoPaciente, arguments: paciente.id),
      child: Row(
        children: [
          AnilloProgreso(
            valor: cumplimiento / 100,
            tamano: 66,
            grosor: 7,
            color: color,
            child: Text('${cumplimiento.round()}%', style: Tema.etiqueta(color: c.texto, tamano: 14)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  if (semaforo != null) ...[
                    Tooltip(
                      message: semaforo.etiqueta,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(color: colorSemaforo, shape: BoxShape.circle),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(paciente.nombre, style: Tema.subtitulo(tamano: 17))),
                ]),
                Text('${paciente.edadEn(app.ahora)} años · cumplimiento de 7 días',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (semaforo != null)
                      Pastilla(texto: semaforo.etiqueta, color: colorSemaforo, fondo: colorSemaforo.withAlpha(30)),
                    if (riesgo != null)
                      Pastilla(
                        texto: riesgo.etiqueta,
                        icono: riesgo == NivelRiesgo.alto ? Icons.priority_high_rounded : null,
                        color: colorRiesgo,
                        fondo: colorRiesgo.withAlpha(30),
                      ),
                    Pastilla(
                      texto: hoy.isEmpty ? 'Sin tomas hoy' : 'Hoy $tomadas/${hoy.length}',
                      icono: Icons.today_rounded,
                      color: c.primarioOscuro,
                      fondo: c.primarioSuave,
                    ),
                    if (omitidas > 0)
                      Pastilla(
                        texto: '$omitidas omitida(s)',
                        icono: Icons.close_rounded,
                        color: c.rojo,
                        fondo: c.rojoSuave,
                      ),
                    if (progreso != null && progreso.rachaActual > 0)
                      Pastilla(
                        texto: '${progreso.rachaActual} días seguidos',
                        icono: Icons.local_fire_department_rounded,
                        color: c.oro,
                        fondo: c.oroSuave,
                      ),
                  ],
                ),
                if (esCuidador)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(spacing: 0, children: [
                      if (tel != null) ...[
                        IconButton(
                          tooltip: 'Llamar',
                          onPressed: () => Plataforma.llamar(tel),
                          icon: Icon(Icons.call_rounded, color: c.verde),
                        ),
                        IconButton(
                          tooltip: 'WhatsApp',
                          onPressed: () => Plataforma.whatsapp(tel, mensaje: 'Hola ${paciente.nombre}, ¿cómo estás?'),
                          icon: Icon(Icons.chat_rounded, color: c.verde),
                        ),
                      ],
                      IconButton(
                        tooltip: 'Notas de cuidado',
                        onPressed: () => Navigator.of(context).pushNamed(rutaNotasCuidado, arguments: paciente.id),
                        icon: Icon(Icons.sticky_note_2_outlined, color: c.oro),
                      ),
                    ]),
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: c.textoSuave),
        ],
      ),
    );
  }
}
