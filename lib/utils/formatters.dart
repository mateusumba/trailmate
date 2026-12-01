// Formatação de valores em português de Portugal (sem depender de dados de locale).

const _diasSemana = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
const _meses = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

String _dois(int n) => n.toString().padLeft(2, '0');

// 41.5 -> "41,5 km"; 49 -> "49 km".
String formatKm(double km) {
  var texto = km.toStringAsFixed(1).replaceAll('.', ',');
  if (texto.endsWith(',0')) texto = texto.substring(0, texto.length - 2);
  return '$texto km';
}

// 45 -> "45 min"; 120 -> "2 h"; 125 -> "2 h 05 min".
String formatDuration(int minutos) {
  if (minutos < 60) return '$minutos min';
  final h = minutos ~/ 60;
  final m = minutos % 60;
  return m == 0 ? '$h h' : '$h h ${_dois(m)} min';
}

String formatHour(DateTime d) => '${_dois(d.hour)}:${_dois(d.minute)}';

// "Hoje · 09:30", "Amanhã · 09:30" ou "sex, 21 nov · 09:30".
String formatWhen(DateTime d, {DateTime? now}) {
  final agora = now ?? DateTime.now();
  final hoje = DateTime.utc(agora.year, agora.month, agora.day);
  final dia = DateTime.utc(d.year, d.month, d.day);
  final diff = dia.difference(hoje).inDays;
  final hora = formatHour(d);
  if (diff == 0) return 'Hoje · $hora';
  if (diff == 1) return 'Amanhã · $hora';
  return '${_diasSemana[d.weekday - 1]}, ${d.day} ${_meses[d.month - 1]} · $hora';
}

// Abreviatura do mês em maiúsculas ("NOV").
String monthShort(DateTime d) => _meses[d.month - 1].toUpperCase();

String formatParticipants(int n) {
  if (n == 0) return 'Sem participantes';
  return n == 1 ? '1 participante' : '$n participantes';
}

// "sex, 21 nov 2026 · 09:30" (data completa, para detalhes e formulários).
String formatDateTimeFull(DateTime d) =>
    '${_diasSemana[d.weekday - 1]}, ${d.day} ${_meses[d.month - 1]} ${d.year} · ${formatHour(d)}';

// Formato que a API aceita em data_hora: "2026-12-01T09:30:00" (hora local, sem fuso).
String formatApiDateTime(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_dois(d.month)}-${_dois(d.day)}T${_dois(d.hour)}:${_dois(d.minute)}:00';

// Cabeçalho de um dia na agenda: "Hoje", "Amanhã", "Ontem" ou "sex, 21 nov" (com o ano se for outro).
String formatDayHeader(DateTime d, {DateTime? now}) {
  final agora = now ?? DateTime.now();
  final hoje = DateTime.utc(agora.year, agora.month, agora.day);
  final dia = DateTime.utc(d.year, d.month, d.day);
  final diff = dia.difference(hoje).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == 1) return 'Amanhã';
  if (diff == -1) return 'Ontem';
  final base = '${_diasSemana[d.weekday - 1]}, ${d.day} ${_meses[d.month - 1]}';
  return d.year == agora.year ? base : '$base ${d.year}';
}
// Formato que a API aceita em "data": "2026-12-01".
String formatApiDate(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${_dois(d.month)}-${_dois(d.day)}';

// "sex, 21 nov 2026" (só a data, sem hora).
String formatDateFull(DateTime d) => '${_diasSemana[d.weekday - 1]}, ${d.day} ${_meses[d.month - 1]} ${d.year}';