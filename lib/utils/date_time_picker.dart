import 'package:flutter/material.dart';

/// Escolha de data e hora. É uma interface para os testes poderem substituir os diálogos do sistema.
abstract class DateTimePicker {
  /// Devolve a data/hora escolhida ou null se o utilizador cancelar.
  /// [first] é o primeiro dia selecionável.
  Future<DateTime?> pick(BuildContext context, {required DateTime initial, required DateTime first});
}

/// Implementação real: seletor de data seguido do seletor de hora (em português, via localizações do Material).
class DialogDateTimePicker implements DateTimePicker {
  const DialogDateTimePicker();

  @override
  Future<DateTime?> pick(BuildContext context, {required DateTime initial, required DateTime first}) async {
    final data = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(first.year + 5, 12, 31),
      helpText: 'Escolher data',
    );
    if (data == null || !context.mounted) return null;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      helpText: 'Escolher hora',
    );
    if (hora == null) return null;
    return DateTime(data.year, data.month, data.day, hora.hour, hora.minute);
  }
}
