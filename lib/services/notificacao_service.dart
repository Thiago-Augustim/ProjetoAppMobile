import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/pomodoro_mode.dart';
import '../models/prova.dart';

class NotificacaoService {
  NotificacaoService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _idPomodoro = 0;
  static const String _prefixoPayloadProva = 'prova:';

  /// Horário do lembrete no dia anterior à prova.
  static const int horaLembreteProva = 19;

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _inicializacao;

  static const _detalhesPomodoro = NotificationDetails(
    android: AndroidNotificationDetails(
      'pomodoro',
      'Pomodoro',
      channelDescription: 'Aviso de fim do ciclo do Pomodoro',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  static const _detalhesProva = NotificationDetails(
    android: AndroidNotificationDetails(
      'provas',
      'Lembretes de provas',
      channelDescription: 'Lembrete um dia antes de cada prova',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  Future<void> _garantirInicializado() {
    return _inicializacao ??= _inicializar();
  }

  Future<void> _inicializar() async {
    tz_data.initializeTimeZones();

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );

    // Android 13+ exige pedir a permissão de notificação em tempo de execução.
    await _android?.requestNotificationsPermission();
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<AndroidScheduleMode> _modoAgendamento() async {
    final podeExato = await _android?.canScheduleExactNotifications() ?? false;
    return podeExato
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _agendar({
    required int id,
    required DateTime quando,
    required String titulo,
    required String corpo,
    required NotificationDetails detalhes,
    String? payload,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      // O instante absoluto é o que importa, então UTC evita depender do
      // fuso configurado no aparelho.
      scheduledDate: tz.TZDateTime.from(quando, tz.UTC),
      notificationDetails: detalhes,
      androidScheduleMode: await _modoAgendamento(),
      title: titulo,
      body: corpo,
      payload: payload,
    );
  }

  Future<void> agendarFimPomodoro(PomodoroMode modo, Duration restante) async {
    try {
      await _garantirInicializado();
      final terminouFoco = modo == PomodoroMode.foco;
      await _agendar(
        id: _idPomodoro,
        quando: DateTime.now().add(restante),
        titulo: terminouFoco ? 'Foco concluído! 🎯' : 'Pausa encerrada! ☕',
        corpo: terminouFoco
            ? 'Hora de fazer uma pausa.'
            : 'Bora voltar ao foco.',
        detalhes: _detalhesPomodoro,
      );
    } catch (e) {
      debugPrint('Erro ao agendar notificação do Pomodoro: $e');
    }
  }

  Future<void> cancelarFimPomodoro() async {
    try {
      await _garantirInicializado();
      await _plugin.cancel(id: _idPomodoro);
    } catch (e) {
      debugPrint('Erro ao cancelar notificação do Pomodoro: $e');
    }
  }

  static DateTime horarioLembrete(Prova prova) {
    final d = prova.data;
    return DateTime(d.year, d.month, d.day - 1, horaLembreteProva);
  }

  /// Reagenda os lembretes de acordo com a lista atual de provas, cancelando
  /// os de provas que foram removidas ou alteradas.
  Future<void> sincronizarLembretesProvas(List<Prova> provas) async {
    try {
      await _garantirInicializado();

      final pendentes = await _plugin.pendingNotificationRequests();
      for (final pendente in pendentes) {
        if (pendente.payload?.startsWith(_prefixoPayloadProva) ?? false) {
          await _plugin.cancel(id: pendente.id);
        }
      }

      final agora = DateTime.now();
      for (final prova in provas) {
        final id = prova.id;
        final quando = horarioLembrete(prova);
        if (id == null || quando.isBefore(agora)) continue;

        final sala = prova.sala != null ? ' · Sala ${prova.sala}' : '';
        await _agendar(
          id: _idDaProva(id),
          quando: quando,
          titulo: 'Prova amanhã: ${prova.titulo}',
          corpo: '${prova.materia}$sala',
          detalhes: _detalhesProva,
          payload: '$_prefixoPayloadProva$id',
        );
      }
    } catch (e) {
      debugPrint('Erro ao agendar lembretes de provas: $e');
    }
  }

  // Ids de notificação são int; o id do PocketBase é texto, então usamos um
  // hash positivo que nunca colide com o id fixo do Pomodoro.
  int _idDaProva(String id) => (id.hashCode & 0x3fffffff) + 1;
}
