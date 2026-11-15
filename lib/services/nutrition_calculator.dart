class NutritionCalculator {
  /// Menghitung BMR berdasarkan formula Mifflin-St Jeor
  static double calculateBMR({
    required String gender,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    if (gender.toLowerCase() == 'male' || gender.toLowerCase() == 'pria') {
      return (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;
    } else {
      return (10 * weightKg) + (6.25 * heightCm) - (5 * age) - 161;
    }
  }

  /// Menghitung TDEE (Total Daily Energy Expenditure)
  static double calculateTDEE({
    required double bmr,
    required String activityLevel,
  }) {
    double factor = 1.2;
    switch (activityLevel.toLowerCase()) {
      case 'sedentary':
        factor = 1.2; // Jarang gerak / duduk terus
        break;
      case 'light':
        factor = 1.375; // Olahraga ringan 1-3 hari/minggu
        break;
      case 'moderate':
        factor = 1.55; // Olahraga sedang 3-5 hari/minggu
        break;
      case 'very_active':
        factor = 1.725; // Olahraga berat 6-7 hari/minggu
        break;
      default:
        factor = 1.2;
    }
    return bmr * factor;
  }

  /// Menghitung target kalori harian berdasarkan tujuan (goal)
  static int calculateDailyCalorieTarget({
    required double tdee,
    required String goal,
    required String gender,
  }) {
    double target = tdee;
    if (goal == 'loss') {
      target = tdee - 400; // Defisit moderat yang aman
      final double minSafe = (gender == 'female') ? 1200.0 : 1500.0;
      if (target < minSafe) target = minSafe;
    } else if (goal == 'gain') {
      target = tdee + 400; // Surplus bertahap
    }
    return target.round();
  }

  /// Menghitung target makronutrisi (Protein, Carbs, Fat)
  /// Rasio standar seimbang:
  /// - Protein: 25-30% kalori (4 kcal/g)
  /// - Lemak: 25-30% kalori (9 kcal/g)
  /// - Karbohidrat: 45-50% kalori (4 kcal/g)
  static Map<String, int> calculateMacros({
    required int dailyCalories,
    required String goal,
  }) {
    double proteinRatio = 0.25;
    double fatRatio = 0.25;
    double carbsRatio = 0.50;

    if (goal == 'loss') {
      proteinRatio = 0.30; // Protein lebih tinggi saat defisit untuk jaga massa otot
      fatRatio = 0.25;
      carbsRatio = 0.45;
    } else if (goal == 'gain') {
      proteinRatio = 0.25;
      fatRatio = 0.25;
      carbsRatio = 0.50;
    }

    final int proteinGrams = ((dailyCalories * proteinRatio) / 4).round();
    final int fatGrams = ((dailyCalories * fatRatio) / 9).round();
    final int carbsGrams = ((dailyCalories * carbsRatio) / 4).round();

    return {
      'protein': proteinGrams,
      'carbs': carbsGrams,
      'fat': fatGrams,
    };
  }

  /// Menghitung pembagian jatah kalori per sesi makan
  static Map<String, int> calculateMealSlotBudgets({
    required int dailyCalories,
    required int mealsPerDay,
  }) {
    if (mealsPerDay == 2) {
      // Intermittent fasting: Makan 1 & Makan 2 sama rata
      final half = (dailyCalories * 0.50).round();
      return {
        'Makan 1': half,
        'Makan 2': dailyCalories - half,
      };
    } else if (mealsPerDay == 4) {
      // Sarapan 25%, Siang 35%, Snack 15%, Malam 25%
      final breakfast = (dailyCalories * 0.25).round();
      final lunch = (dailyCalories * 0.35).round();
      final snack = (dailyCalories * 0.15).round();
      final dinner = dailyCalories - (breakfast + lunch + snack);
      return {
        'Sarapan': breakfast,
        'Makan Siang': lunch,
        'Camilan': snack,
        'Makan Malam': dinner,
      };
    } else {
      // 3x sehari standar: Sarapan 25%, Siang 40%, Malam 35%
      final breakfast = (dailyCalories * 0.25).round();
      final lunch = (dailyCalories * 0.40).round();
      final dinner = dailyCalories - (breakfast + lunch);
      return {
        'Sarapan': breakfast,
        'Makan Siang': lunch,
        'Makan Malam': dinner,
      };
    }
  }
}

