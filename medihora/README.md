# MediHora

**Recordatorio y seguimiento de medicamentos** para pacientes, familiares o cuidadores y
profesionales de salud. Hecha en Flutter.

> MediHora ayuda a seguir el horario que indicó el profesional de salud. **No da consejos médicos**
> ni recomienda dosis.

**Versión distribuida:** 2.4.0 (compilación 7) · **Plataforma:** Android 7.0 o superior ·
**Categoría:** Medicina

## Descargar e instalar (Android)

La app se distribuye como APK en **GitHub Releases**. No está en Google Play.

1. En el teléfono, abre la página de la versión más reciente:
   **https://github.com/1225100315hdgs-dev/App-completada/releases/latest**
2. En «Assets», toca **MediHora-2.4.0.apk** para descargarlo.
3. Abre el archivo descargado. Si Android lo pide, permite que tu navegador o el administrador de
   archivos instale aplicaciones (*Ajustes → Instalar apps desconocidas*). Hazlo solo para este
   archivo y desactívalo al terminar.
4. Toca **Instalar** y luego **Abrir**.
5. Crea una cuenta o entra con la tuya. Acepta el permiso de notificaciones para recibir los
   recordatorios.

Si ya tenías una versión de prueba anterior con otro identificador, desinstálala primero.

## Qué puedes hacer

| Tipo de usuario | Funciones principales |
|---|---|
| **Paciente** | Registrar medicinas y horarios, recordatorios aunque la app esté cerrada, agenda e historial, escanear la receta con la cámara, citas médicas, diario de salud, lista de farmacia, modo fácil con letra grande, exportar sus datos en PDF |
| **Familiar o cuidador** | Ver a los pacientes que lo autorizaron, alertas de dosis pendientes, llamar o escribir por WhatsApp, notas de cuidado |
| **Profesional de salud** | Ver a los pacientes que lo autorizaron, cumplimiento y diario de salud, proponer cambios que el paciente acepta o rechaza |
| **Administrador** | Usuarios y roles, catálogo de medicamentos, estadísticas, anuncios y verificación de profesionales |

## Privacidad

MediHora guarda datos personales y de salud. Qué se recopila, para qué y cómo borrarlos está en
[PRIVACIDAD.md](PRIVACIDAD.md).

## Limitaciones conocidas

- Solo se distribuye para Android; la versión para iPhone no está publicada.
- Escanear receta funciona mejor con recetas impresas; la letra a mano puede no leerse bien.
- Al instalar desde un APK, Android muestra un aviso porque la app no viene de una tienda.

## Para desarrolladores

Requisitos: Flutter 3.44 o superior.

```bash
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

## Contacto

Reporta errores o sugerencias en la pestaña
[Issues](https://github.com/1225100315hdgs-dev/App-completada/issues) del repositorio.
