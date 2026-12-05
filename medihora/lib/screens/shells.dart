import 'package:flutter/material.dart';

import '../presentation/widgets/shell_navegacion.dart';
import 'admin_bitacora_screen.dart';
import 'admin_catalogo_screen.dart';
import 'admin_home_screen.dart';
import 'admin_usuarios_screen.dart';
import 'configuracion_screen.dart';
import 'cuidador_alertas_screen.dart';
import 'cuidador_home_screen.dart';
import 'historial_screen.dart';
import 'medicamentos_screen.dart';
import 'notificaciones_screen.dart';
import 'principal_screen.dart';
import 'profesional_home_screen.dart';
import 'progreso_screen.dart';

/// PACIENTE: Hoy, Medicamentos, Progreso (juegos y recompensas), Historial y Perfil.
/// Cuidadores, profesionales, agenda, recordatorios, agua y comidas se abren desde "Hoy" y "Perfil".
class PacienteShell extends StatelessWidget {
  /// Crea [PacienteShell] con los datos indicados.
  const PacienteShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShellNavegacion(
      celebrar: true,
      destinos: [
        DestinoShell(
          icono: Icons.today_outlined,
          iconoActivo: Icons.today_rounded,
          etiqueta: 'Hoy',
          pantalla: PrincipalScreen(),
        ),
        DestinoShell(
          icono: Icons.medication_outlined,
          iconoActivo: Icons.medication_rounded,
          etiqueta: 'Medicinas',
          pantalla: MedicamentosScreen(),
        ),
        DestinoShell(
          icono: Icons.emoji_events_outlined,
          iconoActivo: Icons.emoji_events_rounded,
          etiqueta: 'Progreso',
          pantalla: ProgresoScreen(),
        ),
        DestinoShell(
          icono: Icons.insights_outlined,
          iconoActivo: Icons.insights_rounded,
          etiqueta: 'Historial',
          pantalla: HistorialScreen(),
        ),
        DestinoShell(
          icono: Icons.person_outline_rounded,
          iconoActivo: Icons.person_rounded,
          etiqueta: 'Perfil',
          pantalla: ConfiguracionScreen(),
        ),
      ],
    );
  }
}

/// FAMILIAR O CUIDADOR: Inicio, Alertas, Avisos y Perfil.
class CuidadorShell extends StatelessWidget {
  /// Crea [CuidadorShell] con los datos indicados.
  const CuidadorShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellNavegacion(
      destinos: [
        const DestinoShell(
          icono: Icons.home_outlined,
          iconoActivo: Icons.home_rounded,
          etiqueta: 'Inicio',
          pantalla: CuidadorHomeScreen(),
        ),
        DestinoShell(
          icono: Icons.crisis_alert_outlined,
          iconoActivo: Icons.crisis_alert_rounded,
          etiqueta: 'Alertas',
          pantalla: const CuidadorAlertasScreen(),
          contador: (app) => app.alertasRecibidas.where((a) => !a.alerta.atendida).length,
        ),
        DestinoShell(
          icono: Icons.notifications_none_rounded,
          iconoActivo: Icons.notifications_rounded,
          etiqueta: 'Avisos',
          pantalla: const NotificacionesScreen(enPestana: true),
          contador: (app) => app.notificacionesSinLeer,
        ),
        const DestinoShell(
          icono: Icons.person_outline_rounded,
          iconoActivo: Icons.person_rounded,
          etiqueta: 'Perfil',
          pantalla: ConfiguracionScreen(),
        ),
      ],
    );
  }
}

/// PROFESIONAL DE SALUD: Pacientes, Avisos y Perfil.
class ProfesionalShell extends StatelessWidget {
  /// Crea [ProfesionalShell] con los datos indicados.
  const ProfesionalShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ShellNavegacion(
      destinos: [
        const DestinoShell(
          icono: Icons.groups_outlined,
          iconoActivo: Icons.groups_rounded,
          etiqueta: 'Pacientes',
          pantalla: ProfesionalHomeScreen(),
        ),
        DestinoShell(
          icono: Icons.notifications_none_rounded,
          iconoActivo: Icons.notifications_rounded,
          etiqueta: 'Avisos',
          pantalla: const NotificacionesScreen(enPestana: true),
          contador: (app) => app.notificacionesSinLeer,
        ),
        const DestinoShell(
          icono: Icons.person_outline_rounded,
          iconoActivo: Icons.person_rounded,
          etiqueta: 'Perfil',
          pantalla: ConfiguracionScreen(),
        ),
      ],
    );
  }
}

/// ADMINISTRADOR: Resumen, Usuarios, Catálogos, Actividad y Perfil.
class AdminShell extends StatelessWidget {
  /// Crea [AdminShell] con los datos indicados.
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShellNavegacion(
      destinos: [
        DestinoShell(
          icono: Icons.space_dashboard_outlined,
          iconoActivo: Icons.space_dashboard_rounded,
          etiqueta: 'Resumen',
          pantalla: AdminHomeScreen(),
        ),
        DestinoShell(
          icono: Icons.group_outlined,
          iconoActivo: Icons.group_rounded,
          etiqueta: 'Usuarios',
          pantalla: AdminUsuariosScreen(),
        ),
        DestinoShell(
          icono: Icons.inventory_2_outlined,
          iconoActivo: Icons.inventory_2_rounded,
          etiqueta: 'Catálogo',
          pantalla: AdminCatalogoScreen(enPestana: true),
        ),
        DestinoShell(
          icono: Icons.history_outlined,
          iconoActivo: Icons.history_rounded,
          etiqueta: 'Actividad',
          pantalla: AdminBitacoraScreen(),
        ),
        DestinoShell(
          icono: Icons.person_outline_rounded,
          iconoActivo: Icons.person_rounded,
          etiqueta: 'Perfil',
          pantalla: ConfiguracionScreen(),
        ),
      ],
    );
  }
}
