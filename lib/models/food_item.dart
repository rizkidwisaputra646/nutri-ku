class FoodItem {
  final String name;
  final int quantity;
  final double portion;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String sourceDatabase;

  FoodItem({
    required this.name,
    required this.quantity,
    required this.portion,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sourceDatabase,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    final nutrition = json['nutrition'] ?? {};
    final source = json['source'] ?? {};

    return FoodItem(
      name: json['name'] ?? 'Unknown',
      quantity: json['quantity'] ?? 1,
      portion: (json['estimated_weight_grams'] ?? 0).toDouble(),
      calories: (nutrition['calories'] ?? 0).toDouble(),
      protein: (nutrition['protein_g'] ?? 0).toDouble(),
      carbs: (nutrition['carbohydrates_g'] ?? 0).toDouble(),
      fat: (nutrition['fat_g'] ?? 0).toDouble(),
      sourceDatabase: source['database'] ?? 'FatSecret',
    );
  }
}