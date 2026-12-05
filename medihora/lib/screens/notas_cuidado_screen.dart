import 'package:flutter/material.dart';

import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Notas compartidas entre el paciente y sus cuidadores. Argumento: id del paciente.
class NotasCuidadoScreen extends StatefulWidget {
  /// Crea [NotasCuidadoScreen] con los datos indicados.
  const NotasCuidadoScreen({super.key});

  @override
  State<NotasCuidadoScreen> createState() => _NotasCuidadoScreenState();
}

class _NotasCuidadoScreenState extends State<NotasCuidadoScreen> {
  final _texto = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar(String pacienteId) async {
    final error = await AppScope.leer(context).agregarNotaCuidado(pacienteId, _texto.text);
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) _texto.clear();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final arg = ModalRoute.of(context)?.settings.arguments;
    final pacienteId = arg is String ? arg : app.usuario?.id ?? '';
    final notas = app.notasCuidado(pacienteId);
    final yo = app.usuario?.id;
    final nombre = pacienteId == yo ? null : app.pacientePorId(pacienteId)?.nombre;

    return MediPagina(
      ancho: 760,
      titulo: 'Notas del cuidado',
      subtitulo: nombre == null ? 'Las ven tú y tus cuidadores' : 'De $nombre · las ven el paciente y sus cuidadores',
      accionSuperior: const BotonVolver(),
      child: !app.puedeVerNotas(pacienteId)
          ? const EstadoVacio(icono: Icons.lock_outline, titulo: 'No tienes acceso a estas notas')
          : Column(
              children: [
                Expanded(
                  child: notas.isEmpty
                      ? const EstadoVacio(
                          icono: Icons.forum_outlined,
                          titulo: 'Aún no hay notas',
                          mensaje: 'Por ejemplo: «Hoy le tocó a Luis, la tomó con la cena».',
                        )
                      : ListView(
                          reverse: true,
                          padding: const EdgeInsets.only(bottom: 12),
                          children: [
                            for (final n in notas)
                              Align(
                                alignment: n.autorId == yo ? Alignment.centerRight : Alignment.centerLeft,
                                child: Container(
                                  constraints: const BoxConstraints(maxWidth: 520),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                                  decoration: BoxDecoration(
                                    color: n.autorId == yo ? c.primarioSuave : c.tarjeta,
                                    border: Border.all(color: c.borde),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(n.autorId == yo ? 'Tú' : n.autorNombre,
                                          style: Tema.etiqueta(color: c.primario)),
                                      const SizedBox(height: 2),
                                      Text(n.texto, style: Tema.cuerpo(tamano: 15)),
                                      const SizedBox(height: 2),
                                      Text(fechaHoraTexto(n.fecha), style: Tema.cuerpo(color: c.textoSuave, tamano: 11.5)),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                ),
                if (_error != null) MensajeError(_error!),
                SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _texto,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: 500,
                          decoration: const InputDecoration(hintText: 'Escribe una nota…', counterText: ''),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Enviar',
                        icon: const Icon(Icons.send_rounded),
                        onPressed: () => _enviar(pacienteId),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
