import 'package:flutter/material.dart';

import '../../domain/entities/solicitud_seguimiento.dart';
import '../app_scope.dart';
import '../tema.dart';
import 'componentes.dart';

/// El paciente reporta una incidencia o pide revisar su tratamiento.
/// Se avisa a sus profesionales y a los cuidadores que tengan ese permiso.
Future<void> mostrarReporteSeguimiento(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _Reporte(),
    );

class _Reporte extends StatefulWidget {
  const _Reporte();

  @override
  State<_Reporte> createState() => _ReporteState();
}

class _ReporteState extends State<_Reporte> {
  final TextEditingController _texto = TextEditingController();
  TipoSolicitud _tipo = TipoSolicitud.incidencia;
  String? _error;
  bool _enviando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final nav = Navigator.of(context);
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _enviando = true);
    final error = await AppScope.leer(context).reportarSeguimiento(_tipo, _texto.text);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _error = error;
        _enviando = false;
      });
      return;
    }
    nav.pop();
    mensajes.showSnackBar(const SnackBar(content: Text('Enviado a tu red de cuidado autorizada.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.fromLTRB(22, 0, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Avisar a mi red de cuidado', style: Tema.titulo(tamano: 22)),
            const SizedBox(height: 6),
            Text(
              'Llega a tus profesionales autorizados y a los cuidadores que tengan permiso. '
              'Si es una urgencia, llama a los servicios de emergencia.',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
            ),
            const SizedBox(height: 14),
            SegmentedButton<TipoSolicitud>(
              segments: const [
                ButtonSegment(
                  value: TipoSolicitud.incidencia,
                  label: Text('Incidencia'),
                  icon: Icon(Icons.report_problem_outlined),
                ),
                ButtonSegment(
                  value: TipoSolicitud.revision,
                  label: Text('Pedir revisión'),
                  icon: Icon(Icons.rate_review_outlined),
                ),
              ],
              selected: {_tipo},
              onSelectionChanged: (v) => setState(() => _tipo = v.first),
            ),
            const SizedBox(height: 14),
            MediCampo(
              etiqueta: _tipo == TipoSolicitud.incidencia ? '¿Qué pasó?' : '¿Qué quieres revisar?',
              controller: _texto,
              maxLineas: 4,
              hint: _tipo == TipoSolicitud.incidencia
                  ? 'Ej. Olvidé mi medicina en un viaje'
                  : 'Ej. Me gustaría revisar el horario de la noche',
            ),
            if (_error != null) MensajeError(_error!),
            BotonPrimario(
              texto: _enviando ? 'Enviando...' : 'Enviar',
              icono: Icons.send_rounded,
              onPressed: _enviando ? null : _enviar,
            ),
          ],
        ),
      ),
    );
  }
}
