import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:trailmate/config/theme.dart';
import 'package:trailmate/controllers/connection_controller.dart';
import 'package:trailmate/services/api_client.dart';
import 'package:trailmate/services/health_service.dart';
import 'package:trailmate/views/startup/connection_view.dart';

class _FakeHealth implements HealthService {
  _FakeHealth({this.falha});
  final ApiException? falha;

  @override
  Future<bool> isOnline() async {
    if (falha != null) throw falha!;
    return true;
  }
}

Widget _app(HealthService service) => ChangeNotifierProvider(
      create: (_) => ConnectionController(service, baseUrl: 'http://teste/api')..check(),
      child: MaterialApp(theme: AppTheme.light(), home: const ConnectionView()),
    );

void main() {
  testWidgets('mostra sucesso quando a API responde', (tester) async {
    await tester.pumpWidget(_app(_FakeHealth()));
    await tester.pump();
    expect(find.text('Ligação à API estabelecida'), findsOneWidget);
    expect(find.text('http://teste/api'), findsOneWidget);
  });

  testWidgets('mostra erro e botão de repetir quando a API falha', (tester) async {
    const erro = ApiException(ApiErrorType.connection, 'Sem ligação de teste.');
    await tester.pumpWidget(_app(_FakeHealth(falha: erro)));
    await tester.pump();
    expect(find.text('Sem ligação de teste.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });
}
