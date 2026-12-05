import 'package:flutter/material.dart';

import '../domain/value_objects/resumen_agua.dart';
import '../presentation/app_scope.dart';
import '../presentation/tema.dart';
import '../presentation/widgets/componentes.dart';
import '../presentation/widgets/medi_pagina.dart';

/// "Confirmación": se muestra después de confirmar una toma desde el aviso.
/// Ofrece sumar un vaso de agua, porque casi todas las medicinas se toman con agua.
class ConfirmacionScreen extends StatefulWidget {
  /// Crea [ConfirmacionScreen] con los datos indicados.
  const ConfirmacionScreen({super.key});

  @override
  State<ConfirmacionScreen> createState() => _ConfirmacionScreenState();
}

class _ConfirmacionScreenState extends State<ConfirmacionScreen> {
  bool _aguaRegistrada = false;

  Future<void> _sumarAgua() async {
    final app = AppScope.leer(context);
    final error = await app.registrarAgua(vasoMl, conMedicina: true);
    if (!mounted) return;
    if (error == null) setState(() => _aguaRegistrada = true);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final dias = app.racha.dias;
    final agua = app.resumenAguaDe(app.ahora);

    return MediPagina(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(color: context.c.verdeSuave, shape: BoxShape.circle),
                child: Icon(Icons.check_circle, size: 100, color: context.c.verde),
              ),
              const SizedBox(height: 24),
              Text('¡Muy bien!', style: Tema.titulo(tamano: 36)),
              const SizedBox(height: 6),
              Text(
                'Tu toma quedó registrada.',
                textAlign: TextAlign.center,
                style: Tema.cuerpo(tamano: 20),
              ),
              const SizedBox(height: 20),
              if (dias > 0)
                MediTarjeta(
                  color: context.c.verdeSuave,
                  bordeColor: context.c.verde.withAlpha(120),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_fire_department, color: context.c.verde, size: 36),
                      const SizedBox(width: 10),
                      Text(
                        dias == 1 ? 'Racha: 1 día seguido' : 'Racha: $dias días seguidos',
                        style: Tema.subtitulo(color: context.c.verde),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              if (_aguaRegistrada)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.water_drop, color: context.c.primario),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Vaso registrado. Llevas ${agua.consumidoMl} de ${agua.metaMl} ml.',
                        style: Tema.cuerpo(tamano: 16),
                      ),
                    ),
                  ],
                )
              else
                BotonSecundario(
                  texto: 'La tomé con agua (+$vasoMl ml)',
                  icono: Icons.water_drop_outlined,
                  onPressed: _sumarAgua,
                ),
              const SizedBox(height: 20),
              BotonPrimario(
                texto: 'Entendido',
                icono: Icons.check,
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
