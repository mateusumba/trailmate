import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Categorias de erro que a interface precisa de distinguir.
enum ApiErrorType {
  connection, // sem rede / servidor desligado
  timeout, // servidor não respondeu a tempo
  validation, // 400 – dados inválidos
  unauthorized, // 401 – sem sessão / credenciais erradas
  forbidden, // 403 – recurso de outro utilizador
  notFound, // 404
  conflict, // 409 – ex.: email repetido, percurso em uso
  server, // 5xx
  invalidResponse, // resposta que não é JSON válido
  unknown,
}

/// Erro de um campo, vindo de "detalhes" nas respostas 400 da API.
class FieldError {
  const FieldError(this.field, this.message);
  final String field;
  final String message;
}

/// Único tipo de erro que os services lançam. Os controllers apanham-no
/// e mostram [message] ao utilizador (já em português).
class ApiException implements Exception {
  const ApiException(this.type, this.message, {this.statusCode, this.fieldErrors = const []});

  final ApiErrorType type;
  final String message;
  final int? statusCode;
  final List<FieldError> fieldErrors;

  /// Mensagem de erro de um campo concreto (para mostrar no formulário).
  String? messageFor(String field) {
    for (final e in fieldErrors) {
      if (e.field == field) return e.message;
    }
    return null;
  }

  @override
  String toString() => message;
}

/// Cliente HTTP centralizado: é o ÚNICO sítio da app que fala com a rede.
///  - junta a URL base, o cabeçalho JSON e o token (Authorization: Bearer);
///  - converte respostas/erros HTTP em dados ou em [ApiException];
///  - avisa a app (onUnauthorized) quando a sessão expira (401 com token).
class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl, Duration? timeout})
      : _http = httpClient ?? http.Client(),
        baseUrl = _semBarraFinal(baseUrl ?? AppConfig.apiBaseUrl),
        _timeout = timeout ?? AppConfig.requestTimeout;

  final http.Client _http;
  final Duration _timeout;
  final String baseUrl;

  String? _token;

  /// Chamado quando um pedido AUTENTICADO recebe 401 (token expirado/inválido).
  void Function()? onUnauthorized;

  void setToken(String? token) => _token = token;
  bool get hasToken => _token != null;

  Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);
  Future<dynamic> post(String path, {Object? body}) => _send('POST', path, body: body);
  Future<dynamic> put(String path, {Object? body}) => _send('PUT', path, body: body);
  Future<dynamic> patch(String path, {Object? body}) => _send('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  void dispose() => _http.close();

  Future<dynamic> _send(String method, String path, {Map<String, String>? query, Object? body}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) uri = uri.replace(queryParameters: query);

    final request = http.Request(method, uri)..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final enviouToken = _token != null;
    if (enviouToken) request.headers['Authorization'] = 'Bearer $_token';

    final http.Response response;
    try {
      response = await _http.send(request).then(http.Response.fromStream).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'O servidor demorou demasiado a responder. Tenta novamente.');
    } catch (_) {
      throw const ApiException(
        ApiErrorType.connection,
        'Não foi possível ligar ao servidor. Verifica a ligação e se o servidor está a correr.',
      );
    }
    return _handle(response, enviouToken);
  }

  dynamic _handle(http.Response response, bool enviouToken) {
    final status = response.statusCode;
    final sucesso = status >= 200 && status < 300;

    dynamic json;
    final texto = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (texto.trim().isNotEmpty) {
      try {
        json = jsonDecode(texto);
      } catch (_) {
        if (sucesso) {
          throw ApiException(ApiErrorType.invalidResponse, 'Resposta inválida do servidor.', statusCode: status);
        }
      }
    }
    if (sucesso) return json; // 204 -> null

    final erro = _paraExcecao(status, json);
    if (status == 401 && enviouToken) onUnauthorized?.call();
    throw erro;
  }

  ApiException _paraExcecao(int status, dynamic json) {
    final mapa = json is Map ? json : const {};
    final mensagemServidor = mapa['erro'] is String ? mapa['erro'] as String : null;

    final detalhes = <FieldError>[];
    if (mapa['detalhes'] is List) {
      for (final d in mapa['detalhes'] as List) {
        if (d is Map && d['campo'] is String && d['mensagem'] is String) {
          detalhes.add(FieldError(d['campo'] as String, d['mensagem'] as String));
        }
      }
    }

    final (tipo, padrao) = switch (status) {
      400 || 422 => (ApiErrorType.validation, 'Dados inválidos.'),
      401 => (ApiErrorType.unauthorized, 'A sessão expirou. Inicia sessão novamente.'),
      403 => (ApiErrorType.forbidden, 'Não tens permissão para esta operação.'),
      404 => (ApiErrorType.notFound, 'O recurso pedido não foi encontrado.'),
      409 => (ApiErrorType.conflict, 'Operação em conflito com dados existentes.'),
      >= 500 => (ApiErrorType.server, 'Ocorreu um erro no servidor. Tenta novamente mais tarde.'),
      _ => (ApiErrorType.unknown, 'Ocorreu um erro inesperado.'),
    };
    return ApiException(tipo, mensagemServidor ?? padrao, statusCode: status, fieldErrors: detalhes);
  }

  static String _semBarraFinal(String url) => url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
