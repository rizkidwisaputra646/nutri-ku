class FoodItem {
  final String name;
  int quantity;
  double portion; // dalam gram
  double calories;
  double protein;
  double carbs;
  double fat;
  final String sourceDatabase;

  // Nilai referensi basis (per 1 gram) untuk kalkulasi dinamis saat porsi diedit
  final double baseCaloriesPerGram;
  final double baseProteinPerGram;
  final double baseCarbsPerGram;
  final double baseFatPerGram;

  FoodItem({
    required this.name,
    required this.quantity,
    required this.portion,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sourceDatabase,
    double? baseCaloriesPerGram,
    double? baseProteinPerGram,
    double? baseCarbsPerGram,
    double? baseFatPerGram,
  })  : baseCaloriesPerGram = baseCaloriesPerGram ?? (portion > 0 ? calories / (portion * (quantity > 0 ? quantity : 1)) : 0.0),
        baseProteinPerGram = baseProteinPerGram ?? (portion > 0 ? protein / (portion * (quantity > 0 ? quantity : 1)) : 0.0),
        baseCarbsPerGram = baseCarbsPerGram ?? (portion > 0 ? carbs / (portion * (quantity > 0 ? quantity : 1)) : 0.0),
        baseFatPerGram = baseFatPerGram ?? (portion > 0 ? fat / (portion * (quantity > 0 ? quantity : 1)) : 0.0);

  /// Memperbarui porsi gram atau quantity dan langsung merekalibrasi kalori serta makronutrisi
  void updatePortionAndQuantity({double? newPortion, int? newQuantity}) {
    if (newPortion != null && newPortion > 0) {
      portion = newPortion;
    }
    if (newQuantity != null && newQuantity > 0) {
      quantity = newQuantity;
    }

    // Rekalibrasi proporsional
    final totalGrams = portion * quantity;
    calories = (baseCaloriesPerGram * totalGrams);
    protein = (baseProteinPerGram * totalGrams);
    carbs = (baseCarbsPerGram * totalGrams);
    fat = (baseFatPerGram * totalGrams);
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    final nutrition = json['nutrition'] ?? {};
    final source = json['source'] ?? {};

    final initialPortion = (json['estimated_weight_grams'] ?? 100).toDouble();
    final initialQuantity = (json['quantity'] ?? 1) as int;
    final initialCal = (nutrition['calories'] ?? 0).toDouble();
    final initialProt = (nutrition['protein_g'] ?? 0).toDouble();
    final initialCarbs = (nutrition['carbohydrates_g'] ?? 0).toDouble();
    final initialFat = (nutrition['fat_g'] ?? 0).toDouble();

    return FoodItem(
      name: json['name'] ?? 'Unknown',
      quantity: initialQuantity,
      portion: initialPortion,
      calories: initialCal,
      protein: initialProt,
      carbs: initialCarbs,
      fat: initialFat,
      sourceDatabase: source['database'] ?? 'FatSecret',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'quantity': quantity,
      'portion': portion,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'sourceDatabase': sourceDatabase,
    };
  }
}
