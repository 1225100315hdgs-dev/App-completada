import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../data/preguntas_local.dart';
import '../domain/services/lista_preguntas.dart';
import '../domain/value_objects/pregunta_medico.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Pantalla «Preguntas para mi médico» (nueva en la versión 2.7).
///
/// El paciente anota sus dudas cuando le surgen, las lleva a la próxima cita,
/// las marca como respondidas (con la respuesta del médico si quiere) y puede
/// compartirlas. Se guardan solo en el teléfono.
class PreguntasMedicoScreen extends StatefulWidget {
  /// Crea [PreguntasMedicoScreen] con los datos indicados.
  const PreguntasMedicoScreen({super.key, this.almacen = const PreguntasLocal()});

  /// Dónde se guardan las preguntas (en el teléfono).
  final PreguntasLocal almacen;

  @override
  State<PreguntasMedicoScreen> createState() => _PreguntasMedicoScreenState();
}

class _PreguntasMedicoScreenState extends State<PreguntasMedicoScreen> {
  ListaPreguntas? _lista;
  bool _verRespondidas = false;
  final _nueva = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lista == null) _cargar();
  }

  Future<void> _cargar() async {
    final u = AppScope.leer(context).usuario;
    if (u == null) return;
    final lista = await widget.almacen.leer(u.id);
    if (mounted) setState(() => _lista = lista);
  }

  Future<void> _cambiar(ListaPreguntas nueva) async {
    final u = AppScope.leer(context).usuario;
    if (u == null) return;
    setState(() => _lista = nueva);
    await widget.almacen.guardar(u.id, nueva);
  }

  Future<void> _agregar() async {
    final lista = _lista;
    if (lista == null) return;
    final r = lista.agregar(_nueva.text, DateTime.now());
    if (r.error != null) {
      avisar(context, r.error!);
      return;
    }
    _nueva.clear();
    await _cambiar(r.lista);
  }

  Future<void> _responder(PreguntaMedico p) async {
    final control = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Marcar como respondida'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.texto, style: Tema.cuerpo(tamano: 16).copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          TextField(
            controller: control,
            maxLines: 3,
            maxLength: ListaPreguntas.maxCaracteres,
            decoration: const InputDecoration(
              labelText: 'Qué te dijo tu médico (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Guardar')),
        ],
      ),
    );
    final respuesta = control.text;
    control.dispose();
    if (ok == true && _lista != null) await _cambiar(_lista!.responder(p.id, respuesta, DateTime.now()));
  }

  Future<void> _eliminar(PreguntaMedico p) async {
    final ok = await confirmar(context,
        titulo: 'Quitar pregunta', mensaje: '«${p.texto}»', boton: 'Quitar', peligro: true);
    if (ok && _lista != null) await _cambiar(_lista!.eliminar(p.id));
  }

  @override
  void dispose() {
    _nueva.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final lista = _lista;
    final cita = app.proximasCitas.isEmpty ? null : app.proximasCitas.first;
    return MediPagina(
      ancho: 760,
      titulo: 'Preguntas para mi médico',
      subtitulo: 'Anota tus dudas para no olvidarlas en la consulta',
      accionSuperior: const BotonVolver(),
      child: lista == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                MediTarjeta(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Icon(Icons.event_rounded, color: c.azul, size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        cita == null
                            ? 'No tienes citas próximas registradas.'
                            : 'Próxima cita: ${formatoFecha(cita.fecha)} a las '
                                '${formatoHora12(cita.fecha.hour, cita.fecha.minute)} · ${cita.motivo}',
                        style: Tema.cuerpo(tamano: 15.5).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nueva,
                  maxLines: 2,
                  maxLength: ListaPreguntas.maxCaracteres,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Escribe una pregunta',
                    hintText: 'Por ejemplo: ¿Puedo tomar la metformina con el café?',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.help_outline_rounded),
                  ),
                  onSubmitted: (_) => _agregar(),
                ),
                BotonPrimario(texto: 'Agregar pregunta', icono: Icons.add_rounded, onPressed: _agregar),
                const SizedBox(height: 18),
                Text('Pendientes (${lista.pendientes.length})', style: Tema.subtitulo(tamano: 18)),
                const SizedBox(height: 8),
                if (lista.pendientes.isEmpty)
                  Text('No tienes preguntas pendientes.', style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
                for (final (i, p) in lista.pendientes.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MediTarjeta(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(children: [
                        CircleAvatar(radius: 15, backgroundColor: c.primario, child: Text('${i + 1}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                        const SizedBox(width: 12),
                        Expanded(child: Text(p.texto, style: Tema.cuerpo(tamano: 16.5))),
                        IconButton(
                          tooltip: 'Ya me respondió',
                          icon: Icon(Icons.check_circle_outline_rounded, color: c.verde),
                          onPressed: () => _responder(p),
                        ),
                        IconButton(
                          tooltip: 'Quitar',
                          icon: Icon(Icons.delete_outline_rounded, color: c.textoSuave),
                          onPressed: () => _eliminar(p),
                        ),
                      ]),
                    ),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: lista.pendientes.isEmpty
                      ? null
                      : () => Plataforma.compartirTexto(lista.textoCompartir(cita: cita),
                          asunto: 'Preguntas para mi médico'),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Compartir mis preguntas'),
                ),
                if (lista.respondidas.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => setState(() => _verRespondidas = !_verRespondidas),
                    icon: Icon(_verRespondidas ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                    label: Text('Respondidas (${lista.respondidas.length})'),
                  ),
                  if (_verRespondidas)
                    for (final p in lista.respondidas)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: MediTarjeta(
                          color: c.verdeSuave,
                          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(p.texto, style: Tema.cuerpo(tamano: 15.5).copyWith(fontWeight: FontWeight.w600)),
                                if (p.respuesta.isNotEmpty) Text('Respuesta: ${p.respuesta}', style: Tema.cuerpo(tamano: 15)),
                                Text('Respondida el ${formatoFecha(p.respondidaEn!)}',
                                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                              ]),
                            ),
                            IconButton(
                              tooltip: 'Volver a pendientes',
                              icon: const Icon(Icons.undo_rounded),
                              onPressed: () => _cambiar(lista.reabrir(p.id)),
                            ),
                          ]),
                        ),
                      ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Tus preguntas se guardan solo en este teléfono.',
                  textAlign: TextAlign.center,
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
                ),
              ],
            ),
    );
  }
}
