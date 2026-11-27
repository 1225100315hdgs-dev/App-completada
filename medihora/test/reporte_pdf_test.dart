import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/data/datos_demo.dart';
import 'package:medihora/data/exportacion/reporte_pdf.dart';
import 'package:medihora/data/memoria_medihora_repository.dart';
import 'package:medihora/domain/entities/toma_detalle.dart';
import 'package:medihora/domain/services/aviso_service.dart';
import 'package:medihora/domain/value_objects/estados.dart';
import 'package:medihora/domain/value_objects/reporte_salud.dart';
import 'package:medihora/presentation/app_state.dart';

import 'dominio_test.dart';

/// Pruebas del reporte exportable en PDF ("Exportar mis datos").

class _SinAviso implements AvisoService {
  @override
  bool get disponible => false;

  @override
  Future<void> mostrar(TomaDetalle detalle) async {}
}

final DateTime _ahora = DateTime(2026, 10, 16, 15, 0);

Future<AppState> _paciente() async {
  final repo = MemoriaMediHoraRepository();
  await sembrarDatosDemo(repo, _ahora);
  final app = AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => _ahora);
  addTearDown(app.dispose);
  await app.iniciar();
  expect(await app.iniciarSesion(correoPacienteDemo, contrasenaDemo), isNull);
  return app;
}

ByteData _fuente(String nombre) {
  final bytes = File('assets/fonts/$nombre').readAsBytesSync();
  return ByteData.sublistView(bytes);
}

void main() {
  group('Reporte de salud', () {
    test('solo el paciente puede generar su reporte', () async {
      final repo = MemoriaMediHoraRepository();
      await sembrarDatosDemo(repo, _ahora);
      final app = AppState(repo: repo, avisos: _SinAviso(), alertas: AlertaFalsa(), reloj: () => _ahora);
      addTearDown(app.dispose);
      await app.iniciar();
      expect(app.reporteDeSalud(), isNull); // sin sesión
      await app.iniciarSesion(correoCuidadorDemo, contrasenaDemo);
      expect(app.reporteDeSalud(), isNull); // un cuidador no exporta datos ajenos
    });

    test('los totales coinciden con las dosis del periodo y no cuenta las futuras', () async {
      final app = await _paciente();
      final r = app.reporteDeSalud(const OpcionesReporte(periodo: PeriodoReporte.mes))!;
      final desde = DateTime(2026, 9, 17);
      final esperadas = app.todasMisTomas
          .where((d) => !d.toma.fechaHoraProgramada.isBefore(desde) && !d.toma.fechaHoraProgramada.isAfter(_ahora))
          .toList();
      expect(r.desde, desde);
      expect(r.resumen.programadas, esperadas.length);
      expect(r.resumen.tomadas, esperadas.where((d) => d.toma.estado == EstadoToma.tomada).length);
      expect(r.resumen.omitidas, esperadas.where((d) => d.toma.estado == EstadoToma.omitida).length);
      expect(r.resumen.tomadas + r.resumen.omitidas + r.resumen.sinRegistrar, r.resumen.programadas);
      expect(r.tomas.every((t) => !t.programada.isAfter(_ahora)), isTrue);
      // De la más reciente a la más antigua.
      for (var i = 1; i < r.tomas.length; i++) {
        expect(!r.tomas[i].programada.isAfter(r.tomas[i - 1].programada), isTrue);
      }
      // La suma por medicamento cuadra con el total.
      expect(r.medicamentos.fold<int>(0, (s, m) => s + m.programadas), r.resumen.programadas);
    });

    test('la gráfica es diaria hasta 31 días y semanal en periodos largos', () async {
      final app = await _paciente();
      final semana = app.reporteDeSalud(const OpcionesReporte(periodo: PeriodoReporte.semana))!;
      expect(semana.graficaSemanal, isFalse);
      expect(semana.grafica.length, 7);
      expect(semana.grafica.last.desde, DateTime(2026, 10, 16));
      final trimestre = app.reporteDeSalud(const OpcionesReporte(periodo: PeriodoReporte.trimestre))!;
      expect(trimestre.graficaSemanal, isTrue);
      expect(trimestre.grafica.every((p) => p.desde.weekday == DateTime.monday), isTrue);
      final suma = trimestre.grafica.fold<int>(0, (s, p) => s + p.programadas);
      expect(suma, trimestre.resumen.programadas);
    });

    test('las secciones desmarcadas no se incluyen', () async {
      final app = await _paciente();
      final r = app.reporteDeSalud(const OpcionesReporte(secciones: {SeccionReporte.historial}))!;
      expect(r.medicamentos, isEmpty);
      expect(r.agua, isEmpty);
      expect(r.comidas, isEmpty);
      expect(r.cuidadores, isEmpty);
      expect(r.progreso, isNull);
      expect(r.tomas, isNotEmpty);
      // El resumen siempre va.
      expect(r.resumen.programadas, greaterThan(0));
    });

    test('nombre de archivo limpio', () async {
      final app = await _paciente();
      final r = app.reporteDeSalud()!;
      expect(RegExp(r'^MediHora_reporte_[A-Za-z0-9_]+_2026-10-16\.pdf$').hasMatch(r.nombreArchivo), isTrue, reason: r.nombreArchivo);
    });

    test('genera un PDF válido con todas las secciones', () async {
      final app = await _paciente();
      final generador = GeneradorReportePdf(
        fuente: _fuente('FiraSans-Regular.ttf'),
        fuenteNegrita: _fuente('FiraSans-Bold.ttf'),
      );
      for (final periodo in PeriodoReporte.values) {
        final r = app.reporteDeSalud(OpcionesReporte(periodo: periodo))!;
        final bytes = await generador.generar(r);
        expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
        expect(bytes.length, greaterThan(10000));
        final destino = Platform.environment['MEDIHORA_PDF_SALIDA'];
        if (destino != null) {
          File('$destino/reporte_${periodo.name}.pdf').writeAsBytesSync(bytes);
        }
      }
    });
  });
}
