
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../domain/value_objects/reporte_salud.dart';
import '../presentation/app_scope.dart';
import '../presentation/exportar_pdf.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// "Exportar mis datos": el paciente elige periodo y secciones y obtiene un PDF
/// para ver, guardar, imprimir o compartir con su médico.
class ExportarDatosScreen extends StatefulWidget {
  /// Crea [ExportarDatosScreen] con los datos indicados.
  const ExportarDatosScreen({super.key});

  @override
  State<ExportarDatosScreen> createState() => _ExportarDatosScreenState();
}

class _ExportarDatosScreenState extends State<ExportarDatosScreen> {
  OpcionesReporte _opciones = const OpcionesReporte();
  bool _generando = false;

  /// Si viene un id, un profesional genera el reporte de su paciente.
  String? get _pacienteId {
    final a = ModalRoute.of(context)?.settings.arguments;
    return a is String ? a : null;
  }

  Future<Uint8List?> _crearPdf() async {
    final app = AppScope.leer(context);
    final reporte = app.reporteDeSalud(_opciones, _pacienteId);
    if (reporte == null) return null;
    setState(() => _generando = true);
    try {
      return await ExportadorPdf.crear(reporte);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo crear el PDF. Inténtalo de nuevo.')),
        );
      }
      return null;
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  Future<void> _verPdf() async {
    final app = AppScope.leer(context);
    final reporte = app.reporteDeSalud(_opciones, _pacienteId);
    final bytes = await _crearPdf();
    if (bytes == null || reporte == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _VistaPreviaPdf(bytes: bytes, nombre: reporte.nombreArchivo),
    ));
  }

  Future<void> _compartir() async {
    final app = AppScope.leer(context);
    final reporte = app.reporteDeSalud(_opciones, _pacienteId);
    final bytes = await _crearPdf();
    if (bytes == null || reporte == null) return;
    await Printing.sharePdf(
      bytes: bytes,
      filename: reporte.nombreArchivo,
      subject: 'Reporte de salud de ${reporte.paciente.nombre} (MediHora)',
    );
  }

  Future<void> _copiarJson() async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: app.exportacionDatos));
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Copiamos tus datos en formato JSON.')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final reporte = app.reporteDeSalud(_opciones, _pacienteId);
    final s = reporte?.resumen;
    final ocupado = _generando || reporte == null;

    return MediPagina(
      ancho: 760,
      titulo: _pacienteId == null ? 'Exportar mis datos' : 'Reporte del paciente',
      subtitulo: _pacienteId == null
          ? 'Un PDF con tu tratamiento para tu médico o para guardarlo'
          : 'PDF con el tratamiento y el cumplimiento de ${reporte?.paciente.nombre ?? 'tu paciente'}',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          // Vista previa del resumen.
          MediTarjeta(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AnilloProgreso(
                  valor: s == null || s.programadas == 0 ? 0 : s.cumplimiento / 100,
                  tamano: 92,
                  grosor: 10,
                  color: _colorPct(c, s?.cumplimiento),
                  child: Text(
                    s == null || s.programadas == 0 ? '-' : '${s.cumplimiento.round()}%',
                    style: Tema.subtitulo(tamano: 20).copyWith(color: _colorPct(c, s?.cumplimiento)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_opciones.periodo.etiqueta, style: Tema.subtitulo(tamano: 17)),
                      if (reporte != null)
                        Text('${_f(reporte.desde)} al ${_f(reporte.hasta)}',
                            style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
                      const SizedBox(height: 8),
                      if (s == null || s.programadas == 0)
                        Text('Aún no hay dosis en este periodo.', style: Tema.cuerpo(tamano: 14.5))
                      else
                        Wrap(spacing: 8, runSpacing: 6, children: [
                          _pastilla(c.verde, c.verdeSuave, '${s.tomadas} tomadas'),
                          if (s.omitidas > 0) _pastilla(c.rojo, c.rojoSuave, '${s.omitidas} omitidas'),
                          if (s.sinRegistrar > 0) _pastilla(c.ambar, c.ambarSuave, '${s.sinRegistrar} sin registrar'),
                          _pastilla(c.primario, c.primarioSuave, '${reporte!.medicamentos.where((m) => m.activo).length} medicamentos activos'),
                        ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Periodo.
          MediTarjeta(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tituloTarjeta(c, Icons.date_range_outlined, 'Periodo'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in PeriodoReporte.values)
                      ChoiceChip(
                        label: Text(p.corta),
                        selected: _opciones.periodo == p,
                        onSelected: (_) => setState(() => _opciones = _opciones.copiarCon(periodo: p)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Secciones.
          MediTarjeta(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tituloTarjeta(c, Icons.checklist_rounded, 'Qué incluir'),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4, right: 8),
                  child: Text('El resumen de cumplimiento y tus datos básicos siempre aparecen.',
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                ),
                for (final sec in SeccionReporte.values)
                  CheckboxListTile(
                    contentPadding: const EdgeInsets.only(right: 4),
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _opciones.incluye(sec),
                    title: Text(sec.etiqueta, style: Tema.cuerpo(tamano: 15).copyWith(fontWeight: FontWeight.w600)),
                    subtitle: Text(sec.descripcion, style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                    onChanged: (v) => setState(() {
                      final nuevas = {..._opciones.secciones};
                      v == true ? nuevas.add(sec) : nuevas.remove(sec);
                      _opciones = _opciones.copiarCon(secciones: nuevas);
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (_generando)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(),
            ),
          BotonPrimario(
            texto: 'Ver PDF',
            icono: Icons.picture_as_pdf_outlined,
            onPressed: ocupado ? null : _verPdf,
          ),
          const SizedBox(height: 10),
          BotonSecundario(
            texto: 'Compartir o guardar PDF',
            icono: Icons.ios_share_rounded,
            onPressed: ocupado ? null : _compartir,
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            color: c.primarioSuave,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, color: c.primario, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'El PDF se crea en tu teléfono y contiene información de salud. '
                    'Solo sale de aquí si tú lo compartes. No incluye tu contraseña.',
                    style: Tema.cuerpo(tamano: 13.5),
                  ),
                ),
              ],
            ),
          ),
          if (_pacienteId == null) ...[
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: _copiarJson,
              icon: const Icon(Icons.data_object_rounded, size: 18),
              label: const Text('Copiar datos en formato JSON (avanzado)'),
            ),
          ),
          ],
        ],
      ),
    );
  }

  static String _f(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Widget _tituloTarjeta(TemaColores c, IconData icono, String texto) => Row(
        children: [
          Icon(icono, color: c.primario, size: 22),
          const SizedBox(width: 8),
          Text(texto, style: Tema.subtitulo(tamano: 16.5)),
        ],
      );

  Widget _pastilla(Color color, Color fondo, String texto) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
        child: Text(texto, style: Tema.etiqueta(color: color)),
      );

  Color _colorPct(TemaColores c, double? v) {
    if (v == null) return c.textoSuave;
    if (v >= 90) return c.verde;
    if (v >= 60) return c.ambar;
    return c.rojo;
  }
}

/// Vista previa con botones para imprimir, guardar y compartir.
class _VistaPreviaPdf extends StatelessWidget {
  const _VistaPreviaPdf({required this.bytes, required this.nombre});

  final Uint8List bytes;
  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vista previa del reporte'),
        actions: [
          IconButton(
            tooltip: 'Compartir o guardar',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => Printing.sharePdf(bytes: bytes, filename: nombre),
          ),
        ],
      ),
      body: PdfPreview(
        build: (_) async => bytes,
        initialPageFormat: PdfPageFormat.letter,
        pdfFileName: nombre,
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
      ),
    );
  }
}
