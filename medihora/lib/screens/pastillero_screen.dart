import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../data/pastillero_local.dart';
import '../domain/services/pastillero.dart';
import '../domain/services/patrones_cumplimiento.dart';
import '../presentation/app_scope.dart';
import '../presentation/plataforma.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/foto_pastilla.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Pantalla «Llenar mi pastillero» (nueva en la versión 2.9).
///
/// Muestra, día por día y en mañana, tarde y noche, qué pastillas van en cada
/// compartimento del pastillero semanal. Cada compartimento se marca al llenarlo
/// y la marca se guarda en el teléfono.
class PastilleroScreen extends StatefulWidget {
  /// Crea [PastilleroScreen] con los datos indicados.
  const PastilleroScreen({super.key, this.almacen = const PastilleroLocal()});

  /// Dónde se guarda lo que ya se llenó.
  final PastilleroLocal almacen;

  @override
  State<PastilleroScreen> createState() => _PastilleroScreenState();
}

class _PastilleroScreenState extends State<PastilleroScreen> {
  bool _cargado = false;
  late DateTime _inicio;
  Set<String> _llenos = {};

  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cargado) _cargar();
  }

  Future<void> _cargar() async {
    final app = AppScope.leer(context);
    final u = app.usuario;
    if (u == null) return;
    final guardado = await widget.almacen.leer(u.id);
    final hoy = soloFecha(app.ahora);
    final vigente = guardado.inicio != null && !sumarDias(guardado.inicio!, 7).isBefore(sumarDias(hoy, 1));
    if (!mounted) return;
    setState(() {
      _cargado = true;
      _inicio = vigente ? soloFecha(guardado.inicio!) : hoy;
      _llenos = vigente ? guardado.llenos : {};
    });
  }

  Future<void> _guardar() async {
    final u = AppScope.leer(context).usuario;
    if (u != null) await widget.almacen.guardar(u.id, _inicio, _llenos);
  }

  void _cambiarInicio(DateTime inicio) {
    setState(() {
      _inicio = inicio;
      _llenos = {};
    });
    _guardar();
  }

  void _alternar(Compartimento c) {
    setState(() => _llenos.contains(c.clave) ? _llenos.remove(c.clave) : _llenos.add(c.clave));
    _guardar();
  }

  String _leerDia(List<Compartimento> dia) {
    final partes = <String>[];
    for (final c in dia.where((c) => !c.vacio)) {
      partes.add('En la ${c.franja.etiqueta.toLowerCase()}: '
          '${c.pastillas.map((p) => '${p.cantidadTexto} de ${p.nombre}').join(', ')}');
    }
    return partes.isEmpty ? 'Este día no lleva pastillas.' : '${partes.join('. ')}.';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    if (!_cargado) {
      return const MediPagina(
          titulo: 'Llenar mi pastillero', accionSuperior: BotonVolver(), child: Center(child: CircularProgressIndicator()));
    }
    final p = Pastillero.armar(app.medicamentos, _inicio);
    final hoy = soloFecha(app.ahora);
    final lunes = sumarDias(hoy, (8 - hoy.weekday) % 7);
    final llenos = p.conPastillas.where((x) => _llenos.contains(x.clave)).length;

    return MediPagina(
      ancho: 900,
      titulo: 'Llenar mi pastillero',
      subtitulo: 'Qué va en cada compartimento, día por día',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('Desde hoy'), selected: mismoDia(_inicio, hoy), onSelected: (_) => _cambiarInicio(hoy)),
            if (!mismoDia(lunes, hoy))
              ChoiceChip(
                  label: Text('Desde el lunes ${lunes.day}'),
                  selected: mismoDia(_inicio, lunes),
                  onSelected: (_) => _cambiarInicio(lunes)),
          ]),
          const SizedBox(height: 10),
          if (p.conPastillas.isEmpty)
            MediTarjeta(
              padding: const EdgeInsets.all(16),
              child: Text('No tienes pastillas activas para llenar el pastillero.', style: Tema.cuerpo(tamano: 16)),
            )
          else ...[
            Text('$llenos de ${p.conPastillas.length} compartimentos llenos',
                style: Tema.subtitulo(tamano: 18, color: llenos == p.conPastillas.length ? c.verde : null)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: llenos / p.conPastillas.length,
                minHeight: 10,
                color: c.verde,
                backgroundColor: c.borde,
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < p.dias; i++)
              Builder(builder: (context) {
                final dia = sumarDias(p.inicio, i);
                final comps = p.delDia(dia);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MediTarjeta(
                    padding: const EdgeInsets.all(12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('${_dias[dia.weekday - 1]} ${dia.day}',
                            style: Tema.subtitulo(tamano: 17, color: mismoDia(dia, hoy) ? c.primario : null)),
                        if (mismoDia(dia, hoy)) Text('  · hoy', style: Tema.cuerpo(color: c.primario, tamano: 14)),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Leer en voz alta',
                          icon: const Icon(Icons.volume_up_rounded),
                          onPressed: () => Plataforma.leer('${_dias[dia.weekday - 1]} ${dia.day}. ${_leerDia(comps)}'),
                        ),
                      ]),
                      const SizedBox(height: 6),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final comp in comps)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: _compartimento(context, comp),
                            ),
                          ),
                      ]),
                    ]),
                  ),
                );
              }),
            const SizedBox(height: 6),
            Text('Total para la semana', style: Tema.subtitulo(tamano: 17)),
            const SizedBox(height: 6),
            for (final t in p.totales)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FotoPastilla(medicamentoId: t.medicamentoId, tamano: 40),
                title: Text(t.nombre),
                subtitle: Text(
                  '${Pastillero.fraccion(t.cantidad)} ${t.unidad}'
                  '${t.noAlcanza ? ' · solo tienes ${Pastillero.fraccion(t.existencias!)}' : ''}',
                  style: TextStyle(color: t.noAlcanza ? c.rojo : null, fontWeight: t.noAlcanza ? FontWeight.w700 : null),
                ),
              ),
          ],
          if (p.fueraDelPastillero.isNotEmpty)
            MediTarjeta(
              color: c.ambarSuave,
              padding: const EdgeInsets.all(14),
              child: Text('No van en el pastillero (tómalos de su frasco o envase): ${p.fueraDelPastillero.join(', ')}.',
                  style: Tema.cuerpo(tamano: 14.5)),
            ),
          const SizedBox(height: 10),
          Text(
            'Se arma con las dosis y horarios que registraste. Si un medicamento se parte, la app lo indica con ½ o ¼.',
            textAlign: TextAlign.center,
            style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
          ),
        ],
      ),
    );
  }

  Widget _compartimento(BuildContext context, Compartimento comp) {
    final c = context.c;
    final lleno = _llenos.contains(comp.clave);
    final color = switch (comp.franja) {
      FranjaDia.manana => c.ambar,
      FranjaDia.tarde => c.azul,
      FranjaDia.noche => c.violeta,
    };
    return Semantics(
      button: !comp.vacio,
      checked: comp.vacio ? null : lleno,
      label: '${comp.franja.etiqueta}${comp.vacio ? ', vacío' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: comp.vacio ? null : () => _alternar(comp),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: comp.vacio ? null : (lleno ? c.verdeSuave : color.withValues(alpha: 0.10)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: lleno ? c.verde : color.withValues(alpha: comp.vacio ? 0.2 : 0.6), width: 1.5),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(comp.franja.etiqueta,
                    style: Tema.etiqueta(color: comp.vacio ? c.textoSuave : color, tamano: 13)),
              ),
              if (!comp.vacio)
                Icon(lleno ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    size: 20, color: lleno ? c.verde : c.textoSuave),
            ]),
            const SizedBox(height: 4),
            if (comp.vacio) Text('—', style: Tema.cuerpo(color: c.textoSuave)),
            for (final x in comp.pastillas)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  FotoPastilla(medicamentoId: x.medicamentoId, tamano: 22),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('${Pastillero.fraccion(x.cantidad)} ${x.nombre}',
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: Tema.cuerpo(tamano: 13)),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}
