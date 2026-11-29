import 'package:flutter/foundation.dart';

import '../models/feriado.dart';
import '../services/feriado_service.dart';

class FeriadosController extends ChangeNotifier {
  FeriadosController({FeriadoService? service})
    : _service = service ?? FeriadoService();

  final FeriadoService _service;

  List<Feriado> _feriados = [];
  bool _carregando = false;
  bool _erro = false;
  bool _carregado = false;

  bool get carregando => _carregando;
  bool get erro => _erro;

  /// Busca o ano atual e o próximo, já que provas podem ser marcadas
  /// até um ano à frente. Só vai à API uma vez por sessão.
  Future<void> carregar({bool forcar = false}) async {
    if (_carregando || (_carregado && !forcar)) return;

    _carregando = true;
    _erro = false;
    notifyListeners();

    try {
      final ano = DateTime.now().year;
      final resultados = await Future.wait([
        _service.buscarFeriados(ano),
        _service.buscarFeriados(ano + 1),
      ]);
      _feriados = [...resultados[0], ...resultados[1]]
        ..sort((a, b) => a.data.compareTo(b.data));
      _carregado = true;
    } catch (e) {
      _erro = true;
      debugPrint('Erro ao buscar feriados na BrasilAPI: $e');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  Feriado? feriadoEm(DateTime dia) {
    for (final feriado in _feriados) {
      if (feriado.caiEm(dia)) return feriado;
    }
    return null;
  }

  Feriado? get proximo {
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    for (final feriado in _feriados) {
      if (!feriado.data.isBefore(hoje)) return feriado;
    }
    return null;
  }
}
