/// Fuente de la hora actual. Se inyecta para poder probar con horas fijas.
typedef Reloj = DateTime Function();

/// Hora actual del dispositivo; en las pruebas se reemplaza por un reloj fijo.
DateTime relojSistema() => DateTime.now();
