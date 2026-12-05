import 'package:flutter/material.dart';

import '../domain/services/lector_receta.dart';
import '../domain/value_objects/estados.dart';
import '../presentation/app_scope.dart';
import '../presentation/ocr_receta.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';
import 'rutas.dart';

/// Escanear receta: se toma una foto, el teléfono lee el texto y se sugieren
/// los medicamentos. Cada uno abre "Nueva medicina" ya llenado para revisarlo.
/// Nada se guarda sin que la persona lo confirme.
class EscanearRecetaScreen extends StatefulWidget {
  /// Crea [EscanearRecetaScreen] con los datos indicados.
  const EscanearRecetaScreen({super.key});

  @override
  State<EscanearRecetaScreen> createState() => _EscanearRecetaScreenState();
}

class _EscanearRecetaScreenState extends State<EscanearRecetaScreen> {
  bool _leyendo = false;
  String? _texto;
  List<MedicamentoDetectado> _detectados = const [];
  final Set<int> _agregados = {};

  Future<void> _escanear({required bool camara}) async {
    setState(() => _leyendo = true);
    try {
      final texto = await OcrReceta.leer(camara: camara);
      if (!mounted || texto == null) return;
      _procesar(texto);
    } catch (_) {
      if (mounted) avisar(context, 'No se pudo leer la foto. Intenta de nuevo con más luz.');
    } finally {
      if (mounted) setState(() => _leyendo = false);
    }
  }

  void _procesar(String texto) {
    final catalogo = AppScope.leer(context).catalogoActivo;
    setState(() {
      _texto = texto;
      _detectados = LectorReceta.leer(texto, catalogo: catalogo);
      _agregados.clear();
    });
  }

  Future<void> _pegarTexto() async {
    final ctrl = TextEditingController();
    final texto = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Escribe o pega la receta'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: ctrl,
            maxLines: 8,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Ej. Paracetamol 500 mg, tomar 1 tableta cada 8 horas por 5 días',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Leer')),
        ],
      ),
    );
    ctrl.dispose();
    if (texto != null && texto.trim().isNotEmpty && mounted) _procesar(texto);
  }

  Future<void> _agregar(int i) async {
    final guardado = await Navigator.of(context).pushNamed(rutaNuevaMedicina, arguments: _detectados[i]);
    if (guardado == true && mounted) setState(() => _agregados.add(i));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    final yaTiene = {for (final m in app.medicamentos.where((m) => m.activo)) m.nombre.toLowerCase()};

    return MediPagina(
      ancho: 760,
      titulo: 'Escanear receta',
      subtitulo: 'Toma una foto y llenamos los datos por ti',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          TarjetaConTitulo(
            titulo: _texto == null ? '¿Cómo funciona?' : 'Escanear otra receta',
            icono: Icons.document_scanner_rounded,
            children: [
              if (_texto == null) ...[
                Text(
                  'Toma la foto con buena luz, con la receta derecha y completa. Funciona mejor con '
                  'recetas impresas; la letra a mano puede no leerse bien.',
                  style: Tema.cuerpo(tamano: 14.5),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: c.verde),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('La foto se lee en tu teléfono y no se guarda ni se envía a internet.',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                  ),
                ]),
                const SizedBox(height: 12),
              ],
              if (_leyendo)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Column(children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 10),
                    Text('Leyendo la receta…'),
                  ]),
                )
              else if (OcrReceta.disponible) ...[
                BotonPrimario(
                  texto: 'Tomar foto',
                  icono: Icons.photo_camera_rounded,
                  onPressed: () => _escanear(camara: true),
                ),
                const SizedBox(height: 8),
                BotonSecundario(
                  texto: 'Elegir de la galería',
                  icono: Icons.photo_library_outlined,
                  onPressed: () => _escanear(camara: false),
                ),
              ] else
                Text('La lectura con cámara está disponible en Android y iPhone.',
                    style: Tema.cuerpo(color: c.textoSuave)),
              if (!_leyendo)
                Center(
                  child: TextButton.icon(
                    onPressed: _pegarTexto,
                    icon: const Icon(Icons.keyboard_rounded, size: 18),
                    label: const Text('Escribir o pegar el texto'),
                  ),
                ),
            ],
          ),
          if (_texto != null && _detectados.isEmpty)
            MediTarjeta(
              color: c.ambarSuave,
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('No encontramos medicamentos', style: Tema.subtitulo(tamano: 16)),
                const SizedBox(height: 4),
                Text(
                  _texto!.trim().isEmpty
                      ? 'No se pudo leer texto en la foto. Intenta con más luz y más cerca.'
                      : 'Leímos texto, pero no reconocimos medicamentos con dosis u horario. '
                          'Puedes agregarlos a mano.',
                  style: Tema.cuerpo(tamano: 14),
                ),
                const SizedBox(height: 10),
                BotonSecundario(
                  texto: 'Agregar a mano',
                  icono: Icons.edit_rounded,
                  onPressed: () => Navigator.of(context).pushReplacementNamed(rutaNuevaMedicina),
                ),
              ]),
            ),
          if (_detectados.isNotEmpty) ...[
            SeccionTitulo(
              _detectados.length == 1 ? 'Encontramos 1 medicamento' : 'Encontramos ${_detectados.length} medicamentos',
              icono: Icons.medication_rounded,
            ),
            MediTarjeta(
              color: c.azulSuave,
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Icon(Icons.fact_check_outlined, color: c.azul),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Revisa cada dato con tu receta antes de guardar. MediHora no cambia lo que '
                    'indicó tu médico.',
                    style: Tema.cuerpo(tamano: 13.5),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < _detectados.length; i++)
              _Tarjeta(
                d: _detectados[i],
                agregado: _agregados.contains(i),
                yaRegistrado: yaTiene.contains(_detectados[i].nombre.toLowerCase()),
                onAgregar: () => _agregar(i),
              ),
          ],
          if (_texto != null && _texto!.trim().isNotEmpty)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('Ver el texto que se leyó', style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                children: [
                  SelectableText(_texto!, style: Tema.cuerpo(tamano: 13)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.d, required this.agregado, required this.yaRegistrado, required this.onAgregar});

  final MedicamentoDetectado d;
  final bool agregado;
  final bool yaRegistrado;
  final VoidCallback onAgregar;

  String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : (v == 0.5 ? '½' : v.toString());

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget dato(IconData icono, String texto, {bool falta = false}) => Pastilla(
          texto: texto,
          icono: icono,
          color: falta ? c.ambar : c.primarioOscuro,
          fondo: falta ? c.ambarSuave : c.primarioSuave,
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MediTarjeta(
        padding: const EdgeInsets.all(16),
        bordeColor: agregado ? c.verde.withAlpha(120) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(d.nombre, style: Tema.subtitulo(tamano: 18))),
              if (agregado) Pastilla(texto: 'Agregado', icono: Icons.check_rounded, color: c.verde, fondo: c.verdeSuave),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              d.cantidad != null && d.unidad != null
                  ? dato(Icons.medication_outlined, '${_num(d.cantidad!)} ${d.unidad}')
                  : dato(Icons.help_outline_rounded, 'Falta la dosis', falta: true),
              d.cadaHoras != null
                  ? dato(Icons.schedule_rounded, d.cadaHoras == 24 ? 'Una vez al día' : 'Cada ${d.cadaHoras} horas')
                  : dato(Icons.help_outline_rounded,
                      d.frecuenciaNoSoportada == null ? 'Falta la frecuencia' : 'Revisar: ${d.frecuenciaNoSoportada}',
                      falta: true),
              if (d.continuo)
                dato(Icons.all_inclusive_rounded, 'Uso continuo')
              else if (d.dias != null)
                dato(Icons.event_available_rounded, '${d.dias} ${d.dias == 1 ? 'día' : 'días'}')
              else
                dato(Icons.help_outline_rounded, 'Falta la duración', falta: true),
              if (d.indicacion != null && d.indicacion != IndicacionAlimento.indistinto)
                dato(Icons.restaurant_rounded, d.indicacion!.etiqueta),
              if (d.horaSugerida != null)
                dato(Icons.wb_twilight_rounded, d.horaSugerida! >= 19 ? 'En la noche' : 'En la mañana'),
            ]),
            const SizedBox(height: 8),
            Text('Dice: "${d.textoOriginal.replaceAll('\n', ' · ')}"',
                maxLines: 3, overflow: TextOverflow.ellipsis, style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
            if (yaRegistrado && !agregado)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Ya tienes una medicina con este nombre.', style: Tema.cuerpo(color: c.ambar, tamano: 13)),
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: agregado
                  ? TextButton(onPressed: onAgregar, child: const Text('Agregar otra vez'))
                  : FilledButton.icon(
                      onPressed: onAgregar,
                      icon: const Icon(Icons.edit_note_rounded),
                      label: const Text('Revisar y agregar'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
