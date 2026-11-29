import 'dart:convert';

import 'package:appestudos/controllers/feriados_controller.dart';
import 'package:appestudos/models/prova.dart';
import 'package:appestudos/services/feriado_service.dart';
import 'package:appestudos/widgets/nova_prova_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Responde como a BrasilAPI, sem acessar a internet.
MockClient _fakeBrasilApi({int status = 200}) {
  return MockClient((request) async {
    final ano = int.parse(request.url.pathSegments.last);
    final corpo = jsonEncode([
      {'date': '$ano-01-01', 'name': 'Confraternização mundial'},
      {'date': '$ano-11-20', 'name': 'Dia Nacional de Zumbi e da Consciência Negra'},
    ]);
    return http.Response.bytes(utf8.encode(corpo), status);
  });
}

void main() {
  test('FeriadoService converte o JSON da BrasilAPI em Feriados', () async {
    final service = FeriadoService(client: _fakeBrasilApi());

    final feriados = await service.buscarFeriados(2026);

    expect(feriados, hasLength(2));
    expect(feriados.first.nome, 'Confraternização mundial');
    expect(feriados.first.data, DateTime(2026, 1, 1));
  });

  test('FeriadosController encontra o feriado de uma data', () async {
    final controller = FeriadosController(
      service: FeriadoService(client: _fakeBrasilApi()),
    );

    await controller.carregar();
    final ano = DateTime.now().year;

    expect(
      controller.feriadoEm(DateTime(ano, 11, 20))?.nome,
      contains('Consciência Negra'),
    );
    expect(controller.feriadoEm(DateTime(ano, 11, 21)), isNull);
    expect(controller.proximo, isNotNull);
  });

  test('Erro na API não quebra o app, só marca erro', () async {
    final controller = FeriadosController(
      service: FeriadoService(client: _fakeBrasilApi(status: 500)),
    );

    await controller.carregar();

    expect(controller.erro, isTrue);
    expect(controller.proximo, isNull);
  });

  testWidgets('Diálogo de prova avisa quando a data é feriado', (
    tester,
  ) async {
    final controller = FeriadosController(
      service: FeriadoService(client: _fakeBrasilApi()),
    );
    await tester.runAsync(controller.carregar);
    final ano = DateTime.now().year;

    Future<void> abrirDialogoCom(DateTime data) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NovaProvaDialog(
              key: ValueKey(data),
              feriadosController: controller,
              provaParaEditar: Prova(
                titulo: 'P1',
                materia: 'Cálculo',
                data: data,
              ),
            ),
          ),
        ),
      );
    }

    await abrirDialogoCom(DateTime(ano, 11, 21));
    expect(find.byKey(const Key('aviso_feriado_prova')), findsNothing);

    await abrirDialogoCom(DateTime(ano, 11, 20));
    expect(find.byKey(const Key('aviso_feriado_prova')), findsOneWidget);
    expect(find.textContaining('Consciência Negra'), findsOneWidget);
  });
}
