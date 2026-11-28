import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:trailmate/services/api_client.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Matcher _apiError(ApiErrorType type) =>
    throwsA(isA<ApiException>().having((e) => e.type, 'type', type));

void main() {
  const base = 'http://test/api';

  test('envia o token no cabeçalho Authorization e usa a URL base', () async {
    late http.BaseRequest capturado;
    final client = ApiClient(
      baseUrl: '$base/',
      httpClient: MockClient((req) async {
        capturado = req;
        return _json({'ok': true}, 200);
      }),
    )..setToken('abc');

    final r = await client.get('/routes', query: {'q': 'sintra'});
    expect(r, {'ok': true});
    expect(capturado.url.toString(), 'http://test/api/routes?q=sintra');
    expect(capturado.headers['Authorization'], 'Bearer abc');
  });

  test('POST envia JSON no corpo', () async {
    late http.Request capturado;
    final client = ApiClient(
      baseUrl: base,
      httpClient: MockClient((req) async {
        capturado = req;
        return _json({'id': 1}, 201);
      }),
    );
    await client.post('/routes', body: {'nome': 'Percurso ção'});
    expect(jsonDecode(capturado.body), {'nome': 'Percurso ção'});
    expect(capturado.headers['Content-Type'], contains('application/json'));
  });

  test('204 devolve null', () async {
    final client = ApiClient(baseUrl: base, httpClient: MockClient((_) async => http.Response('', 204)));
    expect(await client.delete('/routes/1'), isNull);
  });

  test('400 devolve ApiException com erros por campo', () async {
    final client = ApiClient(
      baseUrl: base,
      httpClient: MockClient((_) async => _json({
            'erro': 'Dados inválidos.',
            'detalhes': [
              {'campo': 'email', 'mensagem': 'O email não é válido.'},
            ],
          }, 400)),
    );
    try {
      await client.post('/auth/register', body: {});
      fail('devia lançar ApiException');
    } on ApiException catch (e) {
      expect(e.type, ApiErrorType.validation);
      expect(e.statusCode, 400);
      expect(e.messageFor('email'), 'O email não é válido.');
      expect(e.messageFor('nome'), isNull);
    }
  });

  test('401 com token chama onUnauthorized; sem token não chama', () async {
    var chamadas = 0;
    final client = ApiClient(
      baseUrl: base,
      httpClient: MockClient((_) async => _json({'erro': 'Sessão inválida.'}, 401)),
    )..onUnauthorized = () => chamadas++;

    await expectLater(client.get('/users/me'), _apiError(ApiErrorType.unauthorized));
    expect(chamadas, 0); // sem token (ex.: login falhado) não termina sessão

    client.setToken('expirado');
    await expectLater(client.get('/users/me'), _apiError(ApiErrorType.unauthorized));
    expect(chamadas, 1);
  });

  test('mapeia 403, 404, 409 e 500', () async {
    Future<void> caso(int status, ApiErrorType tipo) => expectLater(
          ApiClient(baseUrl: base, httpClient: MockClient((_) async => _json({'erro': 'x'}, status)))
              .get('/x'),
          _apiError(tipo),
        );
    await caso(403, ApiErrorType.forbidden);
    await caso(404, ApiErrorType.notFound);
    await caso(409, ApiErrorType.conflict);
    await caso(500, ApiErrorType.server);
  });

  test('falha de rede -> ApiErrorType.connection', () async {
    final client = ApiClient(baseUrl: base, httpClient: MockClient((_) async => throw Exception('sem rede')));
    await expectLater(client.get('/health'), _apiError(ApiErrorType.connection));
  });

  test('servidor que não responde -> ApiErrorType.timeout', () async {
    final client = ApiClient(
      baseUrl: base,
      timeout: const Duration(milliseconds: 50),
      httpClient: MockClient((_) => Completer<http.Response>().future),
    );
    await expectLater(client.get('/health'), _apiError(ApiErrorType.timeout));
  });

  test('200 com corpo que não é JSON -> invalidResponse', () async {
    final client = ApiClient(baseUrl: base, httpClient: MockClient((_) async => http.Response('<html>', 200)));
    await expectLater(client.get('/x'), _apiError(ApiErrorType.invalidResponse));
  });
}
