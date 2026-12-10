import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/builders/medicamento_builder.dart';
import '../domain/entities/medicamento.dart';
import '../domain/services/detector_duplicados.dart';
import '../domain/services/lector_receta.dart';
import '../domain/value_objects/dosis.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/horario.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dialogos.dart';
import '../presentation/widgets/medi_pagina.dart';
import 'rutas.dart';

/// "Nueva Medicina": nombre, dosis, horario e información adicional (opcional).
/// Usa el patrón Builder para armar el medicamento.
class NuevaMedicinaScreen extends StatefulWidget {
  /// Crea [NuevaMedicinaScreen] con los datos indicados.
  const NuevaMedicinaScreen({super.key});

  @override
  State<NuevaMedicinaScreen> createState() => _NuevaMedicinaScreenState();
}

class _NuevaMedicinaScreenState extends State<NuevaMedicinaScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();

  /// Medicamento del catálogo elegido (si el nombre vino de ahí).
  String? _catalogoId;
  final TextEditingController _cantidad = TextEditingController();
  final TextEditingController _unidad = TextEditingController();
  final TextEditingController _horario = TextEditingController();
  final TextEditingController _duracion = TextEditingController();
  final TextEditingController _info = TextEditingController();
  final TextEditingController _inicio = TextEditingController();
  final TextEditingController _existencias = TextEditingController();
  DateTime? _fechaInicio;
  final List<TimeOfDay> _extras = [];
  TimeOfDay? _hora;
  int _intervaloHoras = 24;
  IndicacionAlimento? _indicacion;
  bool _tratamientoContinuo = false;
  String? _error;
  bool _guardando = false;
  Medicamento? _editando;
  bool _cargado = false;

  /// Datos sugeridos por la lectura de una receta (para mostrar qué revisar).
  MedicamentoDetectado? _deReceta;

  void _llenarDesdeReceta(MedicamentoDetectado d) {
    _deReceta = d;
    _nombre.text = d.nombre;
    _catalogoId = d.catalogoId;
    if (d.cantidad != null) {
      final c = d.cantidad!;
      _cantidad.text = c == c.roundToDouble() ? c.toInt().toString() : c.toString();
    }
    if (d.unidad != null) _unidad.text = d.unidad!;
    if (d.cadaHoras != null) _intervaloHoras = d.cadaHoras!;
    if (d.horaSugerida != null) {
      _hora = TimeOfDay(hour: d.horaSugerida!, minute: 0);
      _horario.text = Horario(hora: d.horaSugerida!, minuto: 0, intervaloHoras: _intervaloHoras).formato24;
    }
    _indicacion = d.indicacion;
    _tratamientoContinuo = d.continuo;
    if (d.dias != null) _duracion.text = d.dias.toString();
    final original = d.textoOriginal.replaceAll('\n', ' ').trim();
    _info.text = 'Según la receta: ${original.length > 180 ? '${original.substring(0, 180)}…' : original}';
  }

  /// Si la pantalla recibe el id de un medicamento, lo edita.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cargado) return;
    _cargado = true;
    final id = ModalRoute.of(context)?.settings.arguments;
    if (id is MedicamentoDetectado) {
      _llenarDesdeReceta(id);
      return;
    }
    if (id is! String) return;
    final m = AppScope.leer(context).medicamentoPorId(id);
    if (m == null) return;
    _editando = m;
    _nombre.text = m.nombre;
    _catalogoId = m.catalogoId;
    final cantidad = m.dosis.cantidad;
    _cantidad.text = cantidad == cantidad.roundToDouble()
        ? cantidad.toInt().toString()
        : cantidad.toString();
    _unidad.text = m.dosis.unidad;
    _hora = TimeOfDay(hour: m.horario.hora, minute: m.horario.minuto);
    _intervaloHoras = m.horario.intervaloHoras;
    _horario.text = m.horario.formato24;
    _indicacion = m.indicacionAlimento;
    _tratamientoContinuo = m.duracionDias == null;
    if (m.duracionDias != null) _duracion.text = m.duracionDias.toString();
    _info.text = m.informacionAdicional ?? '';
    _fechaInicio = soloFecha(m.fechaInicio);
    _inicio.text = formatoFecha(m.fechaInicio);
    for (final h in m.horariosAdicionales) {
      _extras.add(TimeOfDay(hour: h.hora, minute: h.minuto));
    }
    if (m.existencias != null) {
      final e = m.existencias!;
      _existencias.text =
          e == e.roundToDouble() ? e.toInt().toString() : e.toString();
    }
  }

  @override
  void dispose() {
    _nombre.dispose();
    _cantidad.dispose();
    _unidad.dispose();
    _horario.dispose();
    _duracion.dispose();
    _info.dispose();
    _inicio.dispose();
    _existencias.dispose();
    super.dispose();
  }

  Future<void> _elegirHora() async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: _hora ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _hora = elegida;
      _horario.text = Horario(
        hora: elegida.hour,
        minuto: elegida.minute,
        intervaloHoras: _intervaloHoras,
      ).formato24;
    });
  }

  Future<void> _elegirInicio() async {
    final hoy = soloFecha(AppScope.leer(context).ahora);
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fechaInicio != null && !_fechaInicio!.isBefore(hoy) ? _fechaInicio! : hoy,
      firstDate: hoy,
      lastDate: sumarDias(hoy, 365),
      helpText: 'Inicio del tratamiento',
    );
    if (elegida == null || !mounted) return;
    setState(() {
      _fechaInicio = soloFecha(elegida);
      _inicio.text = formatoFecha(elegida);
    });
  }

  Future<void> _agregarHoraExtra() async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 14, minute: 0),
    );
    if (elegida == null || !mounted) return;
    final repetida = _extras.any((t) => t.hour == elegida.hour && t.minute == elegida.minute) ||
        (_hora != null && _hora!.hour == elegida.hour && _hora!.minute == elegida.minute);
    if (repetida) return;
    setState(() => _extras.add(elegida));
  }

  /// Texto del fin del tratamiento según el inicio y la duración escritos.
  String? _textoFin() {
    final dias = _tratamientoContinuo ? null : int.tryParse(_duracion.text.trim());
    final inicio = _fechaInicio ?? soloFecha(AppScope.leer(context).ahora);
    if (dias == null || dias < 1) return null;
    return formatoFecha(sumarDias(inicio, dias - 1));
  }

  Future<void> _guardar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final app = AppScope.leer(context);
    final usuario = app.usuario;
    if (usuario == null) return;

    final horario = _hora == null
        ? null
        : Horario(
            hora: _hora!.hour,
            minuto: _hora!.minute,
            intervaloHoras: _intervaloHoras,
          );
    // Si el horario no cambió, el tratamiento conserva su fecha de inicio original.
    final original = _editando;
    DateTime? fechaInicio;
    if (horario != null) {
      if (_fechaInicio != null &&
          (original == null || !mismoDia(_fechaInicio!, original.fechaInicio) || horario != original.horario)) {
        // El día elegido, a la hora de la primera toma (nunca en el pasado).
        final elegido = horario.en(_fechaInicio!);
        fechaInicio = elegido.isBefore(app.ahora) ? horario.proximaDesde(app.ahora) : elegido;
      } else if (original != null && horario == original.horario) {
        fechaInicio = original.fechaInicio;
      } else {
        fechaInicio = horario.proximaDesde(app.ahora);
      }
    }
    // v2.7: avisa si el medicamento ya está registrado (solo avisa; el paciente decide).
    final anterior = _editando;
    if (anterior == null || anterior.nombre.trim() != _nombre.text.trim()) {
      final aviso = DetectorDuplicados.mensaje(
          DetectorDuplicados.buscar(_nombre.text, app.medicamentos, excluirId: anterior?.id));
      if (aviso != null) {
        final seguir = await confirmar(context,
            titulo: 'Este medicamento ya está en tu lista', mensaje: aviso, boton: 'Guardar de todos modos');
        if (!seguir || !mounted) return;
      }
    }
    final existencias = double.tryParse(_existencias.text.trim().replaceAll(',', '.'));
    final duracionDias =
        _tratamientoContinuo ? null : int.tryParse(_duracion.text.trim());

    setState(() {
      _error = null;
      _guardando = true;
    });
    try {
      final editando = _editando;
      final constructor = MedicamentoBuilder();
      if (editando != null) constructor.conId(editando.id);
      final medicamento = constructor
          .conUsuario(usuario.id)
          .conNombre(_nombre.text)
          .conCatalogo(_catalogoId)
          .conCreadoPor(editando?.creadoPorId ?? usuario.id)
          .conDosis(Dosis.desdeCampos(_cantidad.text, _unidad.text))
          .conHorario(horario)
          .conFechaInicio(fechaInicio ?? app.ahora)
          .conDuracionDias(duracionDias)
          .conIndicacionAlimento(_indicacion)
          .conInformacionAdicional(_info.text)
          .conHorariosAdicionales([
            for (final t in _extras) Horario(hora: t.hour, minuto: t.minute),
          ])
          .conExistencias(existencias)
          .conFechaAlta(editando?.fechaAlta ?? app.ahora)
          .conActivo(editando?.activo ?? true)
          .construir();

      final DateTime? primera = editando == null
          ? await app.guardarMedicamento(medicamento)
          : await app.actualizarMedicamento(medicamento);
      if (!mounted) return;
      if (primera == null) {
        setState(() {
          _error = 'No encontramos este medicamento.';
          _guardando = false;
        });
        return;
      }
      final cuando = mismoDia(primera, app.ahora) ? 'hoy' : 'mañana';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${editando == null ? 'Guardado' : 'Cambios guardados'}. Próxima toma $cuando a las '
            '${formatoHora12(primera.hour, primera.minute)}.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on DatosInvalidosException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.errores.first;
        _guardando = false;
      });
    }
  }

  /// Sugerencias del catálogo del administrador: tocar una completa el nombre.
  Widget _sugerenciasCatalogo() {
    final catalogo = AppScope.of(context).catalogoActivo;
    if (catalogo.isEmpty) return const SizedBox.shrink();
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _nombre,
      builder: (context, valor, _) {
        final q = valor.text.trim().toLowerCase();
        final coincidencias = catalogo
            .where((m) => q.isEmpty || m.nombre.toLowerCase().contains(q))
            .where((m) => m.nombre.toLowerCase() != q)
            .take(6)
            .toList();
        if (coincidencias.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Del catálogo', style: Tema.etiqueta(color: context.c.textoSuave)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in coincidencias)
                    ActionChip(
                      avatar: const Icon(Icons.medication_rounded, size: 18),
                      label: Text('${m.nombre} · ${m.presentacion}'),
                      onPressed: () => setState(() {
                        _nombre.text = m.nombre;
                        _catalogoId = m.id;
                      }),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _avisoReceta(BuildContext context) {
    final c = context.c;
    final d = _deReceta!;
    final revisar = [
      ...d.faltantes,
      if (_hora == null) 'hora de la primera toma',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: revisar.isEmpty ? c.azulSuave : c.ambarSuave,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.document_scanner_rounded, color: revisar.isEmpty ? c.azul : c.ambar),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                revisar.isEmpty
                    ? 'Llenamos los datos con tu receta. Compáralos con ella antes de guardar.'
                    : 'Llenamos lo que pudimos leer. Completa: ${revisar.join(', ')}. '
                        'Compara todo con tu receta antes de guardar.',
                style: Tema.cuerpo(tamano: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediPagina(
      ancho: 720,
      titulo: _editando != null ? 'Editar medicina' : (_deReceta != null ? 'Revisar medicina' : 'Nueva medicina'),
      subtitulo: 'Te avisaremos a la hora que elijas',
      accionSuperior: const BotonVolver(),
      child: SingleChildScrollView(
        child: MediTarjeta(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_editando == null && _deReceta == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      onPressed: () => Navigator.of(context).pushReplacementNamed(rutaEscanearReceta),
                      icon: const Icon(Icons.document_scanner_rounded),
                      label: const Text('¿Tienes tu receta? Escanéala'),
                    ),
                  ),
                if (_deReceta != null) _avisoReceta(context),
                MediCampo(
                  etiqueta: 'Nombre',
                  controller: _nombre,
                  hint: 'Ej. Losartán',
                  icono: Icons.medication_outlined,
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Escribe el nombre del medicamento.'
                      : null,
                ),
                _sugerenciasCatalogo(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: MediCampo(
                        etiqueta: 'Dosis (cantidad)',
                        controller: _cantidad,
                        hint: 'Ej. 1, 1/2, 2.5',
                        icono: Icons.colorize_outlined,
                        teclado: TextInputType.text,
                        validator: (v) => Dosis.tryParseCantidad(v ?? '') == null
                            ? 'Escribe la cantidad.'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: MediCampo(
                        etiqueta: 'Unidad',
                        controller: _unidad,
                        hint: 'Ej. tableta, ml',
                        icono: Icons.straighten,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Escribe o elige la unidad.'
                            : null,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final u in const [
                      'tableta',
                      'cápsula',
                      'ml',
                      'gotas',
                      'cucharada',
                      'sobre',
                      'inyección',
                    ])
                      ActionChip(
                        label: Text(u),
                        onPressed: () => setState(() => _unidad.text = u),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                MediCampo(
                  etiqueta: 'Hora de la toma (toca para elegir)',
                  controller: _horario,
                  hint: 'Toca aquí para elegir la hora',
                  icono: Icons.access_time,
                  soloLectura: true,
                  onTap: _elegirHora,
                  validator: (_) =>
                      _hora == null ? 'Elige la hora de la toma.' : null,
                ),
                DropdownButtonFormField<int>(
                  initialValue: _intervaloHoras,
                  decoration: const InputDecoration(
                    labelText: 'Frecuencia',
                    helperText:
                        'Selecciona el intervalo indicado en la receta.',
                    prefixIcon: Icon(Icons.repeat),
                    border: OutlineInputBorder(),
                  ),
                  items: Horario.intervalosDisponibles
                      .map(
                        (horas) => DropdownMenuItem<int>(
                          value: horas,
                          child: Text(horas == 24
                              ? 'Una vez al día'
                              : 'Cada $horas horas'),
                        ),
                      )
                      .toList(),
                  onChanged: (horas) {
                    if (horas == null) return;
                    setState(() => _intervaloHoras = horas);
                  },
                ),
                Text('Horas adicionales (opcional)',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Para horas que no siguen un intervalo regular, por ejemplo 8:00, 14:00 y 21:00.'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in _extras)
                      InputChip(
                        label: Text(formatoHora12(t.hour, t.minute)),
                        onDeleted: () => setState(() => _extras.remove(t)),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Agregar hora'),
                      onPressed: _agregarHoraExtra,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<IndicacionAlimento?>(
                  initialValue: _indicacion,
                  decoration: const InputDecoration(
                    labelText: 'Relación con los alimentos',
                    helperText: 'Opcional. Está en la receta o en la caja.',
                    prefixIcon: Icon(Icons.restaurant_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<IndicacionAlimento?>(
                      value: null,
                      child: Text('No especificar'),
                    ),
                    for (final i in IndicacionAlimento.values)
                      DropdownMenuItem<IndicacionAlimento?>(
                        value: i,
                        child: Text(i.etiqueta),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _indicacion = valor),
                ),
                const SizedBox(height: 16),
                if (!_tratamientoContinuo)
                  MediCampo(
                    etiqueta: 'Duración del tratamiento (días)',
                    controller: _duracion,
                    hint: 'Ej. 7',
                    icono: Icons.calendar_month_outlined,
                    teclado: TextInputType.number,
                    validator: (v) {
                      if (_tratamientoContinuo) return null;
                      final dias = int.tryParse((v ?? '').trim());
                      return dias == null || dias < 1 || dias > 365
                          ? 'Escribe de 1 a 365 días o marca tratamiento continuo.'
                          : null;
                    },
                  ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _tratamientoContinuo,
                  title: const Text('Tratamiento continuo (sin fecha de fin)'),
                  onChanged: (continuo) {
                    setState(() {
                      _tratamientoContinuo = continuo ?? false;
                      if (_tratamientoContinuo) _duracion.clear();
                    });
                  },
                ),
                MediCampo(
                  etiqueta: 'Fecha de inicio (toca para elegir)',
                  controller: _inicio,
                  hint: 'Por defecto, la próxima toma',
                  icono: Icons.event_outlined,
                  soloLectura: true,
                  onTap: _elegirInicio,
                ),
                Builder(builder: (context) {
                  final fin = _textoFin();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      fin == null
                          ? 'Sin fecha de fin: tratamiento continuo.'
                          : 'El tratamiento termina el $fin.',
                    ),
                  );
                }),
                MediCampo(
                  etiqueta: 'Existencias (opcional)',
                  controller: _existencias,
                  hint: 'Ej. 30 tabletas',
                  icono: Icons.inventory_2_outlined,
                  teclado: TextInputType.number,
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return null;
                    final n = double.tryParse(t.replaceAll(',', '.'));
                    return (n == null || n < 0) ? 'Escribe un número válido.' : null;
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sigue la dosis, frecuencia y duración indicadas por tu profesional de salud. '
                          'MediHora solo te ayuda a llevar el horario.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                MediCampo(
                  etiqueta: 'Información adicional (opcional)',
                  controller: _info,
                  hint: 'Ej. tomar con un vaso de agua',
                  icono: Icons.notes,
                  maxLineas: 3,
                ),
                if (_error != null) MensajeError(_error!),
                BotonPrimario(
                  texto: _guardando ? 'Guardando...' : (_editando == null ? 'Guardar medicina' : 'Guardar cambios'),
                  icono: Icons.check,
                  onPressed: _guardando ? null : _guardar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
