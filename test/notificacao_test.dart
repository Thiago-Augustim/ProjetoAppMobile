import 'package:appestudos/controllers/pomodoro_controller.dart';
import 'package:appestudos/models/pomodoro_mode.dart';
import 'package:appestudos/models/prova.dart';
import 'package:appestudos/services/notificacao_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotificacaoService extends NotificacaoService {
  final agendados = <(PomodoroMode, Duration)>[];
  int cancelamentos = 0;

  @override
  Future<void> agendarFimPomodoro(PomodoroMode modo, Duration restante) async {
    agendados.add((modo, restante));
  }

  @override
  Future<void> cancelarFimPomodoro() async {
    cancelamentos++;
  }
}

void main() {
  test('Iniciar o Pomodoro agenda a notificação para o fim do ciclo', () {
    final fake = _FakeNotificacaoService();
    final controller = PomodoroController(notificacoes: fake);

    controller.iniciar();

    expect(fake.agendados, hasLength(1));
    expect(fake.agendados.single.$1, PomodoroMode.foco);
    expect(
      fake.agendados.single.$2,
      Duration(seconds: PomodoroMode.foco.duracaoSegundos),
    );
    controller.dispose();
  });

  test('Pausar, reiniciar ou trocar de modo cancela a notificação', () {
    final fake = _FakeNotificacaoService();
    final controller = PomodoroController(notificacoes: fake);

    controller.iniciar();
    controller.pausar();
    expect(fake.cancelamentos, 1);

    controller.iniciar();
    controller.reiniciar();
    expect(fake.cancelamentos, 2);

    controller.iniciar();
    controller.selecionarModo(PomodoroMode.pausaCurta);
    expect(fake.cancelamentos, 3);
    controller.dispose();
  });

  test('Lembrete da prova é às 19h do dia anterior', () {
    final prova = Prova(
      titulo: 'P1',
      materia: 'Cálculo',
      data: DateTime(2026, 12, 1),
    );

    expect(
      NotificacaoService.horarioLembrete(prova),
      DateTime(2026, 11, 30, NotificacaoService.horaLembreteProva),
    );
  });
}
