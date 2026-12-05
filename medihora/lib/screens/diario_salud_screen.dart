import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/entities/registro_salud.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/kit_v23.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// Diario de salud: síntomas, efectos secundarios y mediciones con gráfica.
/// Argumento opcional: id del paciente (cuando lo abre su profesional, solo lectura).
class DiarioSaludScreen extends StatefulWidget {
  /// Crea [DiarioSaludScreen] con los datos indicados.
  const DiarioSaludScreen({super.key});

  @override
  State<DiarioSaludScreen> createState() => _DiarioSaludScreenState();
}

class _DiarioSaludScreenState extends State<DiarioSaludScreen> {
  TipoRegistroSalud _grafica = TipoRegistroSalud.presion;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final arg = ModalRoute.of(context)?.settings.arguments;
    final pacienteId = arg is String ? arg : app.usuario?.id;
    final propio = pacienteId == app.usuario?.id && app.rol == RolUsuario.paciente;
    final registros = pacienteId == null ? const <RegistroSalud>[] : app.registrosSalud(pacienteId);
    final paciente = pacienteId == null ? null : app.pacientePorId(pacienteId);
    final mediciones = registros.where((r) => r.tipo == _grafica && r.valor != null).toList().reversed.toList();
    final tiposConDatos = {for (final r in registros) if (r.tipo.esMedicion) r.tipo};

    return MediPagina(
      ancho: 860,
      titulo: propio ? 'Mi diario de salud' : 'Diario de salud',
      subtitulo: propio ? 'Lo ven tú y tus profesionales de salud' : paciente?.nombre,
      accionSuperior: const BotonVolver(),
      fab: propio
          ? MediFab(
              texto: 'Anotar',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => const _FormularioRegistro(),
              ),
            )
          : null,
      child: !app.puedeVerDiario(pacienteId ?? '')
          ? const EstadoVacio(icono: Icons.lock_outline, titulo: 'No tienes acceso a este diario')
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                TarjetaConTitulo(
                  titulo: 'Mediciones',
                  icono: Icons.show_chart_rounded,
                  children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      for (final t in TipoRegistroSalud.values.where((t) => t.esMedicion))
                        ChoiceChip(
                          label: Text(t.etiqueta),
                          selected: _grafica == t,
                          avatar: tiposConDatos.contains(t) ? null : const Icon(Icons.remove, size: 14),
                          onSelected: (_) => setState(() => _grafica = t),
                        ),
                    ]),
                    const SizedBox(height: 12),
                    if (mediciones.length < 2)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          mediciones.isEmpty
                              ? 'Aún no hay registros de ${_grafica.etiqueta.toLowerCase()}.'
                              : 'Con dos o más registros verás la gráfica.',
                          style: Tema.cuerpo(color: c.textoSuave),
                        ),
                      )
                    else
                      SizedBox(height: 170, child: _Grafica(registros: mediciones, color: c.primario, color2: c.violeta)),
                    const SizedBox(height: 8),
                    Text(
                      'MediHora solo guarda tus anotaciones; no interpreta los valores. '
                      'Si algo te preocupa, consulta a tu profesional de salud.',
                      style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5),
                    ),
                  ],
                ),
                const SeccionTitulo('Anotaciones', icono: Icons.list_alt_rounded),
                if (registros.isEmpty)
                  const SizedBox(
                    height: 180,
                    child: EstadoVacio(icono: Icons.edit_note_rounded, titulo: 'Sin anotaciones todavía'),
                  ),
                for (final r in registros)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MediTarjeta(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: r.tipo.esMedicion ? c.primarioSuave : c.ambarSuave,
                            child: Icon(_icono(r.tipo), size: 18, color: r.tipo.esMedicion ? c.primario : c.ambar),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.tipo.esMedicion ? '${r.tipo.etiqueta}: ${r.valorTexto}' : r.tipo.etiqueta,
                                    style: Tema.subtitulo(tamano: 15)),
                                if (!r.tipo.esMedicion)
                                  Text('${r.descripcion} · intensidad ${r.intensidad}/5',
                                      style: Tema.cuerpo(tamano: 14)),
                                if (r.medicamentoId != null && app.medicamentoPorId(r.medicamentoId!) != null)
                                  Text('Relacionado con ${app.medicamentoPorId(r.medicamentoId!)!.nombre}',
                                      style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                                Text(fechaHoraTexto(r.fecha), style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
                              ],
                            ),
                          ),
                          if (propio)
                            IconButton(
                              tooltip: 'Eliminar',
                              icon: Icon(Icons.delete_outline_rounded, color: c.textoSuave),
                              onPressed: () => app.eliminarRegistroSalud(r.id),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  static IconData _icono(TipoRegistroSalud t) {
    switch (t) {
      case TipoRegistroSalud.sintoma:
        return Icons.sick_outlined;
      case TipoRegistroSalud.efectoSecundario:
        return Icons.warning_amber_rounded;
      case TipoRegistroSalud.presion:
        return Icons.favorite_border_rounded;
      case TipoRegistroSalud.glucosa:
        return Icons.water_drop_outlined;
      case TipoRegistroSalud.peso:
        return Icons.monitor_weight_outlined;
      case TipoRegistroSalud.temperatura:
        return Icons.thermostat_rounded;
      case TipoRegistroSalud.frecuenciaCardiaca:
        return Icons.monitor_heart_outlined;
    }
  }
}

/// Línea de las mediciones (en presión, dos líneas).
class _Grafica extends StatelessWidget {
  const _Grafica({required this.registros, required this.color, required this.color2});

  final List<RegistroSalud> registros;
  final Color color;
  final Color color2;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return CustomPaint(
      painter: _PintorLinea(registros, color, color2, c.borde, Tema.cuerpo(color: c.textoSuave, tamano: 11)),
      child: const SizedBox.expand(),
    );
  }
}

class _PintorLinea extends CustomPainter {
  _PintorLinea(this.r, this.color, this.color2, this.rejilla, this.texto);

  final List<RegistroSalud> r;
  final Color color;
  final Color color2;
  final Color rejilla;
  final TextStyle texto;

  @override
  void paint(Canvas canvas, Size size) {
    final valores = [for (final x in r) x.valor!, for (final x in r) if (x.valor2 != null) x.valor2!];
    var minimo = valores.reduce(math.min);
    var maximo = valores.reduce(math.max);
    if (maximo - minimo < 1) {
      maximo += 1;
      minimo -= 1;
    }
    const izq = 34.0;
    final ancho = size.width - izq - 6;
    final alto = size.height - 14;
    double y(double v) => alto - (v - minimo) / (maximo - minimo) * (alto - 12) - 6;
    double x(int i) => izq + (r.length == 1 ? ancho / 2 : i * ancho / (r.length - 1));

    final linea = Paint()
      ..color = rejilla
      ..strokeWidth = 1;
    for (final v in [minimo, (minimo + maximo) / 2, maximo]) {
      canvas.drawLine(Offset(izq, y(v)), Offset(size.width, y(v)), linea);
      final tp = TextPainter(text: TextSpan(text: v.round().toString(), style: texto), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(0, y(v) - 7));
    }
    void serie(List<double?> vals, Color col) {
      final p = Paint()
        ..color = col
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      final path = Path();
      var empezado = false;
      for (var i = 0; i < vals.length; i++) {
        final v = vals[i];
        if (v == null) continue;
        final o = Offset(x(i), y(v));
        empezado ? path.lineTo(o.dx, o.dy) : path.moveTo(o.dx, o.dy);
        empezado = true;
        canvas.drawCircle(o, 3.5, Paint()..color = col);
      }
      canvas.drawPath(path, p);
    }

    serie([for (final e in r) e.valor], color);
    if (r.any((e) => e.valor2 != null)) serie([for (final e in r) e.valor2], color2);
  }

  @override
  bool shouldRepaint(covariant _PintorLinea old) => old.r != r;
}

class _FormularioRegistro extends StatefulWidget {
  const _FormularioRegistro();

  @override
  State<_FormularioRegistro> createState() => _FormularioRegistroState();
}

class _FormularioRegistroState extends State<_FormularioRegistro> {
  TipoRegistroSalud _tipo = TipoRegistroSalud.presion;
  final _valor = TextEditingController();
  final _valor2 = TextEditingController();
  final _descripcion = TextEditingController();
  int _intensidad = 2;
  String? _medicamentoId;
  String? _error;

  @override
  void dispose() {
    _valor.dispose();
    _valor2.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  double? _n(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.').trim());

  Future<void> _guardar() async {
    final app = AppScope.leer(context);
    final error = await app.guardarRegistroSalud(
      tipo: _tipo,
      valor: _n(_valor),
      valor2: _n(_valor2),
      descripcion: _descripcion.text,
      intensidad: _intensidad,
      medicamentoId: _tipo == TipoRegistroSalud.efectoSecundario ? _medicamentoId : null,
    );
    if (!mounted) return;
    setState(() => _error = error);
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final teclado = const TextInputType.numberWithOptions(decimal: true);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('¿Qué quieres anotar?', style: Tema.subtitulo(tamano: 19)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final t in TipoRegistroSalud.values)
                ChoiceChip(
                  label: Text(t.etiqueta),
                  selected: _tipo == t,
                  onSelected: (_) => setState(() {
                    _tipo = t;
                    _error = null;
                  }),
                ),
            ]),
            const SizedBox(height: 14),
            if (_tipo.esMedicion) ...[
              if (_tipo == TipoRegistroSalud.presion)
                Row(children: [
                  Expanded(child: MediCampo(etiqueta: 'Alta (sistólica)', controller: _valor, teclado: teclado, hint: '120')),
                  const SizedBox(width: 10),
                  Expanded(child: MediCampo(etiqueta: 'Baja (diastólica)', controller: _valor2, teclado: teclado, hint: '80')),
                ])
              else
                MediCampo(
                  etiqueta: '${_tipo.etiqueta} (${_tipo.unidad})',
                  controller: _valor,
                  teclado: teclado,
                ),
            ] else ...[
              MediCampo(etiqueta: '¿Qué sentiste?', controller: _descripcion, maxLineas: 3, hint: 'Mareo al levantarme'),
              const SizedBox(height: 12),
              Text('¿Qué tan fuerte? ($_intensidad de 5)', style: Tema.etiqueta(color: c.textoSuave)),
              Slider(
                value: _intensidad.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: '$_intensidad',
                onChanged: (v) => setState(() => _intensidad = v.round()),
              ),
              if (_tipo == TipoRegistroSalud.efectoSecundario && app.medicamentos.any((m) => m.activo))
                DropdownButtonFormField<String?>(
                  initialValue: _medicamentoId,
                  decoration: const InputDecoration(labelText: '¿Crees que es por algún medicamento? (opcional)'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('No sé / ninguno')),
                    for (final m in app.medicamentos.where((m) => m.activo))
                      DropdownMenuItem(value: m.id, child: Text(m.nombre)),
                  ],
                  onChanged: (v) => setState(() => _medicamentoId = v),
                ),
              if (_tipo == TipoRegistroSalud.efectoSecundario && _intensidad >= 4)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Pastilla(
                    texto: 'Se avisará a tus profesionales vinculados',
                    icono: Icons.info_outline,
                    color: c.azul,
                    fondo: c.azulSuave,
                  ),
                ),
            ],
            if (_error != null) ...[const SizedBox(height: 10), MensajeError(_error!)],
            const SizedBox(height: 14),
            BotonPrimario(texto: 'Guardar', icono: Icons.check_rounded, onPressed: _guardar),
          ],
        ),
      ),
    );
  }
}
