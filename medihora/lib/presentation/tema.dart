import 'package:flutter/material.dart';

/// Identidad visual de MediHora 2.0.
///
/// El color comunica estado sin tener que leer (y siempre va con icono y texto):
///  - TURQUESA  = marca, navegación y acciones principales.
///  - VERDE     = dosis completada / todo bien.
///  - ÁMBAR     = dosis pendiente / atención.
///  - ROJO      = dosis omitida / error / eliminar.
///  - AZUL      = próxima dosis / información.
///  - VIOLETA y ORO = progreso, logros y recompensas.
///
/// Se leen con `context.c`, así cambian solos con el modo claro u oscuro.
@immutable
class TemaColores extends ThemeExtension<TemaColores> {
  /// Crea [TemaColores] con los datos indicados.
  const TemaColores({
    required this.primario,
    required this.primarioOscuro,
    required this.primarioSuave,
    required this.sobrePrimario,
    required this.fondo,
    required this.tarjeta,
    required this.campo,
    required this.texto,
    required this.textoSuave,
    required this.borde,
    required this.verde,
    required this.verdeSuave,
    required this.sobreVerde,
    required this.ambar,
    required this.ambarSuave,
    required this.rojo,
    required this.rojoSuave,
    required this.azul,
    required this.azulSuave,
    required this.violeta,
    required this.violetaSuave,
    required this.oro,
    required this.oroSuave,
    required this.sombra,
  });

  /// Color de primario.
  final Color primario;

  /// Para texto e iconos sobre [primarioSuave].
  final Color primarioOscuro;
  /// Color de primario suave.
  final Color primarioSuave;
  /// Color de sobre primario.
  final Color sobrePrimario;
  /// Color de fondo.
  final Color fondo;
  /// Color de tarjeta.
  final Color tarjeta;
  /// Color de campo.
  final Color campo;
  /// Texto que se muestra.
  final Color texto;
  /// Color de texto suave.
  final Color textoSuave;
  /// Color de borde.
  final Color borde;
  /// Color de verde.
  final Color verde;
  /// Color de verde suave.
  final Color verdeSuave;
  /// Color de sobre verde.
  final Color sobreVerde;
  /// Color de ambar.
  final Color ambar;
  /// Color de ambar suave.
  final Color ambarSuave;
  /// Color de rojo.
  final Color rojo;
  /// Color de rojo suave.
  final Color rojoSuave;
  /// Color de azul.
  final Color azul;
  /// Color de azul suave.
  final Color azulSuave;
  /// Color de violeta.
  final Color violeta;
  /// Color de violeta suave.
  final Color violetaSuave;
  /// Color de oro.
  final Color oro;
  /// Color de oro suave.
  final Color oroSuave;
  /// Color de sombra.
  final Color sombra;

  /// Degradado de la marca (encabezados y tarjeta principal).
  LinearGradient get degradado => LinearGradient(
        colors: [primario, azul],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Degradado de "Mi progreso y recompensas".
  LinearGradient get degradadoJuego => LinearGradient(
        colors: [violeta, const Color(0xFFDB2777)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  /// Color claro de la paleta de la app.
  static const TemaColores claro = TemaColores(
    primario: Color(0xFF0E8A8F),
    primarioOscuro: Color(0xFF075E62),
    primarioSuave: Color(0xFFDDF3F3),
    sobrePrimario: Color(0xFFFFFFFF),
    fondo: Color(0xFFF4F7FA),
    tarjeta: Color(0xFFFFFFFF),
    campo: Color(0xFFF6F9FB),
    texto: Color(0xFF14202B),
    textoSuave: Color(0xFF5B6B79),
    borde: Color(0xFFE1E8EE),
    verde: Color(0xFF15803D),
    verdeSuave: Color(0xFFE3F5E9),
    sobreVerde: Color(0xFFFFFFFF),
    ambar: Color(0xFFB45309),
    ambarSuave: Color(0xFFFEF1DC),
    rojo: Color(0xFFDC2626),
    rojoSuave: Color(0xFFFDE8E8),
    azul: Color(0xFF2563EB),
    azulSuave: Color(0xFFE3ECFD),
    violeta: Color(0xFF7C3AED),
    violetaSuave: Color(0xFFEFE7FD),
    oro: Color(0xFFD97706),
    oroSuave: Color(0xFFFFF3D6),
    sombra: Color(0x140F2A3A),
  );

  /// Color oscuro de la paleta de la app.
  static const TemaColores oscuro = TemaColores(
    primario: Color(0xFF3CC6C9),
    primarioOscuro: Color(0xFFA7ECEC),
    primarioSuave: Color(0xFF123A3D),
    sobrePrimario: Color(0xFF032A2C),
    fondo: Color(0xFF0B121B),
    tarjeta: Color(0xFF131D29),
    campo: Color(0xFF182433),
    texto: Color(0xFFE8EEF4),
    textoSuave: Color(0xFF9AAAB9),
    borde: Color(0xFF243243),
    verde: Color(0xFF4ADE80),
    verdeSuave: Color(0xFF12301E),
    sobreVerde: Color(0xFF052E14),
    ambar: Color(0xFFFBBF24),
    ambarSuave: Color(0xFF392A0E),
    rojo: Color(0xFFF87171),
    rojoSuave: Color(0xFF3B1A1C),
    azul: Color(0xFF60A5FA),
    azulSuave: Color(0xFF14284A),
    violeta: Color(0xFFA78BFA),
    violetaSuave: Color(0xFF261C45),
    oro: Color(0xFFFBBF24),
    oroSuave: Color(0xFF3A2C0B),
    sombra: Color(0x00000000),
  );

  @override
  TemaColores copyWith() => this;

  @override
  TemaColores lerp(ThemeExtension<TemaColores>? other, double t) {
    if (other is! TemaColores) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return TemaColores(
      primario: m(primario, other.primario),
      primarioOscuro: m(primarioOscuro, other.primarioOscuro),
      primarioSuave: m(primarioSuave, other.primarioSuave),
      sobrePrimario: m(sobrePrimario, other.sobrePrimario),
      fondo: m(fondo, other.fondo),
      tarjeta: m(tarjeta, other.tarjeta),
      campo: m(campo, other.campo),
      texto: m(texto, other.texto),
      textoSuave: m(textoSuave, other.textoSuave),
      borde: m(borde, other.borde),
      verde: m(verde, other.verde),
      verdeSuave: m(verdeSuave, other.verdeSuave),
      sobreVerde: m(sobreVerde, other.sobreVerde),
      ambar: m(ambar, other.ambar),
      ambarSuave: m(ambarSuave, other.ambarSuave),
      rojo: m(rojo, other.rojo),
      rojoSuave: m(rojoSuave, other.rojoSuave),
      azul: m(azul, other.azul),
      azulSuave: m(azulSuave, other.azulSuave),
      violeta: m(violeta, other.violeta),
      violetaSuave: m(violetaSuave, other.violetaSuave),
      oro: m(oro, other.oro),
      oroSuave: m(oroSuave, other.oroSuave),
      sombra: m(sombra, other.sombra),
    );
  }
}

/// `context.c.primario`, `context.c.texto`... los colores del modo actual.
extension TemaContexto on BuildContext {
  /// C de [TemaContexto].
  TemaColores get c => Theme.of(this).extension<TemaColores>() ?? TemaColores.claro;

  /// Indica si es oscuro.
  bool get esOscuro => Theme.of(this).brightness == Brightness.dark;

  /// Ancho de [TemaContexto].
  double get ancho => MediaQuery.sizeOf(this).width;

  /// Tablet o computadora (se usa riel lateral y cuadrículas de varias columnas).
  bool get esAncho => ancho >= 900;
}

/// Estilos de texto. Si no se manda color, toman el del modo actual.
class Tema {
  /// Color marca de la paleta de la app.
  static const Color marca = Color(0xFF0E8A8F);
  /// Color marca azul de la paleta de la app.
  static const Color marcaAzul = Color(0xFF2563EB);

  /// Rapida de [Tema].
  static const Duration rapida = Duration(milliseconds: 220);
  /// Media de [Tema].
  static const Duration media = Duration(milliseconds: 420);
  /// Curva de [Tema].
  static const Curve curva = Curves.easeOutCubic;

  /// Devuelve título (operación de [Tema]).
  static TextStyle titulo({Color? color, double tamano = 28}) => TextStyle(
        fontSize: tamano,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.15,
        letterSpacing: -0.4,
      );

  /// Devuelve subtitulo (operación de [Tema]).
  static TextStyle subtitulo({Color? color, double tamano = 19}) => TextStyle(
        fontSize: tamano,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.25,
        letterSpacing: -0.1,
      );

  /// Devuelve cuerpo (operación de [Tema]).
  static TextStyle cuerpo({Color? color, double tamano = 16}) => TextStyle(
        fontSize: tamano,
        color: color,
        height: 1.4,
      );

  /// Devuelve etiqueta (operación de [Tema]).
  static TextStyle etiqueta({Color? color, double tamano = 13}) => TextStyle(
        fontSize: tamano,
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      );
}

/// Arma el tema del modo claro o del oscuro (sigue la configuración del sistema).
ThemeData construirTema(Brightness brillo) {
  final c = brillo == Brightness.dark ? TemaColores.oscuro : TemaColores.claro;
  final esquema = ColorScheme.fromSeed(seedColor: Tema.marca, brightness: brillo).copyWith(
    primary: c.primario,
    onPrimary: c.sobrePrimario,
    secondary: c.azul,
    tertiary: c.violeta,
    error: c.rojo,
    surface: c.tarjeta,
    onSurface: c.texto,
    surfaceContainerHighest: c.campo,
    outline: c.borde,
  );
  final base = brillo == Brightness.dark
      ? Typography.material2021().white
      : Typography.material2021().black;
  const redondeo = BorderRadius.all(Radius.circular(16));

  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    colorScheme: esquema,
    extensions: <ThemeExtension<dynamic>>[c],
    scaffoldBackgroundColor: c.fondo,
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.apply(bodyColor: c.texto, displayColor: c.texto),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: const RoundedRectangleBorder(borderRadius: redondeo),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: const RoundedRectangleBorder(borderRadius: redondeo),
        side: BorderSide(color: c.borde, width: 1.4),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: c.primario,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.primario,
      foregroundColor: c.sobrePrimario,
      elevation: 2,
      highlightElevation: 4,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.tarjeta,
      selectedColor: c.primarioSuave,
      side: BorderSide(color: c.borde),
      labelStyle: TextStyle(color: c.texto, fontWeight: FontWeight.w600),
      secondaryLabelStyle: TextStyle(color: c.primarioOscuro, fontWeight: FontWeight.w700),
      checkmarkColor: c.primarioOscuro,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.campo,
      border: OutlineInputBorder(borderRadius: redondeo, borderSide: BorderSide(color: c.borde)),
      enabledBorder: OutlineInputBorder(borderRadius: redondeo, borderSide: BorderSide(color: c.borde)),
      focusedBorder:
          OutlineInputBorder(borderRadius: redondeo, borderSide: BorderSide(color: c.primario, width: 2)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: c.tarjeta,
      indicatorColor: c.primarioSuave,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (e) => TextStyle(
          fontSize: 12.5,
          fontWeight: e.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: e.contains(WidgetState.selected) ? c.primarioOscuro : c.textoSuave,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (e) => IconThemeData(
          size: 26,
          color: e.contains(WidgetState.selected) ? c.primarioOscuro : c.textoSuave,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.tarjeta,
      indicatorColor: c.primarioSuave,
      selectedIconTheme: IconThemeData(color: c.primarioOscuro, size: 26),
      unselectedIconTheme: IconThemeData(color: c.textoSuave, size: 26),
      selectedLabelTextStyle:
          TextStyle(color: c.primarioOscuro, fontWeight: FontWeight.w800, fontSize: 14),
      unselectedLabelTextStyle:
          TextStyle(color: c.textoSuave, fontWeight: FontWeight.w600, fontSize: 14),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.primarioOscuro,
      unselectedLabelColor: c.textoSuave,
      indicatorColor: c.primario,
      labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      dividerColor: c.borde,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.tarjeta,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.tarjeta,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.sobrePrimario : null),
      trackColor: WidgetStateProperty.resolveWith(
          (e) => e.contains(WidgetState.selected) ? c.primario : null),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primario),
    dividerTheme: DividerThemeData(color: c.borde, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: brillo == Brightness.dark ? c.campo : c.texto,
      contentTextStyle: TextStyle(
        color: brillo == Brightness.dark ? c.texto : Colors.white,
        fontSize: 15.5,
      ),
      actionTextColor: c.primario,
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
    ),
  );
}
