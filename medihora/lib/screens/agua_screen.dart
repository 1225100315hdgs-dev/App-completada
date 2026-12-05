import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/value_objects/resumen_agua.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

const List<String> _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/// Pide un número entero (cantidad de agua o meta). Devuelve null si se cancela.
class _DialogoNumero extends StatefulWidget {
  const _DialogoNumero({
    required this.titulo,
    required this.boton,
    this.inicial,
    this.ayuda,
  });

  final String titulo;
  final String boton;
  final int? inicial;
  final String? ayuda;

  @override
  State<_DialogoNumero> createState() => _DialogoNumeroState();
}

class _DialogoNumeroState extends State<_DialogoNumero> {
  late final TextEditingController _texto =
      TextEditingController(text: widget.inicial?.toString() ?? '');

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text(widget.titulo),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _texto,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              suffixText: 'ml',
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.ayuda != null) ...[
            const SizedBox(height: 10),
            Text(widget.ayuda!,
                style: Tema.cuerpo(color: context.c.textoSuave, tamano: 14)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(_texto.text.trim())),
          child: Text(widget.boton),
        ),
      ],
    );
  }
}

/// "Agua": meta diaria, registro de lo que vas tomando y avance de la semana.
class AguaScreen extends StatelessWidget {
  /// Crea [AguaScreen] con los datos indicados.
  const AguaScreen({super.key, this.conVolver = false});

  /// true cuando se abre desde "Hoy" (con flecha para volver) y no como pestaña.
  final bool conVolver;

  void _aviso(BuildContext context, String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _agregar(BuildContext context, int ml) async {
    final app = AppScope.leer(context);
    final error = await app.registrarAgua(ml);
    if (!context.mounted) return;
    _aviso(context, error ?? '+$ml ml registrados.');
  }

  Future<void> _otraCantidad(BuildContext context) async {
    final ml = await showDialog<int>(
      context: context,
      builder: (_) => const _DialogoNumero(
        titulo: 'Otra cantidad',
        boton: 'Agregar',
        ayuda: 'De 50 a 2000 ml.',
      ),
    );
    if (ml == null || !context.mounted) return;
    await _agregar(context, ml);
  }

  Future<void> _cambiarMeta(BuildContext context) async {
    final app = AppScope.leer(context);
    final ml = await showDialog<int>(
      context: context,
      builder: (_) => _DialogoNumero(
        titulo: 'Meta diaria de agua',
        boton: 'Guardar',
        inicial: app.metaAguaMl,
        ayuda: 'De $metaMinimaMl a $metaMaximaMl ml. Si tu médico te indicó '
            'una cantidad de líquidos, usa esa.',
      ),
    );
    if (ml == null || !context.mounted) return;
    final error = await app.fijarMetaAgua(ml);
    if (!context.mounted) return;
    _aviso(context, error ?? 'Meta actualizada.');
  }

  Widget _anillo(BuildContext context, ResumenAgua r, int racha) {
    final c = context.c;
    final color = r.cumplida ? c.verde : c.primario;
    return MediTarjeta(
      color: r.cumplida ? c.verdeSuave : c.primarioSuave,
      bordeColor: color.withAlpha(90),
      child: Column(
        children: [
          SizedBox(
            width: 170,
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 170,
                  height: 170,
                  child: CircularProgressIndicator(
                    value: r.progreso,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    backgroundColor: c.tarjeta,
                    color: color,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.water_drop, color: color, size: 30),
                    Text('${r.consumidoMl}', style: Tema.titulo(tamano: 38)),
                    Text('de ${r.metaMl} ml',
                        style: Tema.cuerpo(color: c.textoSuave, tamano: 15)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            r.cumplida
                ? '¡Meta cumplida!'
                : 'Te faltan ${r.faltanteMl} ml (${r.vasosFaltantes} '
                    '${r.vasosFaltantes == 1 ? 'vaso' : 'vasos'})',
            textAlign: TextAlign.center,
            style: Tema.subtitulo(color: r.cumplida ? c.verde : null),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_fire_department, color: color, size: 20),
              const SizedBox(width: 4),
              Text(
                racha == 1
                    ? 'Racha de agua: 1 día'
                    : 'Racha de agua: $racha días',
                style: TextStyle(
                    color: color, fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => _cambiarMeta(context),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Cambiar meta'),
          ),
        ],
      ),
    );
  }

  Widget _grafica(BuildContext context, List<ResumenAgua> dias) {
    final c = context.c;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final r in dias)
          Expanded(
            child: Semantics(
              label: '${formatoFecha(r.fecha)}: ${r.consumidoMl} de ${r.metaMl} ml',
              child: Column(
                children: [
                  Container(
                    height: 10 + 80 * r.progreso,
                    width: 26,
                    decoration: BoxDecoration(
                      color: r.cumplida
                          ? c.verde
                          : (r.consumidoMl == 0 ? c.borde : c.primario),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _letras[r.fecha.weekday - 1],
                    style: TextStyle(fontSize: 16, color: c.texto),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final app = AppScope.of(context);
    final hoy = app.ahora;
    final r = app.resumenAguaDe(hoy);
    final registros = app.consumosAguaDe(hoy);
    final conMedicina = registros.where((x) => x.conMedicina).length;

    return MediPagina(
      titulo: 'Agua',
      subtitulo: 'Tu meta de hoy',
      accionSuperior: conVolver ? const BotonVolver() : null,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _anillo(context, r, app.diasSeguidosAgua),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final ml in const [150, 250, 500]) ...[
                Expanded(
                  child: BotonSecundario(
                    texto: '+$ml ml',
                    onPressed: () => _agregar(context, ml),
                  ),
                ),
                if (ml != 500) const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 10),
          BotonPrimario(
            texto: 'Otra cantidad',
            icono: Icons.add,
            onPressed: () => _otraCantidad(context),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            color: c.primarioSuave,
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.medication_outlined, color: c.primarioOscuro),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    conMedicina == 0
                        ? 'Agua con tu medicina: al confirmar una toma puedes sumar '
                            'un vaso con un solo toque.'
                        : 'Hoy tomaste ${conMedicina == 1 ? '1 vaso' : '$conMedicina vasos'} '
                            'de agua con tus medicinas.',
                    style: Tema.cuerpo(tamano: 15),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Últimos 7 días', style: Tema.subtitulo()),
                const SizedBox(height: 14),
                _grafica(context, app.ultimosDiasAgua(7)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Registros de hoy', style: Tema.subtitulo()),
          const SizedBox(height: 10),
          if (registros.isEmpty)
            Text('Aún no registras agua hoy.',
                style: Tema.cuerpo(color: c.textoSuave))
          else
            for (final x in registros)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MediTarjeta(
                  padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                  child: Row(
                    children: [
                      Icon(Icons.water_drop_outlined, color: c.primario),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${x.mililitros} ml',
                                style: Tema.subtitulo(tamano: 18)),
                            Text(
                              formatoHora12(
                                  x.fechaHora.hour, x.fechaHora.minute),
                              style:
                                  Tema.cuerpo(color: c.textoSuave, tamano: 14),
                            ),
                          ],
                        ),
                      ),
                      if (x.conMedicina)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Row(
                            children: [
                              Icon(Icons.medication_outlined,
                                  size: 18, color: c.primarioOscuro),
                              const SizedBox(width: 4),
                              Text('Con medicina',
                                  style: Tema.cuerpo(
                                      color: c.primarioOscuro, tamano: 13)),
                            ],
                          ),
                        ),
                      IconButton(
                        tooltip: 'Deshacer',
                        onPressed: () => app.deshacerAgua(x.id),
                        icon: Icon(Icons.delete_outline, color: c.rojo),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
