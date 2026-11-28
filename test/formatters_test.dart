import 'package:flutter_test/flutter_test.dart';
import 'package:trailmate/utils/formatters.dart';

void main() {
  test('formatKm usa vírgula decimal e omite ",0"', () {
    expect(formatKm(41.5), '41,5 km');
    expect(formatKm(49), '49 km');
    expect(formatKm(8.7), '8,7 km');
    expect(formatKm(0), '0 km');
    expect(formatKm(123.456), '123,5 km');
  });

  test('formatDuration', () {
    expect(formatDuration(45), '45 min');
    expect(formatDuration(120), '2 h');
    expect(formatDuration(125), '2 h 05 min');
    expect(formatDuration(1840), '30 h 40 min');
  });

  test('formatWhen: hoje, amanhã e data completa', () {
    final agora = DateTime(2026, 11, 21, 15, 0); // sábado
    expect(formatWhen(DateTime(2026, 11, 21, 9, 30), now: agora), 'Hoje · 09:30');
    expect(formatWhen(DateTime(2026, 11, 22, 18, 5), now: agora), 'Amanhã · 18:05');
    expect(formatWhen(DateTime(2026, 11, 27, 8, 0), now: agora), 'sex, 27 nov · 08:00');
    expect(formatWhen(DateTime(2026, 11, 20, 8, 0), now: agora), 'sex, 20 nov · 08:00');
  });

  test('formatParticipants e monthShort', () {
    expect(formatParticipants(0), 'Sem participantes');
    expect(formatParticipants(1), '1 participante');
    expect(formatParticipants(3), '3 participantes');
    expect(monthShort(DateTime(2026, 3, 1)), 'MAR');
  });
}
