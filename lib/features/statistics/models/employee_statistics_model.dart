
class EmployeeStatistics {
  final String employeeId;
  final String hoursBasis;
  final StatisticsPeriod period;
  final StatisticsTotals totals;
  final List<HotelStatistics> byHotel;
  final List<RoleStatistics> byRole;

  EmployeeStatistics({
    required this.employeeId,
    required this.hoursBasis,
    required this.period,
    required this.totals,
    required this.byHotel,
    required this.byRole,
  });

  factory EmployeeStatistics.fromJson(Map<String, dynamic> json) {
    return EmployeeStatistics(
      employeeId: json['employeeId']?.toString() ?? '',
      hoursBasis: json['hoursBasis']?.toString() ?? '',
      period: StatisticsPeriod.fromJson(
        Map<String, dynamic>.from(json['period'] ?? {}),
      ),
      totals: StatisticsTotals.fromJson(
        Map<String, dynamic>.from(json['totals'] ?? {}),
      ),
      byHotel: (json['byHotel'] as List? ?? [])
          .map((e) => HotelStatistics.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(),
      byRole: (json['byRole'] as List? ?? [])
          .map((e) => RoleStatistics.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(),
    );
  }
}

class StatisticsPeriod {
  final String period;
  final String referenceDate;
  final String startDate;
  final String endDate;
  final String endExclusive;
  final String previousStart;
  final String previousEnd;
  final String previousEndExclusive;
  final String granularity;
  final String comparison;

  StatisticsPeriod({
    required this.period,
    required this.referenceDate,
    required this.startDate,
    required this.endDate,
    required this.endExclusive,
    required this.previousStart,
    required this.previousEnd,
    required this.previousEndExclusive,
    required this.granularity,
    required this.comparison,
  });

  factory StatisticsPeriod.fromJson(Map<String, dynamic> json) {
    return StatisticsPeriod(
      period: json['period']?.toString() ?? 'month',
      referenceDate: json['referenceDate']?.toString() ?? '',
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      endExclusive: json['endExclusive']?.toString() ?? '',
      previousStart: json['previousStart']?.toString() ?? '',
      previousEnd: json['previousEnd']?.toString() ?? '',
      previousEndExclusive:
          json['previousEndExclusive']?.toString() ?? '',
      granularity: json['granularity']?.toString() ?? '',
      comparison: json['comparison']?.toString() ?? '',
    );
  }
}

class StatisticsTotals {
  final double proposedHours;
  final double acceptedHours;
  final double workedHours;
  final double regularizedHours;
  final double validatedHours;
  final double unknownHours;
  final int legacyValidations;

  StatisticsTotals({
    required this.proposedHours,
    required this.acceptedHours,
    required this.workedHours,
    required this.regularizedHours,
    required this.validatedHours,
    required this.unknownHours,
    required this.legacyValidations,
  });

  factory StatisticsTotals.fromJson(Map<String, dynamic> json) {
    double readNumber(String key) =>
        (json[key] as num?)?.toDouble() ?? 0;

    return StatisticsTotals(
      proposedHours: readNumber('proposedHours'),
      acceptedHours: readNumber('acceptedHours'),
      workedHours: readNumber('workedHours'),
      regularizedHours: readNumber('regularizedHours'),
      validatedHours: readNumber('validatedHours'),
      unknownHours: readNumber('unknownHours'),
      legacyValidations:
          (json['legacyValidations'] as num?)?.toInt() ?? 0,
    );
  }
}

class HotelStatistics {
  final String organizationId;
  final String hotel;
  final StatisticsTotals totals;

  HotelStatistics({
    required this.organizationId,
    required this.hotel,
    required this.totals,
  });

  factory HotelStatistics.fromJson(Map<String, dynamic> json) {
    return HotelStatistics(
      organizationId: json['organizationId']?.toString() ?? '',
      hotel: json['hotel']?.toString() ?? 'Établissement inconnu',
      totals: StatisticsTotals.fromJson(json),
    );
  }
}

class RoleStatistics {
  final String role;
  final StatisticsTotals totals;

  RoleStatistics({
    required this.role,
    required this.totals,
  });

  factory RoleStatistics.fromJson(Map<String, dynamic> json) {
    return RoleStatistics(
      role: json['role']?.toString() ?? 'Poste non renseigné',
      totals: StatisticsTotals.fromJson(json),
    );
  }
}
