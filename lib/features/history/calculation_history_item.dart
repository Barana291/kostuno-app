enum CalculationType { fuel, electricity, heating }

sealed class CalculationInputs {
  const CalculationInputs();

  Map<String, dynamic> toJson();
}

class FuelCalculationInputs extends CalculationInputs {
  const FuelCalculationInputs({
    required this.oneWayDistanceKm,
    required this.daysPerWeek,
    required this.consumptionLitersPer100Km,
    required this.fuelPricePerLiter,
  });

  final double oneWayDistanceKm;
  final double daysPerWeek;
  final double consumptionLitersPer100Km;
  final double fuelPricePerLiter;

  @override
  Map<String, dynamic> toJson() => {
    'oneWayDistanceKm': oneWayDistanceKm,
    'daysPerWeek': daysPerWeek,
    'consumptionLitersPer100Km': consumptionLitersPer100Km,
    'fuelPricePerLiter': fuelPricePerLiter,
  };
}

class ElectricityCalculationInputs extends CalculationInputs {
  const ElectricityCalculationInputs({
    required this.powerWatts,
    required this.hoursPerDay,
    required this.daysPerWeek,
    required this.pricePerKwh,
  });

  final double powerWatts;
  final double hoursPerDay;
  final double daysPerWeek;
  final double pricePerKwh;

  @override
  Map<String, dynamic> toJson() => {
    'powerWatts': powerWatts,
    'hoursPerDay': hoursPerDay,
    'daysPerWeek': daysPerWeek,
    'pricePerKwh': pricePerKwh,
  };
}

class HeatingCalculationInputs extends CalculationInputs {
  const HeatingCalculationInputs({
    required this.yearlyConsumptionKwh,
    required this.energyPricePerKwh,
    required this.monthlyBasePrice,
    this.livingAreaSquareMeters,
  });

  final double yearlyConsumptionKwh;
  final double energyPricePerKwh;
  final double monthlyBasePrice;
  final double? livingAreaSquareMeters;

  @override
  Map<String, dynamic> toJson() => {
    'yearlyConsumptionKwh': yearlyConsumptionKwh,
    'energyPricePerKwh': energyPricePerKwh,
    'monthlyBasePrice': monthlyBasePrice,
    if (livingAreaSquareMeters != null)
      'livingAreaSquareMeters': livingAreaSquareMeters,
  };
}

class CalculationHistoryItem {
  const CalculationHistoryItem({
    required this.id,
    required this.type,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.summary,
    required this.createdAt,
    this.inputs,
    this.label,
  });

  final String id;
  final CalculationType type;
  final double monthlyCost;
  final double yearlyCost;
  final String summary;
  final DateTime createdAt;
  final CalculationInputs? inputs;
  final String? label;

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
      if (inputs != null) 'inputs': inputs!.toJson(),
      if (label != null) 'label': label,
    };
  }

  factory CalculationHistoryItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;

    final type = CalculationType.values.firstWhere(
      (item) => item.name == typeName,
      orElse: () => CalculationType.fuel,
    );
    final rawInputs = json['inputs'];
    final inputs = rawInputs is Map
        ? _inputsFromJson(type, Map<String, dynamic>.from(rawInputs))
        : null;
    final rawLabel = json['label'];
    final trimmedLabel = rawLabel is String ? rawLabel.trim() : '';

    return CalculationHistoryItem(
      id: json['id'] as String? ?? '',
      type: type,
      monthlyCost: (json['monthlyCost'] as num?)?.toDouble() ?? 0,
      yearlyCost: (json['yearlyCost'] as num?)?.toDouble() ?? 0,
      summary: json['summary'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      inputs: inputs,
      label: trimmedLabel.isEmpty ? null : trimmedLabel,
    );
  }

  static CalculationInputs? _inputsFromJson(
    CalculationType type,
    Map<String, dynamic> json,
  ) {
    double? number(String key) => (json[key] as num?)?.toDouble();

    return switch (type) {
      CalculationType.fuel => switch ((
        number('oneWayDistanceKm'),
        number('daysPerWeek'),
        number('consumptionLitersPer100Km'),
        number('fuelPricePerLiter'),
      )) {
        (final a?, final b?, final c?, final d?) => FuelCalculationInputs(
          oneWayDistanceKm: a,
          daysPerWeek: b,
          consumptionLitersPer100Km: c,
          fuelPricePerLiter: d,
        ),
        _ => null,
      },
      CalculationType.electricity => switch ((
        number('powerWatts'),
        number('hoursPerDay'),
        number('daysPerWeek'),
        number('pricePerKwh'),
      )) {
        (final a?, final b?, final c?, final d?) =>
          ElectricityCalculationInputs(
            powerWatts: a,
            hoursPerDay: b,
            daysPerWeek: c,
            pricePerKwh: d,
          ),
        _ => null,
      },
      CalculationType.heating => switch ((
        number('yearlyConsumptionKwh'),
        number('energyPricePerKwh'),
        number('monthlyBasePrice'),
      )) {
        (final a?, final b?, final c?) => HeatingCalculationInputs(
          yearlyConsumptionKwh: a,
          energyPricePerKwh: b,
          monthlyBasePrice: c,
          livingAreaSquareMeters: number('livingAreaSquareMeters'),
        ),
        _ => null,
      },
    };
  }
}
