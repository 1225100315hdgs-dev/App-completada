import 'package:flutter/material.dart';

import '../data/preguntas_local.dart';
import '../domain/services/asistente_voz.dart';
import '../domain/services/interprete_voz.dart';
import '../domain/value_objects/contacto.dart';
import '../domain/value_objects/estados.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/voz.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/foto_pastilla.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// Pantalla del asistente de voz (nueva en la versión 2.9).
///
/// La persona toca el micrófono y pregunta con sus palabras («¿ya me tomé la
/// metformina?»). La app responde en pantalla y en voz alta. Para registrar una
/// toma o llamar, siempre pide tocar un botón: el reconocimiento puede fallar.
class AsistenteVozScreen extends StatefulWidget {
  /// Crea [AsistenteVozScreen] con los datos indicados.
  const AsistenteVozScreen({super.key, this.preguntas = const PreguntasLocal()});

  /// Dónde se guardan las preguntas para el médico.
  final PreguntasLocal preguntas;

  @override
  State<AsistenteVozScreen> createState() => _AsistenteVozScreenState();
}

class _AsistenteVozScreenState extends State<AsistenteVozScreen> {
  bool? _micDisponible;
  bool _escuchando = false;
  String _frase = '';
  RespuestaAsistente? _respuesta;
  bool _accionHecha = false;
  final _texto = TextEditingController();

  @override
  void initState() {
    super.initState();
    Voz.preparar().then((ok) {
      if (mounted) setState(() => _micDisponible = ok);
    });
  }

  @override
  void dispose() {
    Voz.detener();
    _texto.dispose();
    super.dispose();
  }

  Future<void> _escuchar() async {
    if (_escuchando) {
      await Voz.detener();
      setState(() => _escuchando = false);
      return;
    }
    setState(() {
      _escuchando = true;
      _frase = '';
      _respuesta = null;
    });
    await Voz.escuchar(
      alParcial: (t) {
        if (mounted) setState(() => _frase = t);
      },
      alTerminar: (t) {
        if (!mounted) return;
        setState(() => _escuchando = false);
        _procesar(t);
      },
    );
  }

  Future<void> _procesar(String frase) async {
    if (frase.trim().isEmpty) return;
    final app = AppScope.leer(context);
    final usuario = app.usuario;
    if (usuario == null) return;
    final cuidador = app.cuidadores
        .where((c) => c.consentimiento && c.contacto.tipo == TipoContacto.telefono)
        .firstOrNull;
    final preguntas = await widget.preguntas.leer(usuario.id);
    final respuesta = AsistenteVoz.responder(
      InterpreteVoz.interpretar(frase, app.medicamentos),
      medicamentos: app.medicamentos,
      tomas: [for (final d in app.todasMisTomas) d.toma],
      ahora: app.ahora,
      contacto: cuidador == null ? null : ContactoAsistente(cuidador.nombre, cuidador.contacto.valor),
      preguntas: preguntas,
    );
    if (respuesta.accion == AccionAsistente.guardarPreguntas && respuesta.preguntas != null) {
      await widget.preguntas.guardar(usuario.id, respuesta.preguntas!);
    }
    if (!mounted) return;
    setState(() {
      _frase = frase;
      _respuesta = respuesta;
      _accionHecha = false;
    });
    Plataforma.leer(respuesta.texto);
  }

  Future<void> _hacerAccion(RespuestaAsistente r) async {
    final app = AppScope.leer(context);
    switch (r.accion) {
      case AccionAsistente.confirmarToma:
        final ok = await app.confirmarToma(r.tomaId!, OrigenConfirmacion.lista);
        if (!mounted) return;
        setState(() => _accionHecha = ok);
        final texto = ok ? 'Listo, quedó registrada.' : 'No se pudo registrar. Revisa tu agenda.';
        avisar(context, texto);
        Plataforma.leer(texto);
      case AccionAsistente.llamar:
        await Plataforma.llamar(r.telefono!);
      case AccionAsistente.abrirEmergencia:
        await Navigator.of(context).pushNamed(rutaTarjetaEmergencia);
      case AccionAsistente.guardarPreguntas:
        await Navigator.of(context).pushNamed(rutaPreguntasMedico);
      case AccionAsistente.ninguna:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final r = _respuesta;
    final mic = _micDisponible ?? false;
    return MediPagina(
      ancho: 760,
      titulo: 'Asistente de voz',
      subtitulo: 'Pregúntame con tus palabras',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const SizedBox(height: 8),
          Center(
            child: Semantics(
              button: true,
              label: _escuchando ? 'Dejar de escuchar' : 'Hablar con el asistente',
              child: GestureDetector(
                onTap: mic ? _escuchar : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: _escuchando ? 150 : 132,
                  height: _escuchando ? 150 : 132,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: !mic ? c.borde : (_escuchando ? c.rojo : c.primario),
                    boxShadow: [
                      if (_escuchando)
                        BoxShadow(color: c.rojo.withValues(alpha: 0.35), blurRadius: 30, spreadRadius: 8),
                    ],
                  ),
                  child: Icon(_escuchando ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 64),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _micDisponible == null
                ? 'Preparando el micrófono…'
                : !mic
                    ? 'El micrófono no está disponible. Escribe tu pregunta abajo.'
                    : _escuchando
                        ? 'Te escucho…'
                        : 'Toca el micrófono y habla',
            textAlign: TextAlign.center,
            style: Tema.subtitulo(tamano: 18),
          ),
          if (_frase.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('«$_frase»',
                textAlign: TextAlign.center, style: Tema.cuerpo(color: c.textoSuave, tamano: 16)),
          ],
          if (r != null) ...[
            const SizedBox(height: 16),
            MediTarjeta(
              color: c.azulSuave,
              padding: const EdgeInsets.all(18),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (r.medicamentoId != null) ...[
                  FotoPastilla(medicamentoId: r.medicamentoId!, tamano: 64),
                  const SizedBox(width: 14),
                ],
                Expanded(child: Text(r.texto, style: Tema.cuerpo(tamano: 19).copyWith(height: 1.35))),
                IconButton(
                  tooltip: 'Repetir en voz alta',
                  icon: const Icon(Icons.volume_up_rounded),
                  onPressed: () => Plataforma.leer(r.texto),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            if (r.accion != AccionAsistente.ninguna && !_accionHecha)
              BotonPrimario(
                texto: switch (r.accion) {
                  AccionAsistente.confirmarToma => 'Sí, registrar',
                  AccionAsistente.llamar => 'Llamar',
                  AccionAsistente.abrirEmergencia => 'Abrir tarjeta de emergencia',
                  AccionAsistente.guardarPreguntas => 'Ver mis preguntas',
                  AccionAsistente.ninguna => '',
                },
                icono: switch (r.accion) {
                  AccionAsistente.confirmarToma => Icons.check_rounded,
                  AccionAsistente.llamar => Icons.call_rounded,
                  AccionAsistente.abrirEmergencia => Icons.emergency_rounded,
                  _ => Icons.question_answer_rounded,
                },
                onPressed: () => _hacerAccion(r),
              ),
          ],
          const SizedBox(height: 20),
          TextField(
            controller: _texto,
            textInputAction: TextInputAction.send,
            decoration: InputDecoration(
              labelText: 'O escríbelo aquí',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Preguntar',
                icon: const Icon(Icons.send_rounded),
                onPressed: () {
                  _procesar(_texto.text);
                  _texto.clear();
                },
              ),
            ),
            onSubmitted: (v) {
              _procesar(v);
              _texto.clear();
            },
          ),
          const SizedBox(height: 16),
          Text('Puedes decir, por ejemplo:', style: Tema.etiqueta(color: c.textoSuave, tamano: 14)),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in AsistenteVoz.ejemplos)
              ActionChip(label: Text(e), onPressed: () => _procesar(e)),
          ]),
          const SizedBox(height: 16),
          Text(
            'El reconocimiento de voz lo hace el sistema de tu teléfono. El asistente solo usa tus datos de MediHora '
            'y nunca registra una toma ni llama sin que toques el botón.',
            textAlign: TextAlign.center,
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
          ),
        ],
      ),
    );
  }
}
