import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/pomodoro_mode.dart';
import '../services/notificacao_service.dart';

class PomodoroCompletion {
  const PomodoroCompletion(this.modoCompletado);

  final PomodoroMode modoCompletado;
}

class PomodoroController extends ChangeNotifier {
  PomodoroController({NotificacaoService? notificacoes})
    : _notificacoes = notificacoes;

  static const int ciclosPorSessao = 4;

  // Opcional: sem o serviço o timer funciona igual, só não notifica.
  final NotificacaoService? _notificacoes;

  PomodoroMode _modoAtual = PomodoroMode.foco;
  late int _segundosRestantes = _modoAtual.duracaoSegundos;
  Timer? _timer;
  bool _estaExecutando = false;
  int _ciclosCompletos = 0;
  PomodoroCompletion? _completion;

  PomodoroMode get modoAtual => _modoAtual;
  int get segundosRestantes => _segundosRestantes;
  bool get estaExecutando => _estaExecutando;
  int get ciclosCompletos => _ciclosCompletos;

  PomodoroCompletion? get completion => _completion;

  void alternarExecucao() {
    _estaExecutando ? pausar() : iniciar();
  }

  void iniciar() {
    _timer?.cancel();
    _estaExecutando = true;
    notifyListeners();

    // Agendada no sistema para tocar mesmo com o app em segundo plano.
    _notificacoes?.agendarFimPomodoro(
      _modoAtual,
      Duration(seconds: _segundosRestantes),
    );

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_segundosRestantes > 0) {
        _segundosRestantes--;
        notifyListeners();
      } else {
        _timer?.cancel();
        _estaExecutando = false;

        if (_modoAtual == PomodoroMode.foco) {
          _ciclosCompletos++;
        }

        _completion = PomodoroCompletion(_modoAtual);
        notifyListeners();
      }
    });
  }

  void pausar() {
    _timer?.cancel();
    _notificacoes?.cancelarFimPomodoro();
    _estaExecutando = false;
    notifyListeners();
  }

  void reiniciar() {
    pausar();
    _segundosRestantes = _modoAtual.duracaoSegundos;
    notifyListeners();
  }

  void resetarSessao() {
    _timer?.cancel();
    _notificacoes?.cancelarFimPomodoro();
    _estaExecutando = false;
    _modoAtual = PomodoroMode.foco;
    _segundosRestantes = _modoAtual.duracaoSegundos;
    _ciclosCompletos = 0;
    _completion = null;
    notifyListeners();
  }

  void selecionarModo(PomodoroMode novoModo) {
    if (novoModo == _modoAtual) return;
    pausar();
    _modoAtual = novoModo;
    _segundosRestantes = novoModo.duracaoSegundos;
    notifyListeners();
  }

  void confirmarConclusao() {
    _completion = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _notificacoes?.cancelarFimPomodoro();
    super.dispose();
  }
}
