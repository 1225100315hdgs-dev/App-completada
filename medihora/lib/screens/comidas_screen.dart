import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/value_objects/estados.dart';
import '../domain/value_objects/resumen_comidas.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

const List<String> _letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

IconData _icono(TipoComida t) {
  switch (t) {
    case TipoComida.desayuno:
      return Icons.free_breakfast_outlined;
    case TipoComida.comida:
      return Icons.lunch_dining_outlined;
    case TipoComida.cena:
      return Icons.dinner_dining_outlined;
    case TipoComida.colacion:
      return Icons.apple_outlined;
  }
}

/// Pide qué se comió. Devuelve el texto, o null si se cancela.
class _DialogoComida extends StatefulWidget {
  const _DialogoComida({required this.tipo});

  final TipoComida tipo;

  @override
  State<_DialogoComida> createState() => _DialogoComidaState();
}

class _DialogoComidaState extends State<_DialogoComida> {
  final TextEditingController _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.c.tarjeta,
      title: Text(widget.tipo.etiqueta),
      content: TextField(
        controller: _texto,
        autofocus: true,
        maxLength: 120,
        maxLines: 2,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: '¿Qué comiste?',
          hintText: 'Ej. Avena con fruta y un vaso de leche',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _texto.text),
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// "Comidas": control de alimentación del día, con las indicaciones de las medicinas.
class ComidasScreen extends StatelessWidget {
  /// Crea [ComidasScreen] con los datos indicados.
  const ComidasScreen({super.key, this.conVolver = false});

  /// true cuando se abre desde "Hoy" (con flecha para volver) y no como pestaña.
  final bool conVolver;

  Future<void> _registrar(BuildContext context, TipoComida tipo) async {
    final app = AppScope.leer(context);
    final mensajes = ScaffoldMessenger.of(context);
    final texto = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoComida(tipo: tipo),
    );
    if (texto == null) return;
    final error = await app.registrarComida(tipo, texto);
    mensajes
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? '${tipo.etiqueta} registrado.')));
  }

  Widget _resumen(BuildContext context, ResumenComidas r) {
    final c = context.c;
    final color = r.completo ? c.verde : c.primario;
    return MediTarjeta(
      color: r.completo ? c.verdeSuave : c.primarioSuave,
      bordeColor: color.withAlpha(90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.completo
                ? '¡Tus tres comidas de hoy están registradas!'
                : 'Hoy: ${r.principales} de 3 comidas principales',
            style: Tema.subtitulo(color: r.completo ? c.verde : null),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final t in const [
                TipoComida.desayuno,
                TipoComida.comida,
                TipoComida.cena,
              ])
                Expanded(
                  child: Column(
                    children: [
                      Icon(
                        r.principalesRegistradas.contains(t)
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: r.principalesRegistradas.contains(t)
                            ? c.verde
                            : c.textoSuave,
                        size: 30,
                      ),
                      const SizedBox(height: 4),
                      Text(t.etiqueta, style: Tema.cuerpo(tamano: 14)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _semana(BuildContext context, List<ResumenComidas> dias) {
    final c = context.c;
    return Row(
      children: [
        for (final r in dias)
          Expanded(
            child: Semantics(
              label: '${formatoFecha(r.fecha)}: ${r.principales} de 3 comidas principales',
              child: Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: r.completo
                          ? c.verde
                          : (r.registros == 0 ? c.borde : c.primario),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${r.principales}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(_letras[r.fecha.weekday - 1],
                      style: TextStyle(fontSize: 16, color: c.texto)),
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
    final resumen = app.resumenComidasDe(hoy);
    final registros = app.comidasDe(hoy);
    final conIndicacion = app
        .tomasDe(hoy)
        .where((d) => d.medicamento.indicacionAlimento != null &&
            d.medicamento.indicacionAlimento != IndicacionAlimento.indistinto)
        .toList();

    return MediPagina(
      titulo: 'Comidas',
      subtitulo: 'Tu control de alimentación',
      accionSuperior: conVolver ? const BotonVolver() : null,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _resumen(context, resumen),
          const SizedBox(height: 14),
          BotonPrimario(
            texto: 'Registrar ${TipoComidaX.sugeridoPara(hoy).etiqueta.toLowerCase()}',
            icono: Icons.add,
            onPressed: () => _registrar(context, TipoComidaX.sugeridoPara(hoy)),
          ),
          const SizedBox(height: 14),
          Text('O elige otra comida', style: Tema.subtitulo()),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.6,
            children: [
              for (final t in TipoComida.values)
                BotonSecundario(
                  texto: t.etiqueta,
                  icono: _icono(t),
                  onPressed: () => _registrar(context, t),
                ),
            ],
          ),
          if (conIndicacion.isNotEmpty) ...[
            const SizedBox(height: 14),
            MediTarjeta(
              color: c.primarioSuave,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.medication_outlined, color: c.primarioOscuro),
                      const SizedBox(width: 8),
                      Text('Tus medicinas y las comidas',
                          style: Tema.subtitulo(tamano: 18)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final d in conIndicacion)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${formatoHora12(d.toma.fechaHoraProgramada.hour, d.toma.fechaHoraProgramada.minute)} · '
                        '${d.medicamento.nombre}: ${d.medicamento.indicacionAlimento!.etiqueta.toLowerCase()}',
                        style: Tema.cuerpo(tamano: 15),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          MediTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Últimos 7 días', style: Tema.subtitulo()),
                const SizedBox(height: 4),
                Text('Número de comidas principales registradas',
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 14)),
                const SizedBox(height: 14),
                _semana(context, app.ultimosDiasComidas(7)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Registros de hoy', style: Tema.subtitulo()),
          const SizedBox(height: 10),
          if (registros.isEmpty)
            Text('Aún no registras comidas hoy.',
                style: Tema.cuerpo(color: c.textoSuave))
          else
            for (final x in registros)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MediTarjeta(
                  padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                  child: Row(
                    children: [
                      Icon(_icono(x.tipo), color: c.primario),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(x.tipo.etiqueta,
                                style: Tema.subtitulo(tamano: 18)),
                            Text(x.descripcion, style: Tema.cuerpo(tamano: 15)),
                            Text(
                              formatoHora12(x.fechaHora.hour, x.fechaHora.minute),
                              style: Tema.cuerpo(color: c.textoSuave, tamano: 14),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Quitar registro',
                        onPressed: () => app.eliminarComida(x.id),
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
