import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/feriado.dart';

/// Consulta os feriados nacionais na BrasilAPI (Web Service REST público).
class FeriadoService {
  FeriadoService({http.Client? client}) : _client = client ?? http.Client();

  static const String baseUrl = 'https://brasilapi.com.br/api/feriados/v1';

  final http.Client _client;

  Future<List<Feriado>> buscarFeriados(int ano) async {
    final resposta = await _client
        .get(Uri.parse('$baseUrl/$ano'))
        .timeout(const Duration(seconds: 10));

    if (resposta.statusCode != 200) {
      throw http.ClientException(
        'BrasilAPI respondeu ${resposta.statusCode}',
      );
    }

    final lista = jsonDecode(utf8.decode(resposta.bodyBytes)) as List<dynamic>;
    return lista
        .map((item) => Feriado.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
