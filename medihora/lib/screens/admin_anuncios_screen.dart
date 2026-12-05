import 'package:flutter/material.dart';

import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Anuncios generales del administrador (llegan como notificación).
class AdminAnunciosScreen extends StatefulWidget {
  /// Crea [AdminAnunciosScreen] con los datos indicados.
  const AdminAnunciosScreen({super.key});

  @override
  State<AdminAnunciosScreen> createState() => _AdminAnunciosScreenState();
}

class _AdminAnunciosScreenState extends State<AdminAnunciosScreen> {
  final _titulo = TextEditingController();
  final _mensaje = TextEditingController();
  final Set<RolUsuario> _roles = {RolUsuario.paciente, RolUsuario.cuidador, RolUsuario.profesional};
  String? _error;
  bool _enviando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _publicar() async {
    final app = AppScope.leer(context);
    final ok = await confirmar(context,
        titulo: '¿Publicar el anuncio?',
        mensaje: 'Les llegará como notificación a todas las cuentas activas seleccionadas.',
        boton: 'Publicar');
    if (!ok) return;
    setState(() => _enviando = true);
    final (error, n) = await app.publicarAnuncio(_titulo.text, _mensaje.text, _roles);
    if (!mounted) return;
    setState(() {
      _enviando = false;
      _error = error;
    });
    if (error == null) {
      _titulo.clear();
      _mensaje.clear();
      avisar(context, 'Anuncio enviado a $n ${n == 1 ? 'persona' : 'personas'}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    return MediPagina(
      ancho: 760,
      titulo: 'Anuncios',
      subtitulo: 'Avisos generales: mantenimiento, novedades…',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          TarjetaConTitulo(
            titulo: 'Nuevo anuncio',
            icono: Icons.campaign_rounded,
            children: [
              MediCampo(etiqueta: 'Título', controller: _titulo, hint: 'Mantenimiento programado'),
              const SizedBox(height: 10),
              MediCampo(etiqueta: 'Mensaje', controller: _mensaje, maxLineas: 4),
              const SizedBox(height: 10),
              Text('¿Para quién?', style: Tema.etiqueta(color: c.textoSuave)),
              Wrap(spacing: 6, children: [
                for (final r in RolUsuario.values)
                  FilterChip(
                    label: Text(r.etiqueta),
                    selected: _roles.contains(r),
                    onSelected: (v) => setState(() => v ? _roles.add(r) : _roles.remove(r)),
                  ),
              ]),
              if (_error != null) ...[const SizedBox(height: 10), MensajeError(_error!)],
              const SizedBox(height: 12),
              BotonPrimario(
                texto: _enviando ? 'Publicando…' : 'Publicar',
                icono: Icons.send_rounded,
                onPressed: _enviando ? null : _publicar,
              ),
            ],
          ),
          if (app.anuncios.isNotEmpty) const SeccionTitulo('Publicados', icono: Icons.history_rounded),
          for (final a in app.anuncios)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MediTarjeta(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.titulo, style: Tema.subtitulo(tamano: 16)),
                  Text(a.mensaje, style: Tema.cuerpo(tamano: 14)),
                  const SizedBox(height: 6),
                  Text(
                    '${fechaHoraTexto(a.fecha)} · ${a.destinatarios} destinatarios · '
                    '${a.roles.map((r) => r.etiqueta).join(', ')}',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
