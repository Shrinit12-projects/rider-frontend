class Bike {
  const Bike({
    required this.id,
    required this.nickname,
    required this.make,
    required this.model,
    required this.modelYear,
    required this.fuelTankCapacityLiters,
    required this.isActive,
    this.estimatedRangeKm,
    this.registration,
    this.createdAt,
  });

  final String id;
  final String nickname;
  final String make;
  final String model;
  final int modelYear;
  final double fuelTankCapacityLiters;
  final int? estimatedRangeKm;
  final String? registration;
  final bool isActive;
  final String? createdAt;

  factory Bike.fromJson(Map<String, dynamic> json) => Bike(
    id: json['id']?.toString() ?? '',
    nickname: json['nickname']?.toString() ?? '',
    make: json['make']?.toString() ?? '',
    model: json['model']?.toString() ?? '',
    modelYear: (json['model_year'] as num?)?.toInt() ?? 0,
    fuelTankCapacityLiters:
        (json['fuel_tank_capacity_liters'] as num?)?.toDouble() ?? 0,
    estimatedRangeKm: (json['estimated_range_km'] as num?)?.toInt(),
    registration: json['registration']?.toString(),
    isActive: json['is_active'] == true,
    createdAt: json['created_at']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'nickname': nickname.trim(),
    'make': make.trim(),
    'model': model.trim(),
    'model_year': modelYear,
    'fuel_tank_capacity_liters': fuelTankCapacityLiters,
    if (estimatedRangeKm != null) 'estimated_range_km': estimatedRangeKm,
    if (registration != null && registration!.trim().isNotEmpty)
      'registration': registration!.trim(),
  };
}
