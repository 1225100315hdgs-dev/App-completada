import '../../core/fechas.dart';
import '../../core/ids.dart';
import '../entities/alerta_cuidador.dart';
import '../entities/medicamento.dart';
import '../entities/recordatorio.dart';
import '../entities/toma.dart';
import '../entities/toma_detalle.dart';
import '../entities/usuario.dart';
import '../repositories/medihora_repository.dart';
import '../value_objects/ajustes_avisos.dart';
import '../value_objects/estados.dart';
import '../value_objects/racha.dart';
import '../value_objects/resumen_diario.dart';
import 'alerta_service.dart';

/// Resultado omisión.
class ResultadoOmision {
  /// Crea [ResultadoOmision] con los datos indicados.
  const ResultadoOmision({required this.tomasOmitidas, required this.alertas});

  /// Número de tomas omitidas.
  final int tomasOmitidas;
  /// Alertas de [ResultadoOmision].
  final List<AlertaCuidador> alertas;
}

/// Lógica de negocio del contexto "Seguimiento de adherencia":
/// programar tomas, confirmar, posponer, omitir, avisar a cuidadores y calcular la racha.
class SeguimientoService {
  /// Crea [SeguimientoService] con los datos indicados.
  SeguimientoService({
    required this.repo,
    required this.alertas,
    this.tiempoLimite = const Duration(minutes: 30),
    this.duracionPosponer = const Duration(minutes: 10),
  });

  /// Repositorio de datos que se usa.
  final MediHoraRepository repo;
  /// Alertas de [SeguimientoService].
  final AlertaService alertas;

  /// RN-13 / RN-14: tiempo máximo (desde la hora programada) para confirmar.
  /// Pasado ese tiempo la toma se omite, aunque se haya pospuesto.
  final Duration tiempoLimite;

  /// RN-12: "Posponer 10 minutos".
  final Duration duracionPosponer;

  /// Crea las tomas del día respetando el intervalo y fin de tratamiento.
  /// Es idempotente.
  Future<int> generarTomas(String usuarioId, DateTime ahora) async {
    var creadas = 0;
    final existentes = repo.tomasDe(usuarioId);
    for (final med in repo.medicamentosDe(usuarioId)) {
      if (!med.activo) continue; // un medicamento desactivado ya no genera tomas
      for (final hora in med.tomasDelDia(ahora)) {
        final yaExiste = existentes.any(
          (t) =>
              t.medicamentoId == med.id &&
              t.fechaHoraProgramada.isAtSameMomentAs(hora),
        );
        if (yaExiste) continue;

        final toma = Toma(
          id: generarId(),
          medicamentoId: med.id,
          fechaHoraProgramada: hora,
          estado: EstadoToma.pendiente,
        );
        await repo.guardarToma(toma);
        await repo.guardarRecordatorio(
          Recordatorio(
            id: generarId(),
            tomaId: toma.id,
            fechaHoraProgramada: hora,
            tipo: TipoRecordatorio.inicial,
            estado: EstadoRecordatorio.programado,
          ),
        );
        creadas++;
      }
    }
    return creadas;
  }

  /// Cuándo será la próxima toma de este medicamento.
  DateTime proximaToma(Medicamento med, DateTime ahora) {
    var dia = soloFecha(ahora);
    final fin = med.fechaFin;
    while (fin == null || dia.isBefore(fin)) {
      final tomas = med.tomasDelDia(dia, desde: ahora);
      if (tomas.isNotEmpty) return tomas.first;
      dia = sumarDias(dia, 1);
    }
    return fin;
  }

  /// RN-11 / RN-21: confirma la toma (desde la notificación o desde la lista).
  /// Cancela los recordatorios que faltaban y evita la alerta.
  Future<bool> confirmarToma(
    String tomaId,
    OrigenConfirmacion origen,
    DateTime ahora,
  ) async {
    final toma = repo.toma(tomaId);
    if (toma == null || toma.estado != EstadoToma.pendiente) return false;

    await repo.guardarToma(
      toma.copyWith(
        estado: EstadoToma.tomada,
        fechaHoraConfirmacion: ahora,
        origenConfirmacion: origen,
      ),
    );

    await _descontarExistencias(toma.medicamentoId);

    for (final r in repo.recordatoriosDeToma(tomaId)) {
      if (r.estado == EstadoRecordatorio.programado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.cancelado));
      } else if (r.estado == EstadoRecordatorio.enviado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.atendido));
      }
    }
    return true;
  }

  /// RN-12: la toma sigue pendiente y se crea un recordatorio pospuesto.
  Future<bool> posponerToma(String tomaId, DateTime ahora) async {
    final toma = repo.toma(tomaId);
    if (toma == null || toma.estado != EstadoToma.pendiente) return false;

    for (final r in repo.recordatoriosDeToma(tomaId)) {
      if (r.estado == EstadoRecordatorio.enviado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.atendido));
      }
    }
    await repo.guardarRecordatorio(
      Recordatorio(
        id: generarId(),
        tomaId: tomaId,
        fechaHoraProgramada: ahora.add(duracionPosponer),
        tipo: TipoRecordatorio.pospuesto,
        estado: EstadoRecordatorio.programado,
      ),
    );
    return true;
  }

  /// Busca el recordatorio vencido más antiguo de una toma pendiente,
  /// lo marca como enviado y devuelve la toma para mostrar el aviso.
  Future<TomaDetalle?> prepararSiguienteAviso(
      String usuarioId, DateTime ahora) async {
    Recordatorio? elegido;
    for (final r in repo.recordatoriosDeUsuario(usuarioId)) {
      if (r.estado != EstadoRecordatorio.programado) continue;
      if (r.fechaHoraProgramada.isAfter(ahora)) continue;
      final toma = repo.toma(r.tomaId);
      if (toma == null || toma.estado != EstadoToma.pendiente) continue;
      if (elegido == null ||
          r.fechaHoraProgramada.isBefore(elegido.fechaHoraProgramada)) {
        elegido = r;
      }
    }
    if (elegido == null) return null;

    final toma = repo.toma(elegido.tomaId);
    final med = toma == null ? null : repo.medicamento(toma.medicamentoId);
    if (toma == null || med == null) return null;

    await repo.guardarRecordatorio(
        elegido.copyWith(estado: EstadoRecordatorio.enviado));
    return TomaDetalle(toma, med);
  }

  /// RN-13 / RN-17: omite las tomas vencidas y avisa a cada cuidador (una sola vez).
  /// Si la persona lo configuró, también avisa cuando una toma lleva un rato sin confirmar.
  Future<ResultadoOmision> omitirVencidas(
      String usuarioId, DateTime ahora) async {
    final nuevas = <AlertaCuidador>[];
    var omitidas = 0;
    final ajustes = repo.ajustesAvisosDe(usuarioId);

    for (final toma in repo.tomasDe(usuarioId)) {
      if (toma.estado != EstadoToma.pendiente) continue;

      if (toma.fechaHoraProgramada.add(tiempoLimite).isAfter(ahora)) {
        // Todavía está dentro de la ventana para confirmar.
        final sinConfirmar = toma.fechaHoraProgramada
            .add(const Duration(minutes: AjustesAvisos.minutosSinConfirmar));
        if (ajustes.avisarSiSinConfirmar && !sinConfirmar.isAfter(ahora)) {
          nuevas.addAll(
              await _avisarCuidadores(toma, ahora, TipoAlerta.sinConfirmar));
        }
        continue;
      }

      await _marcarOmitida(toma, ahora, manual: false);
      omitidas++;
      if (ajustes.avisarSiOmitida) {
        nuevas.addAll(await _avisarCuidadores(toma, ahora, TipoAlerta.omitida));
      }
    }
    return ResultadoOmision(tomasOmitidas: omitidas, alertas: nuevas);
  }

  /// La persona marca a mano una toma como omitida. Registra fecha, hora y origen.
  Future<bool> omitirToma(String tomaId, DateTime ahora) async {
    final toma = repo.toma(tomaId);
    if (toma == null || toma.estado != EstadoToma.pendiente) return false;
    final med = repo.medicamento(toma.medicamentoId);
    await _marcarOmitida(toma, ahora, manual: true);
    if (med != null && repo.ajustesAvisosDe(med.usuarioId).avisarSiOmitida) {
      await _avisarCuidadores(toma, ahora, TipoAlerta.omitida);
    }
    return true;
  }

  /// Cuánto tiempo después de la hora programada se puede corregir una toma omitida.
  static const Duration ventanaCorreccion = Duration(hours: 24);

  /// Corrección controlada: una toma omitida pasa a tomada (por ejemplo, se tomó
  /// fuera de la ventana). Conserva el estado anterior y la fecha de la corrección.
  /// Devuelve el mensaje de error, o null si se corrigió.
  Future<String?> corregirToma(String tomaId, DateTime ahora) async {
    final toma = repo.toma(tomaId);
    if (toma == null) return 'No encontramos esa toma.';
    if (toma.estado != EstadoToma.omitida) {
      return 'Solo se puede corregir una toma omitida.';
    }
    if (toma.corregida) return 'Esta toma ya se corrigió una vez.';
    if (ahora.difference(toma.fechaHoraProgramada) > ventanaCorreccion) {
      return 'Ya pasaron más de 24 horas; esta toma ya no se puede corregir.';
    }
    await repo.guardarToma(
      toma.copyWith(
        estado: EstadoToma.tomada,
        fechaHoraConfirmacion: ahora,
        origenConfirmacion: OrigenConfirmacion.lista,
        estadoAnterior: toma.estado,
        fechaHoraCorreccion: ahora,
      ),
    );
    await _descontarExistencias(toma.medicamentoId);
    return null;
  }

  /// Si se lleva control de existencias, cada toma confirmada gasta una dosis.
  Future<void> _descontarExistencias(String medicamentoId) async {
    final med = repo.medicamento(medicamentoId);
    final e = med?.existencias;
    if (med == null || e == null) return;
    final quedan = e - med.dosis.cantidad;
    await repo.guardarMedicamento(
        med.copiarCon(existencias: quedan < 0 ? 0 : quedan));
  }

  Future<void> _marcarOmitida(Toma toma, DateTime ahora,
      {required bool manual}) async {
    await repo.guardarToma(
      manual
          ? toma.copyWith(
              estado: EstadoToma.omitida,
              fechaHoraConfirmacion: ahora,
              origenConfirmacion: OrigenConfirmacion.lista,
            )
          : toma.copyWith(estado: EstadoToma.omitida),
    );
    for (final r in repo.recordatoriosDeToma(toma.id)) {
      if (r.estado == EstadoRecordatorio.programado) {
        await repo.guardarRecordatorio(
            r.copyWith(estado: EstadoRecordatorio.cancelado));
      }
    }
  }

  /// Avisa a los cuidadores con consentimiento y contacto verificado.
  /// Una alerta de cada tipo por cuidador y por toma.
  Future<List<AlertaCuidador>> _avisarCuidadores(
      Toma toma, DateTime ahora, TipoAlerta tipo) async {
    final nuevas = <AlertaCuidador>[];
    final med = repo.medicamento(toma.medicamentoId);
    final usuario = med == null ? null : repo.usuarioPorId(med.usuarioId);
    if (usuario == null || med == null) return nuevas;

    for (final cuidador in repo.cuidadoresDe(usuario.id)) {
      if (!cuidador.puedeRecibirAvisos) continue;
      final yaAvisado = repo
          .alertasDeToma(toma.id)
          .any((a) => a.cuidadorId == cuidador.id && a.tipo == tipo);
      if (yaAvisado) continue;

      // La alerta nace "pendiente" y pasa a "enviada" o "fallida" según el resultado.
      final pendiente = AlertaCuidador(
        id: generarId(),
        tomaId: toma.id,
        cuidadorId: cuidador.id,
        fechaHoraEnvio: ahora,
        estado: EstadoAlerta.pendiente,
        tipo: tipo,
      );
      await repo.guardarAlerta(pendiente);

      var enviada = false;
      try {
        enviada = await alertas.enviar(
          cuidador: cuidador,
          mensaje: mensajeAlerta(usuario, med, toma, tipo: tipo),
        );
      } catch (_) {
        enviada = false;
      }

      final alerta = pendiente.copyWith(
        estado: enviada ? EstadoAlerta.enviada : EstadoAlerta.fallida,
      );
      await repo.guardarAlerta(alerta);
      nuevas.add(alerta);
    }
    return nuevas;
  }

  /// Devuelve mensaje alerta.
  static String mensajeAlerta(Usuario usuario, Medicamento med, Toma toma,
      {TipoAlerta tipo = TipoAlerta.omitida}) {
    final hora = formatoHora12(
        toma.fechaHoraProgramada.hour, toma.fechaHoraProgramada.minute);
    final accion = tipo == TipoAlerta.sinConfirmar
        ? 'todavía no confirma'
        : 'no confirmó';
    return 'MediHora: ${usuario.nombre} $accion su toma de ${med.nombre} '
        '(${med.dosis.texto}) de las $hora.';
  }

  /// Al editar o desactivar un medicamento: quita sus tomas futuras sin confirmar.
  /// Las tomas con historial (tomadas, omitidas o ya vencidas) se conservan.
  Future<void> quitarTomasFuturas(String medicamentoId, DateTime ahora) async {
    for (final t in repo.todasLasTomas()) {
      if (t.medicamentoId != medicamentoId) continue;
      if (t.estado != EstadoToma.pendiente) continue;
      if (!t.fechaHoraProgramada.isAfter(ahora)) continue;
      await repo.eliminarToma(t.id);
    }
  }

  /// Las próximas [cantidad] tomas programadas de un medicamento activo.
  List<DateTime> proximasTomas(Medicamento med, DateTime ahora,
      {int cantidad = 3}) {
    if (!med.activo) return const <DateTime>[];
    final fin = med.fechaFin;
    final lista = <DateTime>[];
    var dia = soloFecha(ahora);
    for (var i = 0; i < 400 && lista.length < cantidad; i++) {
      if (fin != null && !dia.isBefore(fin)) break;
      for (final t in med.tomasDelDia(dia, desde: ahora)) {
        lista.add(t);
        if (lista.length >= cantidad) break;
      }
      dia = sumarDias(dia, 1);
    }
    return lista;
  }

  // ---------------- Vistas calculadas: resumen diario y racha ----------------

  /// Devuelve resumen diario.
  ResumenDiario resumenDiario(String usuarioId, DateTime dia) {
    final tomas = repo
        .tomasDe(usuarioId)
        .where((t) => mismoDia(t.fechaHoraProgramada, dia))
        .toList();
    return ResumenDiario(
      usuarioId: usuarioId,
      fecha: soloFecha(dia),
      programadas: tomas.length,
      tomadas: tomas.where((t) => t.estado == EstadoToma.tomada).length,
      omitidas: tomas.where((t) => t.estado == EstadoToma.omitida).length,
    );
  }

  /// Los últimos [cantidad] días terminando en [hasta], del más antiguo al más reciente.
  List<ResumenDiario> ultimosDias(
      String usuarioId, DateTime hasta, int cantidad) {
    final fin = soloFecha(hasta);
    return List<ResumenDiario>.generate(
      cantidad,
      (i) => resumenDiario(usuarioId, sumarDias(fin, -(cantidad - 1 - i))),
    );
  }

  /// RN-20: días seguidos cumplidos. Hoy cuenta si ya está completo; si aún hay
  /// pendientes no suma ni rompe la racha; una toma omitida hoy la reinicia a 0.
  Racha calcularRacha(String usuarioId, DateTime ahora) {
    final hoy = soloFecha(ahora);
    final resumenHoy = resumenDiario(usuarioId, hoy);
    if (resumenHoy.tieneOmitidas) return Racha(dias: 0, usuarioId: usuarioId);

    var dias = 0;
    DateTime? ultimo;
    if (resumenHoy.cumplido) {
      dias = 1;
      ultimo = hoy;
    }

    var cursor = sumarDias(hoy, -1);
    while (true) {
      final r = resumenDiario(usuarioId, cursor);
      if (!r.cumplido) break;
      dias++;
      ultimo ??= cursor;
      cursor = sumarDias(cursor, -1);
    }
    return Racha(
        dias: dias, fechaUltimoDiaCumplido: ultimo, usuarioId: usuarioId);
  }
}
