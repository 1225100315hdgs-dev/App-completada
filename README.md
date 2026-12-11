# MediHora

**Recordatorio y seguimiento de medicamentos** para pacientes, familiares o cuidadores y
profesionales de salud. Aplicación móvil hecha en Flutter, con Supabase como servidor.

![Versión](https://img.shields.io/badge/versión-2.9.0%20(12)-0E8A8F) ![Plataforma](https://img.shields.io/badge/Android-7.0%2B-3DDC84) ![Flutter](https://img.shields.io/badge/Flutter-3.44%2B-02569B)

## Descripción

Muchas personas mayores y pacientes con tratamientos largos olvidan tomar sus medicinas a tiempo o
no recuerdan si ya tomaron una dosis. MediHora les recuerda cada toma a la hora que indicó su
profesional de salud, aunque la app esté cerrada, y lleva el registro de lo que tomaron, lo que
quedó pendiente y lo que se omitió.

La app conecta a tres tipos de usuario. El **paciente** registra sus medicinas, incluso escaneando
su receta con la cámara, y confirma cada dosis. El **familiar o cuidador**, solo con autorización
del paciente, recibe una alerta cuando una dosis queda sin registrar. El **profesional de salud**
revisa el cumplimiento y propone ajustes que el paciente acepta o rechaza. Un **administrador**
gestiona usuarios, roles y el catálogo de medicamentos.

MediHora ayuda a seguir el horario indicado por el profesional de salud: **no da consejos médicos,
no recomienda dosis y nunca cambia un tratamiento por su cuenta**. Los avisos no muestran el nombre
de la medicina en la pantalla de bloqueo.

## Características principales

1. **Recordatorios de cada dosis** antes de la hora, a la hora exacta, si queda pendiente y un segundo aviso, aunque la app esté cerrada o el teléfono se reinicie.
2. **Agregar medicinas** con dosis, hora de la primera toma, cada cuántas horas, duración, indicación con alimentos y existencias.
3. **Escanear la receta** con la cámara (reconocimiento de texto en el teléfono) para llenar el formulario automáticamente.
4. **Agenda e historial de tomas** con filtros por fecha, medicamento y estado, y racha de días cumplidos.
5. **Cuidadores con consentimiento**: el paciente decide quién ve sus tomas y qué puede ver; el cuidador recibe alertas de dosis pendientes y puede llamar o escribir por WhatsApp.
6. **Seguimiento del profesional de salud**: cumplimiento, diario de salud y propuestas de cambio que solo se aplican si el paciente las acepta.
7. **Citas médicas, diario de salud, consumo de agua y lista de farmacia** con aviso cuando una medicina se está acabando.
8. **Modo fácil** con letra grande y **exportación** de los datos del paciente en PDF.
9. **Tarjeta de emergencia médica** *(nuevo en 2.5)*: tipo de sangre, alergias, padecimientos, contacto y medicamentos activos en una tarjeta con letra grande y un **código QR** que cualquier cámara lee sin internet ni la app. Los datos se guardan solo en el teléfono.
10. **Preparar viaje** *(nuevo en 2.6)*: eliges las fechas de salida y regreso, y la app cuenta las tomas que ya tienes programadas en esos días, te dice cuánto llevar de cada medicamento (con días de reserva), si tus existencias alcanzan y te deja marcar lo que ya empacaste. No cambia dosis ni horarios.
11. **¿Ya me lo tomé?** *(nuevo en 2.7)*: responde en letra grande, por cada medicamento, si ya confirmaste la toma de hoy, si quedó sin confirmar u omitida, y cuál es la siguiente. Ayuda a no tomar doble por olvido; no indica tomar ni repetir dosis.
12. **Aviso de medicamento repetido** *(nuevo en 2.7)*: al registrar un medicamento, avisa si ya tienes uno activo con el mismo nombre (sin importar acentos, mayúsculas o concentración). Solo avisa; tú decides si lo guardas.
13. **Preguntas para mi médico** *(nuevo en 2.7)*: anota tus dudas cuando te surjan, llévalas a tu próxima cita, márcalas como respondidas con lo que te dijo el médico y compártelas. Se guardan solo en el teléfono.
14. **Medicamentos por surtir** *(cuidador, nuevo en 2.8)*: junta en una sola lista los medicamentos que se acaban en 3, 7 o 14 días de todas las personas a su cuidado, con los urgentes primero, para comprarlos en una visita a la farmacia y compartir la lista.
15. **Patrones de cumplimiento** *(profesional y cuidador, nuevo en 2.8)*: en el seguimiento de un paciente, muestra el cumplimiento por parte del día, día de la semana y medicamento en los últimos 14, 30 o 90 días, y resume lo más notable. Solo describe los datos; no propone cambios de horario ni dosis.
16. **Cuentas sin actividad** *(administrador, nuevo en 2.8)*: lista a los pacientes con tratamiento activo que llevan 3, 7, 14 o 30 días sin registrar tomas o que nunca han registrado una, para darles seguimiento. Solo usa fechas, sin mostrar medicamentos ni datos de salud.
17. **Asistente de voz** *(nuevo en 2.9)*: tocas el micrófono y preguntas con tus palabras: «¿ya me tomé la metformina?», «¿qué me toca?», «ya me tomé la pastilla», «¿cuántas me quedan de losartán?», «anota una pregunta para el doctor…» o «llama a mi hija». Responde en pantalla y en voz alta, tolera pequeños errores del reconocimiento y nunca registra una toma ni llama sin que toques el botón.
18. **Llenar mi pastillero** *(nuevo en 2.9)*: convierte tus horarios en una cuadrícula como la de un pastillero semanal (días × mañana, tarde y noche), con fracciones (½, ¼) y el total de la semana. Marcas cada compartimento al llenarlo, lo puedes escuchar en voz alta y avisa si no te alcanzan las pastillas. Los jarabes, gotas o inyecciones se listan aparte.
19. **Foto de la pastilla** *(nuevo en 2.9)*: le tomas foto a la pastilla o a la caja desde el detalle del medicamento y aparece en «¿Ya me lo tomé?», en el pastillero y en las respuestas del asistente, para reconocerla fácil. Se guarda solo en el teléfono.
10. **Panel de administración**: usuarios y roles, catálogo de medicamentos, estadísticas, anuncios y verificación de profesionales.

## Capturas de pantalla

| Inicio | Iniciar sesión | Inicio del paciente | Nueva medicina |
|:-:|:-:|:-:|:-:|
| <img src="docs/screenshots/01-inicio-app.jpg" width="190" alt="Pantalla de inicio"> | <img src="docs/screenshots/02-iniciar-sesion.jpg" width="190" alt="Iniciar sesión"> | <img src="docs/screenshots/03-inicio-paciente.jpg" width="190" alt="Inicio del paciente"> | <img src="docs/screenshots/04-nueva-medicina.jpg" width="190" alt="Nueva medicina"> |
| **Agenda de tomas** | **Recordatorios** | **Cuidador** | **Historial** |
| <img src="docs/screenshots/05-agenda-tomas.jpg" width="190" alt="Agenda de tomas"> | <img src="docs/screenshots/06-recordatorios.jpg" width="190" alt="Recordatorios"> | <img src="docs/screenshots/07-cuidador.jpg" width="190" alt="Inicio del cuidador"> | <img src="docs/screenshots/08-historial.jpg" width="190" alt="Historial"> |

Las capturas usan cuentas y medicinas de prueba; no contienen datos personales reales.

## Tecnologías

| Área | Tecnología |
|---|---|
| Lenguaje y framework | Dart 3.12+, Flutter 3.44+ (Material 3) |
| Servidor y base de datos | Supabase: autenticación, PostgreSQL con reglas de seguridad por usuario (RLS) y funciones |
| Notificaciones | `flutter_local_notifications` + `timezone` (recordatorios locales); Firebase Cloud Messaging (`firebase_core`, `firebase_messaging`) para avisos push |
| Reconocimiento de texto | `google_mlkit_text_recognition` + `image_picker` (escanear receta, sin internet) |
| Documentos y compartir | `pdf`, `printing`, `share_plus` |
| Otros | `shared_preferences`, `url_launcher` (llamar o WhatsApp), `flutter_tts` (lectura en voz alta), `intl` |
| Arquitectura | Arquitectura limpia por capas, patrón Repository, Builder, Adapter y estado con `ChangeNotifier` |
| Pruebas | `flutter_test` (pruebas unitarias y de widgets) |
| Distribución | APK firmado con keystore propio, publicado en GitHub Releases |

## Descargar e instalar (Android)

Requiere un teléfono con **Android 7.0 o superior**.

1. En el teléfono, abre la versión más reciente:
   **https://github.com/1225100315hdgs-dev/App-completada/releases/latest**
2. En «Assets», toca **MediHora-2.4.0.apk** para descargarlo.
3. Abre el archivo. Si Android lo pide, permite que tu navegador instale aplicaciones
   (*Ajustes → Instalar apps desconocidas*) solo para este archivo, y desactívalo al terminar.
4. Toca **Instalar** y luego **Abrir**.
5. Crea una cuenta y acepta el permiso de notificaciones para recibir los recordatorios.

## Instalación para desarrollo

```bash
git clone https://github.com/1225100315hdgs-dev/App-completada.git
cd App-completada/medihora
flutter pub get
flutter run                 # modo demostración, sin servidor
flutter test                # pruebas automáticas
```

Para conectarse al servidor real y firmar la versión de publicación se necesitan archivos privados
(`env.json` y `android/key.properties` con su keystore) que **no** están en este repositorio y están
excluidos en `.gitignore`. Con ellos, el APK se genera con:

```bash
flutter build apk --release --dart-define-from-file=env.json
```

## Estructura del proyecto

```text
App-completada/
├── README.md                  ← este archivo
├── docs/screenshots/          ← capturas usadas en el README
└── medihora/                  ← proyecto Flutter
    ├── lib/
    │   ├── main.dart          ← punto de entrada
    │   ├── app.dart           ← tema, rutas y arranque
    │   ├── core/              ← utilidades: fechas, ids, errores, seguridad, configuración
    │   ├── domain/            ← reglas del negocio, sin dependencias de Flutter
    │   │   ├── entities/      ← Medicamento, Toma, Usuario, Cuidador, CitaMedica…
    │   │   ├── value_objects/ ← Horario, Dosis, Correo, Contacto…
    │   │   ├── builders/      ← MedicamentoBuilder (patrón Builder)
    │   │   ├── repositories/  ← contrato MedihoraRepository
    │   │   └── services/      ← planificador de recordatorios, lector de recetas, alertas…
    │   ├── data/              ← implementaciones: Supabase, memoria local, notificaciones, adaptadores
    │   ├── presentation/      ← AppState (ChangeNotifier), tema, widgets reutilizables, OCR y PDF
    │   └── screens/           ← pantallas de paciente, cuidador, profesional y administrador
    ├── test/                  ← pruebas unitarias y de widgets
    ├── assets/                ← ícono y fuentes
    ├── android/  ios/         ← proyectos nativos
    ├── PRIVACIDAD.md          ← aviso de privacidad
    └── pubspec.yaml           ← dependencias y versión (2.9.0+12)
```

## Ejemplos de código documentado (dartdoc)

Todas las clases y miembros públicos están documentados con comentarios `///` (unas 2,260 líneas). La regla `public_member_api_docs` del analizador está activada para que no quede nada sin documentar. Algunos ejemplos:

**1. Horario de tomas** (`medihora/lib/domain/value_objects/horario.dart`)

```dart
/// Hora de la primera toma y el intervalo entre tomas.
///
/// A partir de este valor la app calcula todas las tomas del día y la próxima
/// toma pendiente; nunca cambia el horario por su cuenta.
///
/// Ejemplo: primera toma a las 8:00 y después cada 8 horas.
/// ```dart
/// const horario = Horario(hora: 8, minuto: 0, intervaloHoras: 8);
/// horario.tomasDelDia(DateTime(2026, 12, 4));
/// // [2026-12-04 08:00, 2026-12-04 16:00]
/// horario.proximaDesde(DateTime(2026, 12, 4, 10, 30));
/// // 2026-12-04 16:00
/// ```
class Horario {
  /// La fecha y hora de esta toma en el día indicado.
  DateTime en(DateTime dia) =>
      DateTime(dia.year, dia.month, dia.day, hora, minuto);

  /// Toma programada más próxima a [ahora], usando la hora elegida como inicio.
  DateTime proximaDesde(DateTime ahora) { /* … */ }
}
```

**2. Lector de recetas** (`medihora/lib/domain/services/lector_receta.dart`)

```dart
/// Convierte el texto que se lee de la foto de una receta (OCR) en medicamentos.
///
/// No necesita internet: todo se hace con el texto, en el teléfono.
///
/// Ejemplo:
/// ```dart
/// final meds = LectorReceta.leer(
///   'Paracetamol 500 mg tabletas\nTomar 1 tableta cada 8 horas por 5 días',
/// );
/// final m = meds.first;
/// print(m.nombre);    // Paracetamol 500 mg
/// print(m.cadaHoras); // 8
/// print(m.dias);      // 5
/// ```
/// La persona siempre revisa los datos detectados antes de guardarlos.
class LectorReceta {
  /// Lee el [texto] completo de la receta y devuelve hasta 12 medicamentos.
  static List<MedicamentoDetectado> leer(String texto, {List<MedicamentoCatalogo> catalogo = const []}) { /* … */ }
}
```

**3. Correo validado** (`medihora/lib/domain/value_objects/correo.dart`)

```dart
/// Correo electrónico validado y normalizado (sin espacios y en minúsculas).
///
/// ```dart
/// final correo = Correo.tryParse('  Ana@Correo.MX ');
/// print(correo);                  // ana@correo.mx
/// print(Correo.tryParse('ana@')); // null
/// ```
class Correo { /* … */ }
```

## Seguridad y privacidad

- El repositorio no contiene claves, contraseñas, keystore ni archivos de configuración del servidor; el `.gitignore` excluye `env.json`, `key.properties`, `*.jks`, `*.keystore` y los archivos de Firebase.
- El acceso a los datos lo controla el servidor con reglas por usuario: cada quien solo ve lo que le corresponde o lo que el paciente autorizó.
- Qué datos se recopilan, para qué y cómo borrarlos: [PRIVACIDAD.md](medihora/PRIVACIDAD.md).

## Limitaciones conocidas

- Solo se distribuye para Android; la versión para iPhone no está publicada.
- Escanear receta funciona mejor con recetas impresas; la letra a mano puede no leerse bien.
- Al instalar desde un APK, Android muestra un aviso porque la app no viene de una tienda.

## Autor

**Daniel Hugo Godoy Solano** · Matrícula 1225100315 · GTID243 · Universidad Tecnológica del Norte de Guanajuato ·
Desarrollo de Aplicaciones Móviles, Unidad IV.

Reporta errores o sugerencias en la pestaña
[Issues](https://github.com/1225100315hdgs-dev/App-completada/issues).
