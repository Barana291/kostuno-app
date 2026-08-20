enum CalculationType { fuel, electricity, heating, general }

enum GeneralCostPeriod { once, daily, weekly, monthly, yearly }

enum TripType { recurring, oneTime }

enum OneTimeTripDirection { oneWay, roundTrip }

enum FuelType { diesel, superE5, superE10, superPlus, lpg, other }

sealed class CalculationInputs {
  const CalculationInputs();

  Map<String, dynamic> toJson();
}

class FuelCalculationInputs extends CalculationInputs {
  const FuelCalculationInputs({
    required this.oneWayDistanceKm,
    required this.consumptionLitersPer100Km,
    required this.fuelPricePerLiter,
    this.daysPerWeek,
    this.tripType = TripType.recurring,
    this.oneTimeDirection = OneTimeTripDirection.roundTrip,
    this.fuelType,
  });

  final double oneWayDistanceKm;
  final double? daysPerWeek;
  final double consumptionLitersPer100Km;
  final double fuelPricePerLiter;
  final TripType tripType;
  final OneTimeTripDirection oneTimeDirection;
  final FuelType? fuelType;

  @override
  Map<String, dynamic> toJson() => {
    'oneWayDistanceKm': oneWayDistanceKm,
    if (daysPerWeek != null) 'daysPerWeek': daysPerWeek,
    'consumptionLitersPer100Km': consumptionLitersPer100Km,
    'fuelPricePerLiter': fuelPricePerLiter,
    'tripType': tripType.name,
    if (tripType == TripType.oneTime) 'oneTimeDirection': oneTimeDirection.name,
    if (fuelType != null) 'fuelType': fuelType!.name,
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

class GeneralCalculationInputs extends CalculationInputs {
  const GeneralCalculationInputs({required this.amount, required this.period});

  final double amount;
  final GeneralCostPeriod period;

  @override
  Map<String, dynamic> toJson() => {'amount': amount, 'period': period.name};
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
    this.includeInTotal = false,
  });

  final String id;
  final CalculationType type;
  final double monthlyCost;
  final double yearlyCost;
  final String summary;
  final DateTime createdAt;
  final CalculationInputs? inputs;
  final String? label;
  final bool includeInTotal;

  CalculationHistoryItem copyWith({bool? includeInTotal}) =>
      CalculationHistoryItem(
        id: id,
        type: type,
        monthlyCost: monthlyCost,
        yearlyCost: yearlyCost,
        summary: summary,
        createdAt: createdAt,
        inputs: inputs,
        label: label,
        includeInTotal: includeInTotal ?? this.includeInTotal,
      );

  String get title {
    return switch (type) {
      CalculationType.fuel => 'Fahrtkosten',
      CalculationType.electricity => 'Stromkosten',
      CalculationType.heating => 'Heizkosten',
      CalculationType.general => 'Sonstige Kosten',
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
      'includeInTotal': includeInTotal,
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
      includeInTotal: json['includeInTotal'] == true,
    );
  }

  static CalculationInputs? _inputsFromJson(
    CalculationType type,
    Map<String, dynamic> json,
  ) {
    double? number(String key) => (json[key] as num?)?.toDouble();

    return switch (type) {
      CalculationType.fuel => _fuelInputsFromJson(json),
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
      CalculationType.general => switch (number('amount')) {
        final amount? => GeneralCalculationInputs(
          amount: amount,
          period: GeneralCostPeriod.values.firstWhere(
            (period) => period.name == json['period'],
            orElse: () => GeneralCostPeriod.once,
          ),
        ),
        _ => null,
      },
    };
  }

  static FuelCalculationInputs? _fuelInputsFromJson(Map<String, dynamic> json) {
    double? number(String key) => (json[key] as num?)?.toDouble();
    final distance = number('oneWayDistanceKm');
    final consumption = number('consumptionLitersPer100Km');
    final price = number('fuelPricePerLiter');
    if (distance == null || consumption == null || price == null) return null;

    final tripType = TripType.values.firstWhere(
      (type) => type.name == json['tripType'],
      orElse: () => TripType.recurring,
    );
    final days = number('daysPerWeek');
    if (tripType == TripType.recurring && days == null) return null;

    FuelType? fuelType;
    final fuelTypeName = json['fuelType'];
    if (fuelTypeName is String) {
      for (final type in FuelType.values) {
        if (type.name == fuelTypeName) fuelType = type;
      }
    }

    return FuelCalculationInputs(
      oneWayDistanceKm: distance,
      daysPerWeek: days,
      consumptionLitersPer100Km: consumption,
      fuelPricePerLiter: price,
      tripType: tripType,
      oneTimeDirection: OneTimeTripDirection.values.firstWhere(
        (direction) => direction.name == json['oneTimeDirection'],
        orElse: () => OneTimeTripDirection.roundTrip,
      ),
      fuelType: fuelType,
    );
  }
}
