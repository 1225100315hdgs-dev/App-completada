import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/value_objects/reporte_salud.dart';

/// Convierte un [ReporteSalud] en un PDF tamaño carta/A4 con el estilo de MediHora.
///
/// Es Dart puro (paquete `pdf`): no depende de Flutter, así que también se prueba
/// en las pruebas automáticas. Las fuentes llegan como bytes TTF para que los
/// acentos y la ñ se vean bien (Fira Sans, licencia OFL, en assets/fonts).
class GeneradorReportePdf {
  /// Crea [GeneradorReportePdf] con los datos indicados.
  GeneradorReportePdf({required ByteData fuente, required ByteData fuenteNegrita})
      : _normal = pw.Font.ttf(fuente),
        _negrita = pw.Font.ttf(fuenteNegrita);

  final pw.Font _normal;
  final pw.Font _negrita;

  // Colores de la app (tema claro).
  static final _primario = PdfColor.fromInt(0xFF0E8A8F);
  static final _primarioOscuro = PdfColor.fromInt(0xFF075E62);
  static final _primarioSuave = PdfColor.fromInt(0xFFDDF3F3);
  static final _texto = PdfColor.fromInt(0xFF14202B);
  static final _suave = PdfColor.fromInt(0xFF5B6B79);
  static final _borde = PdfColor.fromInt(0xFFE1E8EE);
  static final _fondo = PdfColor.fromInt(0xFFF4F7FA);
  static final _verde = PdfColor.fromInt(0xFF15803D);
  static final _verdeSuave = PdfColor.fromInt(0xFFE3F5E9);
  static final _ambar = PdfColor.fromInt(0xFFB45309);
  static final _ambarSuave = PdfColor.fromInt(0xFFFEF1DC);
  static final _rojo = PdfColor.fromInt(0xFFDC2626);
  static final _rojoSuave = PdfColor.fromInt(0xFFFDE8E8);
  static final _azul = PdfColor.fromInt(0xFF2563EB);
  static final _azulSuave = PdfColor.fromInt(0xFFE3ECFD);
  static final _violeta = PdfColor.fromInt(0xFF7C3AED);
  static final _violetaSuave = PdfColor.fromInt(0xFFEFE7FD);

  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  static const _mesesLargos = [
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  static String _dos(int n) => n.toString().padLeft(2, '0');
  static String _fecha(DateTime d) => '${d.day} ${_meses[d.month - 1]} ${d.year}';
  static String _fechaLarga(DateTime d) => '${d.day} de ${_mesesLargos[d.month - 1]} de ${d.year}';
  static String _fechaCorta(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';
  static String _hora(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${_dos(d.minute)} ${d.hour < 12 ? 'a. m.' : 'p. m.'}';
  }

  static String _pct(double v) => '${v.round()} %';

  static PdfColor _colorPct(double? v) {
    if (v == null) return _borde;
    if (v >= 90) return _verde;
    if (v >= 60) return _ambar;
    return _rojo;
  }

  static PdfColor _suaveDe(PdfColor c) {
    if (c == _verde) return _verdeSuave;
    if (c == _ambar) return _ambarSuave;
    if (c == _rojo) return _rojoSuave;
    return _fondo;
  }

  pw.TextStyle _estilo({double size = 9.5, bool negrita = false, PdfColor? color, double? alto}) =>
      pw.TextStyle(
        font: negrita ? _negrita : _normal,
        fontBold: _negrita,
        fontSize: size,
        color: color ?? _texto,
        lineSpacing: alto,
      );

  /// Genera el documento.
  Future<Uint8List> generar(ReporteSalud r) async {
    final doc = pw.Document(
      title: 'Reporte de salud - ${r.paciente.nombre}',
      author: 'MediHora',
      creator: 'MediHora',
      subject: 'Seguimiento de medicamentos',
      theme: pw.ThemeData.withFont(base: _normal, bold: _negrita),
    );

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 34),
        ),
        header: (ctx) => ctx.pageNumber == 1 ? pw.SizedBox() : _encabezadoCorto(r),
        footer: (ctx) => _pie(ctx),
        build: (ctx) => [
          _portada(r),
          pw.SizedBox(height: 14),
          _tarjetaResumen(r),
          pw.SizedBox(height: 14),
          _grafica(r),
          if (r.opciones.incluye(SeccionReporte.medicamentos)) ..._medicamentos(r),
          if (r.opciones.incluye(SeccionReporte.historial)) ..._historial(r),
          if (r.opciones.incluye(SeccionReporte.observaciones)) ..._observaciones(r),
          if (r.opciones.incluye(SeccionReporte.agua)) ..._agua(r),
          if (r.opciones.incluye(SeccionReporte.comidas)) ..._comidas(r),
          if (r.opciones.incluye(SeccionReporte.red)) ..._red(r),
          if (r.opciones.incluye(SeccionReporte.progreso) && r.progreso != null) ..._progreso(r.progreso!),
          pw.SizedBox(height: 16),
          _aviso(r),
        ],
      ),
    );
    return doc.save();
  }

  // ---------------- Encabezados y pie ----------------

  pw.Widget _logo({double tam = 26}) => pw.Container(
        width: tam,
        height: tam,
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(tam * 0.28),
        ),
        alignment: pw.Alignment.center,
        child: pw.Text('M', style: _estilo(size: tam * 0.55, negrita: true, color: _primario)),
      );

  pw.Widget _portada(ReporteSalud r) {
    final p = r.paciente;
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(18, 16, 18, 16),
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(colors: [_primarioOscuro, _primario]),
          borderRadius: pw.BorderRadius.circular(12),
        ),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
          _logo(tam: 34),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('MediHora', style: _estilo(size: 11, negrita: true, color: PdfColors.white)),
              pw.SizedBox(height: 2),
              pw.Text('Reporte de salud y tratamiento',
                  style: _estilo(size: 18, negrita: true, color: PdfColors.white)),
            ]),
          ),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text(r.opciones.periodo.etiqueta, style: _estilo(size: 10, negrita: true, color: PdfColors.white)),
            pw.SizedBox(height: 2),
            pw.Text('${_fecha(r.desde)} - ${_fecha(r.hasta)}',
                style: _estilo(size: 9, color: _primarioSuave)),
          ]),
        ]),
      ),
      pw.SizedBox(height: 10),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _borde),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Row(children: [
          _dato('Paciente', p.nombre, flex: 3),
          _dato('Edad', p.edad == null ? '-' : '${p.edad} años'),
          _dato('Correo', p.correo, flex: 3),
          _dato('Generado', '${_fechaCorta(r.generadoEn)}\n${_hora(r.generadoEn)}', flex: 2),
        ]),
      ),
    ]);
  }

  pw.Widget _dato(String etiqueta, String valor, {int flex = 1}) => pw.Expanded(
        flex: flex,
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(etiqueta.toUpperCase(), style: _estilo(size: 7, negrita: true, color: _suave)),
          pw.SizedBox(height: 2),
          pw.Text(valor, style: _estilo(size: 10, negrita: true)),
        ]),
      );

  pw.Widget _encabezadoCorto(ReporteSalud r) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 10),
        padding: const pw.EdgeInsets.only(bottom: 6),
        decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _borde))),
        child: pw.Row(children: [
          pw.Text('MediHora', style: _estilo(size: 9, negrita: true, color: _primario)),
          pw.Text('  ·  Reporte de ${r.paciente.nombre}', style: _estilo(size: 9, color: _suave)),
          pw.Spacer(),
          pw.Text('${_fecha(r.desde)} - ${_fecha(r.hasta)}', style: _estilo(size: 9, color: _suave)),
        ]),
      );

  pw.Widget _pie(pw.Context ctx) => pw.Container(
        margin: const pw.EdgeInsets.only(top: 8),
        padding: const pw.EdgeInsets.only(top: 6),
        decoration: pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _borde))),
        child: pw.Row(children: [
          pw.Expanded(
            child: pw.Text(
              'Documento personal con información de salud. Compártelo solo con quien tú decidas.',
              style: _estilo(size: 7.5, color: _suave),
            ),
          ),
          pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}', style: _estilo(size: 7.5, color: _suave)),
        ]),
      );

  // ---------------- Resumen ----------------

  pw.Widget _tarjetaResumen(ReporteSalud r) {
    final s = r.resumen;
    if (s.programadas == 0) {
      return _cajaVacia('Todavía no hay dosis programadas en este periodo.');
    }
    final c = _colorPct(s.cumplimiento);
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      // Círculo grande de cumplimiento.
      pw.Container(
        width: 150,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(color: _suaveDe(c), borderRadius: pw.BorderRadius.circular(12)),
        child: pw.Column(children: [
          pw.Text('CUMPLIMIENTO', style: _estilo(size: 7.5, negrita: true, color: c)),
          pw.SizedBox(height: 6),
          pw.SizedBox(
            width: 92,
            height: 92,
            child: pw.Stack(alignment: pw.Alignment.center, children: [
              pw.SizedBox(
                width: 92,
                height: 92,
                child: pw.CircularProgressIndicator(
                  value: (s.cumplimiento / 100).clamp(0, 1).toDouble(),
                  color: c,
                  backgroundColor: PdfColors.white,
                  strokeWidth: 9,
                ),
              ),
              pw.Text(_pct(s.cumplimiento), style: _estilo(size: 22, negrita: true, color: c)),
            ]),
          ),
          pw.SizedBox(height: 6),
          pw.Text('${s.tomadas} de ${s.programadas} dosis',
              style: _estilo(size: 9, negrita: true), textAlign: pw.TextAlign.center),
          pw.Text(_frase(s.cumplimiento), style: _estilo(size: 8, color: _suave), textAlign: pw.TextAlign.center),
        ]),
      ),
      pw.SizedBox(width: 10),
      pw.Expanded(
        child: pw.Column(children: [
          pw.Row(children: [
            _kpi('Tomadas', '${s.tomadas}', _verde),
            pw.SizedBox(width: 8),
            _kpi('Omitidas', '${s.omitidas}', _rojo),
            pw.SizedBox(width: 8),
            _kpi('Sin registrar', '${s.sinRegistrar}', _ambar),
          ]),
          pw.SizedBox(height: 8),
          pw.Row(children: [
            _kpi('A tiempo (±30 min)', s.tomadas == 0 ? '-' : _pct(s.puntualidad), _azul),
            pw.SizedBox(width: 8),
            _kpi('Días completos', '${s.diasCompletos} de ${s.diasConTomas}', _primario),
            pw.SizedBox(width: 8),
            _kpi('Racha', '${s.rachaActual} ${s.rachaActual == 1 ? 'día' : 'días'}', _violeta,
                pie: 'Mejor: ${s.mejorRacha}'),
          ]),
        ]),
      ),
    ]);
  }

  static String _frase(double v) {
    if (v >= 90) return 'Excelente constancia';
    if (v >= 75) return 'Buen seguimiento';
    if (v >= 50) return 'Hay días por mejorar';
    return 'Conviene revisar los horarios';
  }

  pw.Widget _kpi(String etiqueta, String valor, PdfColor color, {String? pie}) => pw.Expanded(
        child: pw.Container(
          height: 64,
          padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _borde),
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Row(children: [
              pw.Container(
                width: 7,
                height: 7,
                decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
              ),
              pw.SizedBox(width: 5),
              pw.Expanded(child: pw.Text(etiqueta, style: _estilo(size: 8, color: _suave))),
            ]),
            pw.SizedBox(height: 4),
            pw.Text(valor, style: _estilo(size: 15, negrita: true)),
            if (pie != null) pw.Text(pie, style: _estilo(size: 7.5, color: _suave)),
          ]),
        ),
      );

  // ---------------- Gráfica ----------------

  pw.Widget _grafica(ReporteSalud r) {
    final puntos = r.grafica;
    if (puntos.isEmpty || r.resumen.programadas == 0) return pw.SizedBox();
    const alto = 90.0;
    final muchas = puntos.length > 16;
    return _seccionCaja(
      r.graficaSemanal ? 'Cumplimiento por semana' : 'Cumplimiento por día',
      pw.Column(children: [
        pw.SizedBox(
          height: alto + 14,
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            // Escala.
            pw.SizedBox(
              width: 26,
              height: alto + 14,
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('100 %', style: _estilo(size: 6.5, color: _suave)),
                  pw.Text('50 %', style: _estilo(size: 6.5, color: _suave)),
                  pw.Text('0 %', style: _estilo(size: 6.5, color: _suave)),
                ],
              ),
            ),
            pw.SizedBox(width: 4),
            for (final p in puntos)
              pw.Expanded(
                child: pw.Padding(
                  padding: pw.EdgeInsets.symmetric(horizontal: muchas ? 1 : 3),
                  child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
                    if (!muchas && p.porcentaje != null)
                      pw.Text('${p.porcentaje!.round()}', style: _estilo(size: 6.5, color: _suave)),
                    pw.Container(
                      height: p.porcentaje == null ? 2 : (alto * p.porcentaje! / 100).clamp(2, alto).toDouble(),
                      decoration: pw.BoxDecoration(
                        color: _colorPct(p.porcentaje),
                        borderRadius: const pw.BorderRadius.vertical(top: pw.Radius.circular(2)),
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        pw.SizedBox(height: 3),
        pw.Row(children: [
          pw.SizedBox(width: 30),
          for (var i = 0; i < puntos.length; i++)
            pw.Expanded(
              child: pw.Text(
                // Con muchas barras se rotula una de cada varias.
                (!muchas || i % ((puntos.length / 8).ceil()) == 0) ? puntos[i].etiqueta : '',
                style: _estilo(size: 6.5, color: _suave),
                textAlign: pw.TextAlign.center,
                maxLines: 1,
              ),
            ),
        ]),
        pw.SizedBox(height: 6),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
          _leyenda(_verde, '90 % o más'),
          _leyenda(_ambar, '60 a 89 %'),
          _leyenda(_rojo, 'Menos de 60 %'),
          _leyenda(_borde, 'Sin dosis'),
        ]),
      ]),
    );
  }

  pw.Widget _leyenda(PdfColor c, String t) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 6),
        child: pw.Row(children: [
          pw.Container(width: 8, height: 8, decoration: pw.BoxDecoration(color: c, borderRadius: pw.BorderRadius.circular(2))),
          pw.SizedBox(width: 3),
          pw.Text(t, style: _estilo(size: 7, color: _suave)),
        ]),
      );

  // ---------------- Secciones ----------------

  pw.Widget _titulo(String texto, {String? detalle, PdfColor? color}) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 7),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Container(width: 4, height: 15, color: color ?? _primario),
          pw.SizedBox(width: 7),
          pw.Text(texto, style: _estilo(size: 13, negrita: true)),
          if (detalle != null) ...[
            pw.SizedBox(width: 8),
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 1),
              child: pw.Text(detalle, style: _estilo(size: 8.5, color: _suave)),
            ),
          ],
        ]),
      );

  pw.Widget _seccionCaja(String titulo, pw.Widget hijo) => pw.Container(
        padding: const pw.EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: _borde),
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(titulo, style: _estilo(size: 10, negrita: true)),
          pw.SizedBox(height: 8),
          hijo,
        ]),
      );

  pw.Widget _cajaVacia(String texto) => pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(color: _fondo, borderRadius: pw.BorderRadius.circular(8)),
        child: pw.Text(texto, style: _estilo(size: 9, color: _suave)),
      );

  /// Tabla con encabezado que se repite en cada página y filas alternadas.
  pw.Widget _tabla(
    List<String> encabezados,
    List<List<pw.Widget>> filas, {
    required Map<int, pw.TableColumnWidth> anchos,
  }) {
    return pw.Table(
      columnWidths: anchos,
      border: pw.TableBorder(horizontalInside: pw.BorderSide(color: _borde, width: 0.6)),
      children: [
        pw.TableRow(
          repeat: true,
          decoration: pw.BoxDecoration(color: _primarioSuave),
          children: [
            for (final e in encabezados)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: pw.Text(e, style: _estilo(size: 8, negrita: true, color: _primarioOscuro)),
              ),
          ],
        ),
        for (var i = 0; i < filas.length; i++)
          pw.TableRow(
            verticalAlignment: pw.TableCellVerticalAlignment.middle,
            decoration: i.isOdd ? pw.BoxDecoration(color: _fondo) : null,
            children: [
              for (final c in filas[i])
                pw.Padding(padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5), child: c),
            ],
          ),
      ],
    );
  }

  pw.Widget _celda(String t, {bool negrita = false, PdfColor? color, double size = 8.5}) =>
      pw.Text(t, style: _estilo(size: size, negrita: negrita, color: color));

  /// Barra de avance (0 a 1) hecha con proporciones.
  pw.Widget _barra(double avance, PdfColor color) {
    final lleno = (avance.clamp(0.0, 1.0) * 100).round();
    return pw.Container(
      height: 6,
      decoration: pw.BoxDecoration(color: _borde, borderRadius: pw.BorderRadius.circular(3)),
      child: pw.Row(children: [
        if (lleno > 0)
          pw.Expanded(
            flex: lleno,
            child: pw.Container(
              decoration: pw.BoxDecoration(color: color, borderRadius: pw.BorderRadius.circular(3)),
            ),
          ),
        if (lleno < 100) pw.Expanded(flex: 100 - lleno, child: pw.SizedBox()),
      ]),
    );
  }

  /// Etiqueta de color que ocupa solo el ancho de su texto.
  pw.Widget _chip(String t, PdfColor color, PdfColor fondo) => pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: pw.BoxDecoration(color: fondo, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Text(t, style: _estilo(size: 7.5, negrita: true, color: color)),
          ),
        ],
      );

  List<pw.Widget> _medicamentos(ReporteSalud r) {
    final activos = r.medicamentos.where((m) => m.activo).length;
    return [
      _titulo('Medicamentos', detalle: '$activos activos de ${r.medicamentos.length}'),
      if (r.medicamentos.isEmpty)
        _cajaVacia('No hay medicamentos registrados.')
      else
        _tabla(
          ['Medicamento', 'Dosis', 'Horario', 'Duración', 'Cumplimiento', 'Estado'],
          [
            for (final m in r.medicamentos)
              [
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  _celda(m.nombre, negrita: true, size: 9),
                  if (m.indicacion != null) _celda(m.indicacion!, color: _suave, size: 7.5),
                  if (m.notas != null) _celda(m.notas!, color: _suave, size: 7.5),
                ]),
                _celda(m.dosis),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  _celda(m.horarios),
                  _celda(m.frecuencia, color: _suave, size: 7.5),
                ]),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  _celda(m.duracion),
                  _celda(
                    m.fin == null ? 'Desde ${_fechaCorta(m.inicio)}' : '${_fechaCorta(m.inicio)} al ${_fechaCorta(m.fin!)}',
                    color: _suave,
                    size: 7.5,
                  ),
                  if (m.existencias != null) _celda('Quedan ${m.existencias}', color: _suave, size: 7.5),
                ]),
                m.cumplimiento == null
                    ? _celda('Sin dosis', color: _suave)
                    : pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                        _celda(_pct(m.cumplimiento!), negrita: true, color: _colorPct(m.cumplimiento)),
                        _celda('${m.tomadas}/${m.programadas} dosis', color: _suave, size: 7.5),
                      ]),
                m.activo ? _chip('Activo', _verde, _verdeSuave) : _chip('Suspendido', _suave, _fondo),
              ],
          ],
          anchos: const {
            0: pw.FlexColumnWidth(2.6),
            1: pw.FlexColumnWidth(1.3),
            2: pw.FlexColumnWidth(1.8),
            3: pw.FlexColumnWidth(2.1),
            4: pw.FlexColumnWidth(1.4),
            5: pw.FlexColumnWidth(1.2),
          },
        ),
    ];
  }

  List<pw.Widget> _historial(ReporteSalud r) {
    return [
      _titulo('Historial de tomas', detalle: '${r.resumen.programadas} dosis en el periodo'),
      if (r.tomas.isEmpty)
        _cajaVacia('No hay dosis en este periodo.')
      else ...[
        _tabla(
          ['Fecha', 'Horario', 'Medicamento', 'Estado', 'Registro'],
          [
            for (final t in r.tomas)
              [
                _celda(_fechaCorta(t.programada)),
                _celda(_hora(t.programada)),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  _celda(t.medicamento, negrita: true),
                  _celda(t.dosis, color: _suave, size: 7.5),
                ]),
                switch (t.estado) {
                  EstadoDosisReporte.tomada => _chip('Tomada', _verde, _verdeSuave),
                  EstadoDosisReporte.omitida => _chip('Omitida', _rojo, _rojoSuave),
                  EstadoDosisReporte.sinRegistrar => _chip('Sin registrar', _ambar, _ambarSuave),
                },
                _celda(_registro(t), color: _suave, size: 7.5),
              ],
          ],
          anchos: const {
            0: pw.FlexColumnWidth(1.3),
            1: pw.FlexColumnWidth(1.2),
            2: pw.FlexColumnWidth(2.6),
            3: pw.FlexColumnWidth(1.3),
            4: pw.FlexColumnWidth(2.2),
          },
        ),
        if (r.tomasOmitidasPorLimite > 0)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: _cajaVacia(
                'Se muestran las ${r.tomas.length} dosis más recientes. Hay ${r.tomasOmitidasPorLimite} '
                'más antiguas que no caben; elige un periodo más corto para verlas.'),
          ),
      ],
    ];
  }

  static String _registro(FilaTomaReporte t) {
    final en = t.registradaEn;
    if (t.estado == EstadoDosisReporte.sinRegistrar || en == null) return '-';
    final mismaFecha = en.year == t.programada.year && en.month == t.programada.month && en.day == t.programada.day;
    final cuando = mismaFecha ? _hora(en) : '${_fechaCorta(en)} ${_hora(en)}';
    if (t.estado == EstadoDosisReporte.omitida) return 'Marcada $cuando';
    final d = t.diferenciaMinutos!;
    final nota = d.abs() <= 30 ? 'a tiempo' : (d > 0 ? '${_duracion(d)} tarde' : '${_duracion(-d)} antes');
    return '$cuando · $nota${t.corregida ? ' (corregida)' : ''}';
  }

  static String _duracion(int min) {
    if (min < 60) return '$min min';
    final h = min ~/ 60;
    final m = min % 60;
    if (h >= 24) return '${h ~/ 24} d';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  List<pw.Widget> _observaciones(ReporteSalud r) => [
        _titulo('Observaciones del profesional', color: _azul),
        if (r.observaciones.isEmpty)
          _cajaVacia('No hay observaciones en este periodo.')
        else
          for (final o in r.observaciones)
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 6),
              padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: pw.BoxDecoration(
                color: _azulSuave,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Row(children: [
                  pw.Text(o.profesional, style: _estilo(size: 9, negrita: true, color: _azul)),
                  if (o.medicamento != null)
                    pw.Text('  ·  ${o.medicamento}', style: _estilo(size: 8.5, color: _suave)),
                  pw.Spacer(),
                  pw.Text(_fechaCorta(o.fecha), style: _estilo(size: 8, color: _suave)),
                ]),
                pw.SizedBox(height: 3),
                pw.Text(o.texto, style: _estilo(size: 9, alto: 2)),
              ]),
            ),
      ];

  List<pw.Widget> _agua(ReporteSalud r) {
    final cumplidos = r.agua.where((a) => a.cumplida).length;
    final promedio = r.agua.isEmpty ? 0 : r.agua.fold<int>(0, (s, a) => s + a.consumidoMl) ~/ r.agua.length;
    return [
      _titulo('Consumo de agua', color: _azul,
          detalle: r.agua.isEmpty ? null : 'Meta diaria ${r.metaAguaMl} ml · promedio $promedio ml · $cumplidos de ${r.agua.length} días con meta'),
      if (r.agua.isEmpty)
        _cajaVacia('No registraste agua en este periodo.')
      else
        _tabla(
          ['Fecha', 'Consumo', 'Meta', 'Avance'],
          [
            for (final a in r.agua)
              [
                _celda(_fechaCorta(a.fecha)),
                _celda('${a.consumidoMl} ml (${(a.consumidoMl / 250).toStringAsFixed(a.consumidoMl % 250 == 0 ? 0 : 1)} vasos)'),
                _celda('${a.metaMl} ml', color: _suave),
                pw.Row(children: [
                  pw.Expanded(child: _barra(a.metaMl <= 0 ? 0.0 : a.consumidoMl / a.metaMl, a.cumplida ? _verde : _azul)),
                  pw.SizedBox(width: 6),
                  pw.Text(a.cumplida ? 'Meta' : '${(a.consumidoMl * 100 / (a.metaMl == 0 ? 1 : a.metaMl)).round()} %',
                      style: _estilo(size: 7.5, negrita: a.cumplida, color: a.cumplida ? _verde : _suave)),
                ]),
              ],
          ],
          anchos: const {
            0: pw.FlexColumnWidth(1.2),
            1: pw.FlexColumnWidth(1.8),
            2: pw.FlexColumnWidth(1),
            3: pw.FlexColumnWidth(2.2),
          },
        ),
    ];
  }

  List<pw.Widget> _comidas(ReporteSalud r) => [
        _titulo('Comidas registradas', color: _ambar),
        if (r.comidas.isEmpty)
          _cajaVacia('No registraste comidas en este periodo.')
        else
          _tabla(
            ['Fecha', 'Hora', 'Tipo', 'Descripción'],
            [
              for (final c in r.comidas)
                [
                  _celda(_fechaCorta(c.fecha)),
                  _celda(_hora(c.fecha), color: _suave),
                  _celda(c.tipo, negrita: true),
                  _celda(c.descripcion),
                ],
            ],
            anchos: const {
              0: pw.FlexColumnWidth(1.2),
              1: pw.FlexColumnWidth(1.1),
              2: pw.FlexColumnWidth(1.1),
              3: pw.FlexColumnWidth(4),
            },
          ),
      ];

  List<pw.Widget> _red(ReporteSalud r) => [
        _juntos(_titulo('Red de apoyo', color: _violeta), pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Expanded(child: _listaPersonas('Cuidadores', r.cuidadores, 'No hay cuidadores registrados.')),
          pw.SizedBox(width: 10),
          pw.Expanded(child: _listaPersonas('Profesionales de salud', r.profesionales, 'No hay profesionales vinculados.')),
        ])),
      ];

  /// Un título y su contenido en un solo bloque, para que no queden en páginas distintas.
  pw.Widget _juntos(pw.Widget titulo, pw.Widget contenido) => pw.Inseparable(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [titulo, contenido]),
      );

  pw.Widget _listaPersonas(String titulo, List<FilaPersonaReporte> lista, String vacio) => _seccionCaja(
        titulo,
        lista.isEmpty
            ? pw.Text(vacio, style: _estilo(size: 8.5, color: _suave))
            : pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                for (final p in lista)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 7),
                    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text(p.nombre, style: _estilo(size: 9, negrita: true)),
                      pw.Text(p.detalle, style: _estilo(size: 8, color: _suave)),
                      if (p.comparte.isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 3),
                          child: pw.Wrap(spacing: 3, runSpacing: 3, children: [
                            for (final c in p.comparte) _chip(c, _violeta, _violetaSuave),
                          ]),
                        ),
                    ]),
                  ),
              ]),
      );

  List<pw.Widget> _progreso(ProgresoReporte p) => [
        _juntos(_titulo('Progreso y logros', color: _ambar), pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Container(
            width: 150,
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(color: _ambarSuave, borderRadius: pw.BorderRadius.circular(10)),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text('${p.puntos} puntos', style: _estilo(size: 16, negrita: true, color: _ambar)),
              pw.SizedBox(height: 2),
              pw.Text('Nivel ${p.nivel} · ${p.nombreNivel}', style: _estilo(size: 9, negrita: true)),
            ]),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: p.logros.isEmpty
                ? _cajaVacia('Aún no hay insignias desbloqueadas.')
                : pw.Wrap(spacing: 5, runSpacing: 5, children: [
                    for (final l in p.logros)
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: _borde),
                          borderRadius: pw.BorderRadius.circular(8),
                        ),
                        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                          pw.Text(l.titulo, style: _estilo(size: 8.5, negrita: true)),
                          if (l.fecha != null) pw.Text(_fecha(l.fecha!), style: _estilo(size: 7, color: _suave)),
                        ]),
                      ),
                  ]),
          ),
        ])),
      ];

  pw.Widget _aviso(ReporteSalud r) => pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: _fondo,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Este reporte resume lo que registraste en MediHora. No es un diagnóstico ni una '
          'receta, y no sustituye la indicación de tu médico: si tienes dudas sobre tu '
          'tratamiento, consúltalo con tu profesional de salud. Generado el ${_fechaLarga(r.generadoEn)}.',
          style: _estilo(size: 7.5, color: _suave, alto: 1.5),
        ),
      );
}
