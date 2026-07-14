enum CalculationType { fuel, electricity, heating }

class CalculationHistoryItem {
  const CalculationHistoryItem({
    required this.id,
    required this.type,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.summary,
    required this.createdAt,
  });

  final String id;
  final CalculationType type;
  final double monthlyCost;
  final double yearlyCost;
  final String summary;
  final DateTime createdAt;

  String get title {
    return switch (type) {
      CalculationType.fuel => 'Fahrtkosten',
      CalculationType.electricity => 'Stromkosten',
      CalculationType.heating => 'Heizkosten',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.name,
      'monthlyCost': monthlyCost,
      'yearlyCost': yearlyCost,
      'summary': summary,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CalculationHistoryItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;

    final type = CalculationType.values.firstWhere(
      (item) => item.name == typeName,
      orElse: () => CalculationType.fuel,
    );

    return CalculationHistoryItem(
      id: json['id'] as String? ?? '',
      type: type,
      monthlyCost: (json['monthlyCost'] as num?)?.toDouble() ?? 0,
      yearlyCost: (json['yearlyCost'] as num?)?.toDouble() ?? 0,
      summary: json['summary'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
