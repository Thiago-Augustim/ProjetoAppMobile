class Feriado {
  const Feriado({required this.data, required this.nome});

  final DateTime data;
  final String nome;

  /// Formato da BrasilAPI:
  /// {"date": "2026-11-20", "name": "Consciência Negra", "type": "national"}
  factory Feriado.fromJson(Map<String, dynamic> json) {
    return Feriado(
      data: DateTime.parse(json['date'] as String),
      nome: json['name'] as String,
    );
  }

  bool caiEm(DateTime dia) =>
      data.year == dia.year && data.month == dia.month && data.day == dia.day;
}
