import 'package:flutter/widgets.dart';
import 'package:trailmate/utils/date_time_picker.dart';

/// Substitui os diálogos de data/hora nos testes: devolve sempre [resposta] (null = utilizador cancelou).
class FakeDateTimePicker implements DateTimePicker {
  FakeDateTimePicker([this.resposta]);

  DateTime? resposta;
  int chamadas = 0;
  DateTime? ultimoInicial;

  @override
  Future<DateTime?> pick(BuildContext context, {required DateTime initial, required DateTime first}) async {
    chamadas++;
    ultimoInicial = initial;
    return resposta;
  }
}
