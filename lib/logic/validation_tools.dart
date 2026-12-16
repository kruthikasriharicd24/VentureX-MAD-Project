import 'dart:convert';
import 'dart:math' as math;

class ValidationToolsData {
  const ValidationToolsData({
    this.totalPotentialUsers = 0,
    this.annualPricePerUser = 0,
    this.serviceableMarketPercent = 0,
    this.targetAdoptionPercent = 0,
    this.monthlyPrice = 0,
    this.variableCostPerCustomer = 0,
    this.monthlyFixedCost = 0,
    this.customerAcquisitionCost = 0,
    this.newCustomersPerMonth = 0,
    this.customerValidationYesCount = 0,
  });

  final int totalPotentialUsers;
  final double annualPricePerUser;
  final double serviceableMarketPercent;
  final double targetAdoptionPercent;
  final double monthlyPrice;
  final double variableCostPerCustomer;
  final double monthlyFixedCost;
  final double customerAcquisitionCost;
  final int newCustomersPerMonth;
  final int customerValidationYesCount;

  static const surveyQuestions = [
    'How do you solve this problem today?',
    'What is the hardest part of that solution?',
    'How often does this problem affect you?',
    'What have you already paid or tried to fix it?',
    'Would you try this solution, and what would make you pay for it?',
  ];

  factory ValidationToolsData.fromJson(String source) {
    if (source.trim().isEmpty) return const ValidationToolsData();
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Expected validation data to be an object.');
    }
    return ValidationToolsData.fromMap(Map<String, dynamic>.from(decoded));
  }

  factory ValidationToolsData.fromMap(Map<String, dynamic> map) {
    double number(String key) {
      final value = map[key] as num?;
      return value == null
          ? 0
          : value.toDouble().clamp(0, double.infinity).toDouble();
    }

    int count(String key) {
      final value = map[key] as num?;
      return value == null ? 0 : value.toInt().clamp(0, 100000).toInt();
    }

    return ValidationToolsData(
      totalPotentialUsers: count('total_potential_users'),
      annualPricePerUser: number('annual_price_per_user'),
      serviceableMarketPercent:
          number('serviceable_market_percent').clamp(0, 100).toDouble(),
      targetAdoptionPercent:
          number('target_adoption_percent').clamp(0, 100).toDouble(),
      monthlyPrice: number('monthly_price'),
      variableCostPerCustomer: number('variable_cost_per_customer'),
      monthlyFixedCost: number('monthly_fixed_cost'),
      customerAcquisitionCost: number('customer_acquisition_cost'),
      newCustomersPerMonth: count('new_customers_per_month'),
      customerValidationYesCount: count('customer_validation_yes_count'),
    );
  }

  Map<String, dynamic> toMap() => {
        'total_potential_users': totalPotentialUsers,
        'annual_price_per_user': annualPricePerUser,
        'serviceable_market_percent': serviceableMarketPercent,
        'target_adoption_percent': targetAdoptionPercent,
        'monthly_price': monthlyPrice,
        'variable_cost_per_customer': variableCostPerCustomer,
        'monthly_fixed_cost': monthlyFixedCost,
        'customer_acquisition_cost': customerAcquisitionCost,
        'new_customers_per_month': newCustomersPerMonth,
        'customer_validation_yes_count': customerValidationYesCount,
      };

  String toJson() => jsonEncode(toMap());

  ValidationToolsData copyWith({
    int? totalPotentialUsers,
    double? annualPricePerUser,
    double? serviceableMarketPercent,
    double? targetAdoptionPercent,
    double? monthlyPrice,
    double? variableCostPerCustomer,
    double? monthlyFixedCost,
    double? customerAcquisitionCost,
    int? newCustomersPerMonth,
    int? customerValidationYesCount,
  }) =>
      ValidationToolsData(
        totalPotentialUsers: totalPotentialUsers ?? this.totalPotentialUsers,
        annualPricePerUser: annualPricePerUser ?? this.annualPricePerUser,
        serviceableMarketPercent:
            serviceableMarketPercent ?? this.serviceableMarketPercent,
        targetAdoptionPercent:
            targetAdoptionPercent ?? this.targetAdoptionPercent,
        monthlyPrice: monthlyPrice ?? this.monthlyPrice,
        variableCostPerCustomer:
            variableCostPerCustomer ?? this.variableCostPerCustomer,
        monthlyFixedCost: monthlyFixedCost ?? this.monthlyFixedCost,
        customerAcquisitionCost:
            customerAcquisitionCost ?? this.customerAcquisitionCost,
        newCustomersPerMonth: newCustomersPerMonth ?? this.newCustomersPerMonth,
        customerValidationYesCount:
            customerValidationYesCount ?? this.customerValidationYesCount,
      );

  double get tam => totalPotentialUsers * annualPricePerUser;
  double get sam => tam * serviceableMarketPercent / 100;
  double get som => sam * targetAdoptionPercent / 100;

  double get monthlyContribution =>
      monthlyPrice - variableCostPerCustomer - customerAcquisitionCost;

  int? get customersToBreakEven {
    final contribution = monthlyContribution;
    if (monthlyFixedCost <= 0) return 0;
    if (contribution <= 0) return null;
    return (monthlyFixedCost / contribution).ceil();
  }

  double get monthlyNetBurn =>
      monthlyFixedCost -
      (monthlyPrice - variableCostPerCustomer - customerAcquisitionCost) *
          newCustomersPerMonth;

  String get monthlyBurnLabel => monthlyNetBurn < 0
      ? 'Estimated monthly surplus'
      : 'Estimated monthly burn';

  double get monthlyBurnOrSurplus => monthlyNetBurn.abs();

  double get validationReadinessBonus =>
      readinessBonusFor(customerValidationYesCount);

  double get validationEvidenceBonus =>
      evidenceBonusFor(customerValidationYesCount);

  static double readinessBonusFor(int yesCount) =>
      math.min(10, yesCount.clamp(0, 100000) * 2).toDouble();

  static double evidenceBonusFor(int yesCount) =>
      math.min(0.20, yesCount.clamp(0, 100000) * 0.04).toDouble();
}
