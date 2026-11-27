# MediHora: reglas para la compilación release (R8).

# Lector de recetas (Google ML Kit). Solo usamos el alfabeto latino; el plugin
# hace referencia a los modelos de chino, japonés, coreano y devanagari, que no
# se incluyen. Se le indica a R8 que no los busque.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
