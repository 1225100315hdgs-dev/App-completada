import 'package:flutter/material.dart';

import '../core/fechas.dart';
import '../domain/services/gamificacion_service.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/encabezado.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/ui_kit.dart';

/// "Mi progreso y recompensas": puntos, niveles, rachas, retos, insignias,
/// recompensas, calendario de logros e historial de puntos.
///
/// Todo se calcula a partir de los registros válidos de tomas (GamificacionService):
/// no hay puntos dobles por la misma dosis y los olvidos nunca restan.
class ProgresoScreen extends StatefulWidget {
  /// Crea [ProgresoScreen] con los datos indicados.
  const ProgresoScreen({super.key, this.conVolver = false});

  /// Indica si con volver.
  final bool conVolver;

  @override
  State<ProgresoScreen> createState() => _ProgresoScreenState();
}

class _ProgresoScreenState extends State<ProgresoScreen> {
  late DateTime _mes;
  bool _todoElHistorial = false;

  @override
  void initState() {
    super.initState();
    final hoy = AppScope.leer(context).ahora;
    _mes = DateTime(hoy.year, hoy.month);
  }

  // ---------------- Encabezado de nivel ----------------

  Widget _nivel(ProgresoGamificacion p) {
    final n = p.nivel;
    final faltan = n.siguiente == null ? 0 : n.siguiente! - p.puntos;
    return TarjetaHero(
      degradado: context.c.degradadoJuego,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(48),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withAlpha(120), width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('NIVEL', style: Tema.etiqueta(color: Colors.white.withAlpha(220), tamano: 10.5)),
                    Text('${n.numero}', style: Tema.titulo(color: Colors.white, tamano: 30)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(n.nombre, style: Tema.subtitulo(color: Colors.white, tamano: 20)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        NumeroAnimado(
                          valor: p.puntos,
                          estilo: Tema.titulo(color: Colors.white, tamano: 40),
                        ),
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Text('puntos',
                              style: Tema.cuerpo(color: Colors.white.withAlpha(220), tamano: 15)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          BarraProgreso(
            valor: n.avance(p.puntos),
            color: Colors.white,
            fondo: Colors.white.withAlpha(50),
            alto: 12,
          ),
          const SizedBox(height: 8),
          Text(
            n.siguiente == null
                ? '¡Alcanzaste el nivel máximo!'
                : 'Te faltan $faltan puntos para el nivel ${n.numero + 1}',
            style: Tema.cuerpo(color: Colors.white.withAlpha(230), tamano: 14),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(36),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(p.mensaje,
                      style: Tema.cuerpo(color: Colors.white, tamano: 14.5)
                          .copyWith(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadisticas(ProgresoGamificacion p) {
    final c = context.c;
    return Cuadricula(
      anchoMinimo: 150,
      children: [
        MediStat(
          icono: Icons.local_fire_department_rounded,
          valor: p.rachaActual,
          etiqueta: 'Días seguidos',
          color: c.oro,
          fondo: c.oroSuave,
        ),
        MediStat(
          icono: Icons.trending_up_rounded,
          valor: p.mejorRacha,
          etiqueta: 'Mejor racha',
          color: c.azul,
          fondo: c.azulSuave,
        ),
        MediStat(
          icono: Icons.task_alt_rounded,
          valor: p.dosisRegistradas,
          etiqueta: 'Dosis registradas',
          color: c.verde,
          fondo: c.verdeSuave,
          detalle: '${p.dosisATiempo} a tiempo',
        ),
        MediStat(
          icono: Icons.military_tech_rounded,
          valor: p.logrosDesbloqueados,
          etiqueta: 'Insignias de ${p.logros.length}',
          color: c.violeta,
          fondo: c.violetaSuave,
        ),
      ],
    );
  }

  // ---------------- Retos ----------------

  Widget _reto(Reto r) {
    final c = context.c;
    final color = r.completado ? c.verde : (r.periodo == PeriodoReto.diario ? c.primario : c.violeta);
    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      bordeColor: r.completado ? c.verde.withAlpha(110) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pastilla(
                texto: r.periodo == PeriodoReto.diario ? 'Diario' : 'Semanal',
                color: color,
                fondo: color.withAlpha(context.esOscuro ? 50 : 26),
              ),
              const Spacer(),
              if (r.puntos > 0)
                Text('+${r.puntos} pts', style: Tema.etiqueta(color: c.oro, tamano: 13.5)),
              if (r.completado) ...[
                const SizedBox(width: 6),
                Icon(Icons.check_circle_rounded, color: c.verde, size: 22),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(r.titulo, style: Tema.subtitulo(tamano: 16.5)),
          Text(r.descripcion, style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: BarraProgreso(valor: r.avance, color: color, alto: 9)),
              const SizedBox(width: 10),
              Text(r.aplica ? '${r.actual.clamp(0, r.meta)}/${r.meta}' : '—',
                  style: Tema.etiqueta(color: c.textoSuave)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- Insignias ----------------

  Widget _insignia(EstadoLogro l) {
    final c = context.c;
    final d = l.definicion;
    return MediTarjeta(
      padding: const EdgeInsets.all(14),
      onTap: () => _detalleInsignia(l),
      child: Column(
        children: [
          AnimatedContainer(
            duration: Tema.media,
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: l.desbloqueado ? c.degradadoJuego : null,
              color: l.desbloqueado ? null : c.campo,
              shape: BoxShape.circle,
              border: l.desbloqueado ? null : Border.all(color: c.borde, width: 2),
              boxShadow: l.desbloqueado && !context.esOscuro
                  ? [BoxShadow(color: c.violeta.withAlpha(60), blurRadius: 16, offset: const Offset(0, 6))]
                  : null,
            ),
            child: Icon(
              l.desbloqueado ? iconoDeNombre(d.icono) : Icons.lock_outline_rounded,
              color: l.desbloqueado ? Colors.white : c.textoSuave,
              size: 30,
            ),
          ),
          const SizedBox(height: 10),
          Text(d.titulo,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Tema.subtitulo(tamano: 14.5)),
          const SizedBox(height: 6),
          if (l.desbloqueado)
            Text(formatoFecha(l.desbloqueadoEn!), style: Tema.cuerpo(color: c.verde, tamano: 12.5))
          else ...[
            BarraProgreso(valor: l.avance, color: c.violeta, alto: 6),
            const SizedBox(height: 4),
            Text('${l.progreso.clamp(0, d.meta)}/${d.meta}',
                style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
          ],
        ],
      ),
    );
  }

  Future<void> _detalleInsignia(EstadoLogro l) {
    final c = context.c;
    final d = l.definicion;
    return showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: l.desbloqueado ? c.degradadoJuego : null,
                  color: l.desbloqueado ? null : c.campo,
                  shape: BoxShape.circle,
                ),
                child: Icon(iconoDeNombre(d.icono),
                    color: l.desbloqueado ? Colors.white : c.textoSuave, size: 48),
              ),
              const SizedBox(height: 14),
              Text(d.titulo, style: Tema.titulo(tamano: 24), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(d.descripcion, style: Tema.cuerpo(color: c.textoSuave), textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  Pastilla(texto: '+${d.puntos} puntos', icono: Icons.bolt_rounded, color: c.oro, fondo: c.oroSuave),
                  Pastilla(
                    texto: l.desbloqueado
                        ? 'Desbloqueada el ${formatoFecha(l.desbloqueadoEn!)}'
                        : 'Progreso ${l.progreso.clamp(0, d.meta)} de ${d.meta}',
                    icono: l.desbloqueado ? Icons.verified_rounded : Icons.hourglass_bottom_rounded,
                    color: l.desbloqueado ? c.verde : c.textoSuave,
                    fondo: l.desbloqueado ? c.verdeSuave : c.campo,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Recompensas ----------------

  Widget _recompensa(EstadoRecompensa r, int puntos) {
    final c = context.c;
    final color = colorDeRecompensa(context, r.recompensa.icono);
    final avance = (puntos / r.recompensa.puntosRequeridos).clamp(0.0, 1.0);
    return MediTarjeta(
      padding: const EdgeInsets.all(14),
      bordeColor: r.desbloqueada ? color.withAlpha(130) : null,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: r.desbloqueada ? color : c.campo,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              r.desbloqueada ? iconoDeNombre(r.recompensa.icono) : Icons.lock_outline_rounded,
              color: r.desbloqueada ? Colors.white : c.textoSuave,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.recompensa.titulo, style: Tema.subtitulo(tamano: 15.5)),
                Text(r.recompensa.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                if (!r.desbloqueada) ...[
                  const SizedBox(height: 6),
                  BarraProgreso(valor: avance, color: color, alto: 6),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            r.desbloqueada ? '¡Tuya!' : '${r.recompensa.puntosRequeridos} pts',
            style: Tema.etiqueta(color: r.desbloqueada ? color : c.textoSuave),
          ),
        ],
      ),
    );
  }

  // ---------------- Calendario de logros ----------------

  Widget _calendario(ProgresoGamificacion p) {
    final c = context.c;
    final primero = DateTime(_mes.year, _mes.month);
    final diasMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    final vacias = primero.weekday - 1;
    final logrosPorDia = <DateTime, int>{};
    for (final l in p.logros.where((l) => l.desbloqueado)) {
      final d = soloFecha(l.desbloqueadoEn!);
      logrosPorDia[d] = (logrosPorDia[d] ?? 0) + 1;
    }
    final hoy = soloFecha(AppScope.of(context).ahora);
    const letras = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

    Widget celda(int dia) {
      final fecha = DateTime(_mes.year, _mes.month, dia);
      final info = p.dias[fecha];
      final logros = logrosPorDia[fecha] ?? 0;
      Color fondo = Colors.transparent;
      Color texto = c.textoSuave;
      if (info != null && info.programadas > 0) {
        if (info.completo) {
          fondo = c.verde;
          texto = Colors.white;
        } else if (info.omitidas > 0) {
          fondo = c.rojoSuave;
          texto = c.rojo;
        } else {
          fondo = c.ambarSuave;
          texto = c.ambar;
        }
      }
      return Tooltip(
        message: info == null
            ? formatoFecha(fecha)
            : '${formatoFecha(fecha)}: ${info.tomadas} de ${info.programadas} tomas'
                '${logros > 0 ? ' · $logros insignia(s)' : ''}',
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: fondo,
            borderRadius: BorderRadius.circular(10),
            border: fecha == hoy ? Border.all(color: c.primario, width: 2) : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text('$dia', style: TextStyle(color: texto, fontWeight: FontWeight.w700, fontSize: 13.5)),
              if (logros > 0)
                Positioned(
                  right: 2,
                  top: 2,
                  child: Icon(Icons.emoji_events_rounded, size: 12, color: c.oro),
                ),
            ],
          ),
        ),
      );
    }

    return MediTarjeta(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () => setState(() => _mes = DateTime(_mes.year, _mes.month - 1)),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  '${nombreMes(_mes.month)[0].toUpperCase()}${nombreMes(_mes.month).substring(1)} ${_mes.year}',
                  textAlign: TextAlign.center,
                  style: Tema.subtitulo(tamano: 16.5),
                ),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                onPressed: () => setState(() => _mes = DateTime(_mes.year, _mes.month + 1)),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final l in letras)
                Expanded(
                  child: Center(child: Text(l, style: Tema.etiqueta(color: c.textoSuave, tamano: 12))),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.05,
            children: [
              for (var i = 0; i < vacias; i++) const SizedBox.shrink(),
              for (var d = 1; d <= diasMes; d++) celda(d),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _leyenda(c.verde, 'Día completo'),
              _leyenda(c.ambarSuave, 'Parcial'),
              _leyenda(c.rojoSuave, 'Con omisiones'),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.emoji_events_rounded, size: 14, color: c.oro),
                const SizedBox(width: 4),
                Text('Insignia', style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _leyenda(Color color, String texto) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 5),
          Text(texto, style: Tema.cuerpo(color: context.c.textoSuave, tamano: 12.5)),
        ],
      );

  // ---------------- Historial de puntos ----------------

  Widget _historial(ProgresoGamificacion p) {
    final c = context.c;
    if (p.movimientos.isEmpty) {
      return MediTarjeta(
        child: Text('Aquí verás cada punto que ganes y por qué.',
            style: Tema.cuerpo(color: c.textoSuave)),
      );
    }
    final lista = _todoElHistorial ? p.movimientos : p.movimientos.take(8).toList();
    IconData icono(TipoMovimiento t) {
      switch (t) {
        case TipoMovimiento.dosis:
          return Icons.medication_rounded;
        case TipoMovimiento.diaCompleto:
          return Icons.event_available_rounded;
        case TipoMovimiento.retoSemanal:
          return Icons.flag_rounded;
        case TipoMovimiento.logro:
          return Icons.military_tech_rounded;
      }
    }

    return MediTarjeta(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final m in lista)
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: c.oroSuave, borderRadius: BorderRadius.circular(12)),
                child: Icon(icono(m.tipo), color: c.oro, size: 21),
              ),
              title: Text(m.motivo, style: Tema.cuerpo(tamano: 14.5).copyWith(fontWeight: FontWeight.w600)),
              subtitle: Text('${formatoFecha(m.fecha)} · ${formatoHora12(m.fecha.hour, m.fecha.minute)}',
                  style: Tema.cuerpo(color: c.textoSuave, tamano: 12.5)),
              trailing: Text('+${m.puntos}', style: Tema.subtitulo(color: c.verde, tamano: 16)),
            ),
          if (p.movimientos.length > 8)
            TextButton(
              onPressed: () => setState(() => _todoElHistorial = !_todoElHistorial),
              child: Text(_todoElHistorial ? 'Ver menos' : 'Ver todo (${p.movimientos.length})'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final p = app.progreso;

    if (!app.gamificacionActiva) {
      return MediPagina(
        titulo: 'Mi progreso',
        accionSuperior: widget.conVolver ? const BotonVolver() : null,
        child: const EstadoVacio(
          icono: Icons.emoji_events_outlined,
          titulo: 'Las recompensas están en pausa',
          mensaje: 'El administrador desactivó temporalmente esta sección.',
        ),
      );
    }

    final izquierda = <Widget>[
      Aparecer(child: _nivel(p)),
      const SizedBox(height: 16),
      Aparecer(orden: 1, child: _estadisticas(p)),
      const SeccionTitulo('Retos', icono: Icons.flag_rounded),
      Cuadricula(
        anchoMinimo: 260,
        maxColumnas: 2,
        children: [for (final r in p.retos) _reto(r)],
      ),
      const SeccionTitulo('Insignias', icono: Icons.military_tech_rounded),
      Cuadricula(
        anchoMinimo: 140,
        maxColumnas: 5,
        children: [for (final l in p.logros) _insignia(l)],
      ),
    ];
    final derecha = <Widget>[
      const SeccionTitulo('Calendario de logros', icono: Icons.calendar_month_rounded),
      _calendario(p),
      const SeccionTitulo('Recompensas', icono: Icons.card_giftcard_rounded),
      for (final r in p.recompensas) ...[
        _recompensa(r, p.puntos),
        const SizedBox(height: 10),
      ],
      const SeccionTitulo('Historial de puntos', icono: Icons.receipt_long_rounded),
      _historial(p),
      const SizedBox(height: 14),
      MediTarjeta(
        color: c.campo,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: c.textoSuave, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Los puntos reconocen tu constancia y solo cuentan registros válidos (una vez por '
                'dosis). Un olvido nunca resta puntos. La gamificación no cambia tu tratamiento: '
                'sigue siempre las indicaciones de tu profesional de salud.',
                style: Tema.cuerpo(color: c.textoSuave, tamano: 13),
              ),
            ),
          ],
        ),
      ),
    ];

    return MediPagina(
      ancho: 1180,
      titulo: 'Mi progreso',
      subtitulo: 'Puntos, insignias y recompensas',
      accionSuperior: widget.conVolver ? const BotonVolver() : null,
      acciones: const [CampanaNotificaciones()],
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [DosColumnas(izquierda: izquierda, derecha: derecha, proporcion: 3)],
      ),
    );
  }
}
