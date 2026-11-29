import 'package:flutter/foundation.dart';
import 'package:pocketbase/pocketbase.dart';

import '../models/prova.dart';
import '../services/notificacao_service.dart';
import '../services/pocketbase_service.dart';

class ProvasController extends ChangeNotifier {
  ProvasController({
    PocketBaseService? service,
    NotificacaoService? notificacoes,
  }) : _service = service ?? PocketBaseService.instance,
       _notificacoes = notificacoes;

  final PocketBaseService _service;
  PocketBase get _pb => _service.pb;

  // Opcional: sem o serviço as provas funcionam igual, só sem lembretes.
  final NotificacaoService? _notificacoes;

  void _sincronizarLembretes() {
    _notificacoes?.sincronizarLembretesProvas(List.of(_provas));
  }

  List<Prova> _provas = [];
  bool _carregando = false;

  bool get carregando => _carregando;

  void descartarDadosDe(String usuario) {
    _provas = [];
    notifyListeners();
  }

  void trocarUsuario(String? usuario) {
    _provas = [];
    notifyListeners();

    if (usuario != null) {
      carregarProvas();
    } else {
      // Logout: não lembrar das provas de quem saiu.
      _sincronizarLembretes();
    }
  }

  Future<void> carregarProvas() async {
    final userId = _service.currentUserId;
    if (userId == null) return;

    _carregando = true;
    notifyListeners();

    try {
      final records = await _pb.collection('provas').getFullList(
        filter: 'user = "$userId"',
        sort: 'data',
      );
      _provas = records.map((r) => Prova.fromRecord(r)).toList();
      _sincronizarLembretes();
    } catch (e) {
      debugPrint('Erro ao carregar provas do PocketBase: $e');
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  bool get estaVazio => _provas.isEmpty;

  List<Prova> get provas {
    final lista = [..._provas]..sort((a, b) => a.data.compareTo(b.data));
    return lista;
  }

  List<Prova> proximas({int limite = 3}) => provas.take(limite).toList();

  Future<void> adicionar(Prova prova) async {
    _provas.add(prova);
    notifyListeners();

    final userId = _service.currentUserId;
    if (userId != null) {
      try {
        final record = await _pb.collection('provas').create(
          body: prova.toJson(userId: userId),
        );
        final index = _provas.indexOf(prova);
        if (index != -1) {
          _provas[index] = Prova.fromRecord(record);
          notifyListeners();
          _sincronizarLembretes();
        }
      } catch (e) {
        debugPrint('Erro ao adicionar prova no PocketBase: $e');
      }
    }
  }

  Future<void> editar(Prova provaAntiga, Prova provaEditada) async {
    final index = _provas.indexOf(provaAntiga);
    if (index == -1) return;
    _provas[index] = provaEditada;
    notifyListeners();

    final id = provaAntiga.id ?? provaEditada.id;
    if (id != null) {
      try {
        final record = await _pb.collection('provas').update(
          id,
          body: provaEditada.toJson(),
        );
        final currentIndex = _provas.indexOf(provaEditada);
        if (currentIndex != -1) {
          _provas[currentIndex] = Prova.fromRecord(record);
          notifyListeners();
          _sincronizarLembretes();
        }
      } catch (e) {
        debugPrint('Erro ao editar prova no PocketBase: $e');
      }
    }
  }

  Future<void> remover(Prova prova) async {
    _provas.remove(prova);
    notifyListeners();
    _sincronizarLembretes();

    if (prova.id != null) {
      try {
        await _pb.collection('provas').delete(prova.id!);
      } catch (e) {
        debugPrint('Erro ao excluir prova no PocketBase: $e');
      }
    }
  }
}

