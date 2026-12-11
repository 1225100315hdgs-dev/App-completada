import 'package:flutter/material.dart';

import '../presentation/app_scope.dart';
import '../presentation/app_state.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/encabezado.dart';
import '../presentation/widgets/medi_pagina.dart';
import '../presentation/widgets/shell_navegacion.dart';
import '../presentation/widgets/ui_kit.dart';
import 'admin_bitacora_screen.dart';
import 'rutas.dart';

/// Panel del ADMINISTRADOR: estadísticas generales, cumplimiento global,
/// herramientas de administración y actividad reciente.
class AdminHomeScreen extends StatelessWidget {
  /// Crea [AdminHomeScreen] con los datos indicados.
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = context.c;
    final r = app.resumenAdmin;
    final shell = ShellScope.maybeOf(context);
    final nav = Navigator.of(context);
    final global = app.cumplimientoGlobal(14);
    final eventos = app.bitacora.take(6).toList();

    Widget herramienta(IconData icono, String titulo, String sub, Color color, VoidCallback onTap) =>
        MediTarjeta(
          onTap: onTap,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withAlpha(context.esOscuro ? 50 : 26),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: Tema.subtitulo(tamano: 15.5)),
                    Text(sub, style: Tema.cuerpo(color: c.textoSuave, tamano: 13)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.textoSuave),
            ],
          ),
        );

    final izquierda = <Widget>[
      if (r.alertasSinAtender > 0) ...[
        Aparecer(
          child: MediTarjeta(
            color: c.ambarSuave,
            bordeColor: c.ambar.withAlpha(110),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: c.ambar, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    r.alertasSinAtender == 1
                        ? 'Hay 1 alerta que ningún cuidador ha atendido.'
                        : 'Hay ${r.alertasSinAtender} alertas que ningún cuidador ha atendido.',
                    style: Tema.subtitulo(tamano: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
      Aparecer(
        orden: 1,
        child: Cuadricula(
          anchoMinimo: 150,
          children: [
            MediStat(
              icono: Icons.group_rounded,
              valor: r.usuarios,
              etiqueta: 'Usuarios',
              detalle: r.usuariosInactivos == 0 ? 'Todas activas' : '${r.usuariosInactivos} inactiva(s)',
              onTap: () => shell?.irA(1),
            ),
            MediStat(
              icono: Icons.insights_rounded,
              valor: r.cumplimiento.round(),
              sufijo: '%',
              etiqueta: 'Cumplimiento global',
              color: c.verde,
              fondo: c.verdeSuave,
            ),
            MediStat(
              icono: Icons.medication_rounded,
              valor: r.medicinas,
              etiqueta: 'Medicamentos registrados',
              color: c.azul,
              fondo: c.azulSuave,
            ),
            MediStat(
              icono: Icons.cancel_outlined,
              valor: r.tomasOmitidas,
              etiqueta: 'Dosis omitidas',
              color: c.rojo,
              fondo: c.rojoSuave,
            ),
            MediStat(
              icono: Icons.notification_important_rounded,
              valor: r.alertasSinAtender,
              etiqueta: 'Alertas sin atender',
              color: c.ambar,
              fondo: c.ambarSuave,
            ),
            MediStat(
              icono: Icons.emoji_events_rounded,
              valor: app.puntosTotalesPacientes,
              etiqueta: 'Puntos de pacientes',
              color: c.violeta,
              fondo: c.violetaSuave,
            ),
          ],
        ),
      ),
      const SeccionTitulo('Cumplimiento global · 14 días', icono: Icons.bar_chart_rounded),
      MediTarjeta(child: GraficaCumplimiento(dias: global, alto: 130)),
      const SeccionTitulo('Usuarios por rol', icono: Icons.pie_chart_outline_rounded),
      MediTarjeta(
        child: BarrasHorizontales(
          datos: [
            (etiqueta: 'Pacientes', valor: r.pacientes, color: c.primario),
            (etiqueta: 'Cuidadores', valor: r.cuidadores, color: c.azul),
            (etiqueta: 'Profesionales', valor: r.profesionales, color: c.violeta),
            (etiqueta: 'Administradores', valor: r.administradores, color: c.oro),
          ],
        ),
      ),
    ];

    final derecha = <Widget>[
      const SeccionTitulo('Administración', icono: Icons.tune_rounded),
      herramienta(Icons.group_rounded, 'Usuarios', 'Cuentas, roles y acceso', c.primario, () => shell?.irA(1)),
      const SizedBox(height: 10),
      herramienta(Icons.admin_panel_settings_rounded, 'Roles y permisos', 'Qué puede hacer cada rol', c.oro,
          () => nav.pushNamed(rutaAdminRoles)),
      const SizedBox(height: 10),
      herramienta(Icons.inventory_2_rounded, 'Catálogo de medicamentos', '${r.catalogo} registrados', c.azul,
          () => shell?.irA(2)),
      const SizedBox(height: 10),
      herramienta(Icons.emoji_events_rounded, 'Logros y recompensas', 'Puntos e insignias', c.violeta,
          () => nav.pushNamed(rutaAdminGamificacion)),
      const SizedBox(height: 10),
      herramienta(Icons.notifications_active_rounded, 'Notificaciones', 'Tipos de aviso activos', c.verde,
          () => nav.pushNamed(rutaAdminNotificaciones)),
      const SizedBox(height: 10),
      herramienta(Icons.query_stats_rounded, 'Estadísticas', 'Uso, envíos push y exportar a Excel', c.primario,
          () => nav.pushNamed(rutaAdminEstadisticas)),
      const SizedBox(height: 10),
      herramienta(Icons.campaign_rounded, 'Anuncios', 'Avisos para todos los usuarios', c.ambar,
          () => nav.pushNamed(rutaAdminAnuncios)),
      const SizedBox(height: 10),
      herramienta(Icons.verified_rounded, 'Verificar profesionales', _textoVerificacion(app), c.verde,
          () => nav.pushNamed(rutaAdminProfesionales)),
      const SizedBox(height: 10),
      herramienta(Icons.person_off_rounded, 'Cuentas sin actividad', 'Pacientes que dejaron de registrar tomas',
          c.rojo, () => nav.pushNamed(rutaAdminInactividad)),
      SeccionTitulo('Actividad reciente',
          icono: Icons.history_rounded, accion: 'Ver todo', alPresionar: () => shell?.irA(3)),
      if (eventos.isEmpty)
        Text('Sin actividad registrada.', style: Tema.cuerpo(color: c.textoSuave))
      else
        MediTarjeta(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [for (final e in eventos) FilaEvento(evento: e)]),
        ),
    ];

    return MediPagina(
      ancho: 1200,
      encabezado: const EncabezadoSaludo(subtitulo: 'Administración de MediHora'),
      child: RefreshIndicator(
        onRefresh: app.recargarDatos,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [DosColumnas(izquierda: izquierda, derecha: derecha)],
        ),
      ),
    );
  }

  String _textoVerificacion(AppState app) {
    final porRevisar =
        app.profesionalesRegistrados.where((x) => x.verificacion.tieneCedula && !x.verificacion.verificada).length;
    if (porRevisar > 0) return '$porRevisar por revisar';
    return app.configuracion.exigirVerificacion ? 'Verificación obligatoria' : 'Cédulas profesionales';
  }
}
