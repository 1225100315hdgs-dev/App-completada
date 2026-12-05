import 'package:flutter/material.dart';

import '../domain/value_objects/permisos.dart';
import '../domain/value_objects/rol.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/dashboard.dart';
import '../presentation/widgets/medi_pagina.dart';

/// Matriz de roles y permisos. Es informativa: los permisos se aplican en la app
/// (AppState) y en la base de datos (políticas RLS); cambiar el rol de una cuenta
/// se hace desde Usuarios.
class AdminRolesScreen extends StatelessWidget {
  /// Crea [AdminRolesScreen] con los datos indicados.
  const AdminRolesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return MediPagina(
      ancho: 1000,
      titulo: 'Roles y permisos',
      subtitulo: 'Cada rol ve únicamente lo que le corresponde',
      accionSuperior: const BotonVolver(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          for (final rol in RolUsuario.values) ...[
            MediTarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colorDeRol(context, rol).withAlpha(context.esOscuro ? 50 : 28),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(iconoDeRol(rol), color: colorDeRol(context, rol)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(rol.etiqueta, style: Tema.subtitulo(tamano: 17)),
                            Text(rol.descripcion, style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final p in Permiso.values)
                    if (tienePermiso(rol, p))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_rounded, size: 18, color: c.verde),
                            const SizedBox(width: 8),
                            Expanded(child: Text(p.etiqueta, style: Tema.cuerpo(tamano: 14.5))),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          MediTarjeta(
            color: c.campo,
            child: Text(
              'Seguridad: además de la app, la base de datos (Supabase RLS) impide que una cuenta lea '
              'o modifique datos de pacientes que no la autorizaron. El rol de administrador no se puede '
              'elegir al registrarse.',
              style: Tema.cuerpo(color: c.textoSuave, tamano: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
