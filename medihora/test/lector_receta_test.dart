import 'package:flutter_test/flutter_test.dart';
import 'package:medihora/domain/entities/medicamento_catalogo.dart';
import 'package:medihora/domain/services/lector_receta.dart';
import 'package:medihora/domain/value_objects/estados.dart';

void main() {
  group('Lector de recetas', () {
    test('receta típica con encabezado del médico y dos medicamentos', () {
      const texto = '''
Dr. Juan Pérez López
Médico General  Cédula Prof. 1234567
Paciente: María González   Edad: 68 años
Fecha: 20/11/2026
Rx
1. Paracetamol 500 mg tabletas
Tomar 1 tableta cada 8 horas por 5 días
2. Amoxicilina 500mg cápsulas
1 cap c/8hrs x 7 dias después de los alimentos
Firma
''';
      final r = LectorReceta.leer(texto);
      expect(r.length, 2);

      expect(r[0].nombre, 'Paracetamol 500 mg');
      expect(r[0].cantidad, 1);
      expect(r[0].unidad, 'tableta');
      expect(r[0].cadaHoras, 8);
      expect(r[0].dias, 5);
      expect(r[0].completo, isTrue);

      expect(r[1].nombre, 'Amoxicilina 500 mg');
      expect(r[1].cantidad, 1);
      expect(r[1].unidad, 'cápsula');
      expect(r[1].cadaHoras, 8);
      expect(r[1].dias, 7);
      expect(r[1].indicacion, IndicacionAlimento.despuesDeComer);
    });

    test('todo en una línea, uso continuo y hora sugerida', () {
      final r = LectorReceta.leer('Losartán 50 mg una tableta al día en la mañana, uso continuo');
      expect(r.single.nombre, 'Losartán 50 mg');
      expect(r.single.cantidad, 1);
      expect(r.single.unidad, 'tableta');
      expect(r.single.cadaHoras, 24);
      expect(r.single.continuo, isTrue);
      expect(r.single.dias, isNull);
      expect(r.single.horaSugerida, 8);
      expect(r.single.faltantes, isEmpty);
    });

    test('veces al día, semanas y en ayunas', () {
      final r = LectorReceta.leer('Omeprazol 20 mg\n1 cápsula dos veces al día en ayunas durante 2 semanas');
      expect(r.single.nombre, 'Omeprazol 20 mg');
      expect(r.single.cadaHoras, 12);
      expect(r.single.dias, 14);
      expect(r.single.indicacion, IndicacionAlimento.antesDeComer);
    });

    test('jarabe: la dosis en ml no se confunde con el tamaño del frasco', () {
      final r = LectorReceta.leer('Ambroxol jarabe 30 mg/5 ml frasco con 120 ml\nTomar 5 ml cada 12 horas por 7 días');
      expect(r.single.nombre, 'Ambroxol 30 mg/5 ml');
      expect(r.single.cantidad, 5);
      expect(r.single.unidad, 'ml');
      expect(r.single.cadaHoras, 12);
    });

    test('media tableta y medicamento en la noche', () {
      final r = LectorReceta.leer('- Clonazepam 2 mg\n1/2 tableta antes de dormir por 30 días');
      expect(r.single.cantidad, 0.5);
      expect(r.single.cadaHoras, 24);
      expect(r.single.horaSugerida, 21);
      expect(r.single.dias, 30);
    });

    test('frecuencia que la app no maneja queda señalada, no se inventa', () {
      final r = LectorReceta.leer('Alendronato 70 mg 1 tableta cada 7 días');
      expect(r.single.cadaHoras, isNull);
      expect(r.single.frecuenciaNoSoportada, isNotNull);
      expect(r.single.faltantes, contains('frecuencia'));
    });

    test('datos faltantes se reportan', () {
      final r = LectorReceta.leer('Metformina 850 mg');
      expect(r.single.nombre, 'Metformina 850 mg');
      expect(r.single.faltantes, containsAll(['dosis', 'frecuencia', 'duración']));
    });

    test('usa el nombre del catálogo aunque el OCR tenga un error', () {
      const catalogo = [MedicamentoCatalogo(id: 'cat-1', nombre: 'Paracetamol', presentacion: 'Tableta 500 mg')];
      final r = LectorReceta.leer('Paracetamo1 500 mg\ntomar 1 tableta c/6 hrs x 3 dias', catalogo: catalogo);
      expect(r.single.catalogoId, 'cat-1');
      expect(r.single.nombre, 'Paracetamol 500 mg');
      expect(r.single.cadaHoras, 6);
      expect(r.single.dias, 3);
    });

    test('receta impresa en mayúsculas', () {
      final r = LectorReceta.leer('IBUPROFENO 400 MG TABS\nTOMAR 1 TAB C/8 HRS POR 3 DIAS CON ALIMENTOS\n'
          'LORATADINA 10 MG\nUNA TABLETA CADA 24 HORAS X 10 DIAS');
      expect(r.length, 2);
      expect(r[0].nombre, 'Ibuprofeno 400 mg');
      expect(r[0].cadaHoras, 8);
      expect(r[0].dias, 3);
      expect(r[0].indicacion, IndicacionAlimento.despuesDeComer);
      expect(r[1].nombre, 'Loratadina 10 mg');
      expect(r[1].cantidad, 1);
      expect(r[1].cadaHoras, 24);
      expect(r[1].dias, 10);
    });

    test('texto sin medicamentos no devuelve nada', () {
      expect(LectorReceta.leer('Dr. Juan Pérez\nCédula 123456\nTel. 418 123 4567'), isEmpty);
      expect(LectorReceta.leer(''), isEmpty);
    });
  });
}
