import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/medicamento.dart';
import 'package:medihora/domain/services/tarjeta_emergencia.dart';
import 'package:medihora/domain/value_objects/dosis.dart';
import 'package:medihora/domain/value_objects/ficha_emergencia.dart';
import 'package:medihora/domain/value_objects/horario.dart';

/// Pruebas de la nueva funcionalidad de la versión 2.5: tarjeta de emergencia médica.
void main() {
  final hoy = DateTime(2026, 12, 10, 9, 0);

  Medicamento med(String id, String nombre, {bool activo = true, int cada = 8, double cantidad = 1}) => Medicamento(
        id: id,
        usuarioId: 'p1',
        nombre: nombre,
        dosis: Dosis(cantidad: cantidad, unidad: 'tableta'),
        horario: Horario(hora: 8, minuto: 0, intervaloHoras: cada),
        fechaAlta: hoy,
        activo: activo,
      );

  const fichaCompleta = FichaEmergencia(
    tipoSangre: 'O+',
    alergias: 'Penicilina',
    padecimientos: 'Diabetes tipo 2',
    contactoNombre: 'Ana (hija)',
    contactoTelefono: '418-123-4567',
  );

  group('Tarjeta de emergencia', () {
    test('E1 · caso esperado: ficha completa y medicamentos activos', () {
      final t = GeneradorTarjetaEmergencia.generar(
        nombrePaciente: 'María González',
        edad: 68,
        ficha: fichaCompleta,
        medicamentos: [med('1', 'Metformina 850 mg', cada: 12), med('2', 'Losartán 50 mg', cada: 24)],
        ahora: hoy,
      );
      expect(t.completa, isTrue);
      expect(t.nombre, 'María González, 68 años');
      expect(t.datos.map((d) => d.etiqueta).toList(), ['Tipo de sangre', 'Alergias', 'Padecimientos', 'Contacto de emergencia']);
      expect(t.datos.last.valor, 'Ana (hija) · 418 123 4567');
      // Ordenados alfabéticamente y con su frecuencia.
      expect(t.medicamentos.first.startsWith('Losartán 50 mg'), isTrue);
      expect(t.medicamentos.first.endsWith('Una vez al día'), isTrue);
      expect(t.textoQr.startsWith('EMERGENCIA MÉDICA · MediHora'), isTrue);
      expect(t.textoQr, contains('Alergias: Penicilina'));
      expect(t.textoQr, contains('Actualizado: 10/12/2026'));
      expect(t.medicamentosOmitidos, 0);
    });

    test('E2 · caso de error: teléfono inválido y contacto incompleto', () {
      const conTelefonoCorto = FichaEmergencia(contactoNombre: 'Ana', contactoTelefono: '12345');
      expect(conTelefonoCorto.validar(), contains('El teléfono debe tener 10 dígitos.'));

      const sinTelefono = FichaEmergencia(contactoNombre: 'Ana');
      expect(sinTelefono.validar(), contains('Escribe el teléfono del contacto de emergencia.'));

      const sangreInvalida = FichaEmergencia(tipoSangre: 'Z+');
      expect(sangreInvalida.validar(), contains('Elige un tipo de sangre de la lista.'));

      final larga = FichaEmergencia(alergias: 'x' * 201);
      expect(larga.validar().single, contains('máximo 200'));

      expect(fichaCompleta.validar(), isEmpty);
      // Formatos de teléfono aceptados.
      expect(FichaEmergencia.normalizarTelefono('+52 418 123 4567'), '4181234567');
      expect(FichaEmergencia.normalizarTelefono('(418) 123-4567'), '4181234567');
    });

    test('E3 · situación no esperada: ficha vacía y sin medicamentos', () {
      final t = GeneradorTarjetaEmergencia.generar(
        nombrePaciente: 'Pedro',
        edad: 0,
        ficha: FichaEmergencia.vacia,
        medicamentos: const [],
        ahora: hoy,
      );
      expect(FichaEmergencia.vacia.estaVacia, isTrue);
      expect(t.completa, isFalse);
      expect(t.faltantes, hasLength(3));
      expect(t.datos, isEmpty);
      expect(t.medicamentos, isEmpty);
      expect(t.nombre, 'Pedro');
      expect(t.textoQr, isNot(contains('Medicamentos:')));
    });

    test('E4 · muchos medicamentos: el QR no pasa del límite y resume los que faltan', () {
      final muchos = [for (var i = 0; i < 40; i++) med('$i', 'Medicamento de prueba número $i 500 mg')];
      final t = GeneradorTarjetaEmergencia.generar(
        nombrePaciente: 'María González',
        edad: 68,
        ficha: fichaCompleta,
        medicamentos: muchos,
        ahora: hoy,
      );
      expect(t.textoQr.length, lessThanOrEqualTo(TarjetaEmergencia.maxTextoQr));
      expect(t.medicamentosOmitidos, greaterThan(0));
      expect(t.textoQr, contains('+${t.medicamentosOmitidos} más'));
      expect(t.medicamentos, hasLength(40)); // En pantalla se muestran todos.
    });

    test('E5 · privacidad: excluye medicamentos inactivos o si el paciente lo desactiva', () {
      final meds = [med('1', 'Metformina 850 mg'), med('2', 'Amoxicilina 500 mg', activo: false)];
      final t = GeneradorTarjetaEmergencia.generar(
          nombrePaciente: 'María', edad: 68, ficha: fichaCompleta, medicamentos: meds, ahora: hoy);
      expect(t.medicamentos, hasLength(1));
      expect(t.textoQr, isNot(contains('Amoxicilina')));

      final sinMeds = GeneradorTarjetaEmergencia.generar(
          nombrePaciente: 'María',
          edad: 68,
          ficha: fichaCompleta.copiarCon(incluirMedicamentos: false),
          medicamentos: meds,
          ahora: hoy);
      expect(sinMeds.medicamentos, isEmpty);
      expect(sinMeds.textoQr, isNot(contains('Metformina')));
    });

    test('E6 · se guarda y se recupera igual (mapa)', () {
      final f = fichaCompleta.copiarCon(notas: 'Usa marcapasos', actualizada: hoy);
      final r = FichaEmergencia.deMapa(f.aMapa());
      expect(r.tipoSangre, 'O+');
      expect(r.notas, 'Usa marcapasos');
      expect(r.actualizada, hoy);
      expect(FichaEmergencia.deMapa(const {'tipoSangre': 'XX'}).tipoSangre, isNull);
    });
  });
}
