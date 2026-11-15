class UserProfile {
  final String uid;
  final String gender; // 'male' | 'female'
  final int age;
  final double height; // cm
  final double weight; // kg
  final String activityLevel; // 'sedentary' | 'light' | 'moderate' | 'very_active'
  final String goal; // 'loss' | 'maintain' | 'gain'
  final int mealsPerDay; // 2 | 3 | 4
  final int dailyCalorieTarget;
  final int proteinTarget;
  final int carbsTarget;
  final int fatTarget;
  final double bmr;
  final double tdee;

  UserProfile({
    required this.uid,
    required this.gender,
    required this.age,
    required this.height,
    required this.weight,
    required this.activityLevel,
    required this.goal,
    required this.mealsPerDay,
    required this.dailyCalorieTarget,
    required this.proteinTarget,
    required this.carbsTarget,
    required this.fatTarget,
    required this.bmr,
    required this.tdee,
  });

  Map<String, dynamic> toMap() {
    return {
      'gender': gender,
      'age': age,
      'height': height,
      'weight': weight,
      'activityLevel': activityLevel,
      'goal': goal,
      'mealsPerDay': mealsPerDay,
      'dailyCalorieTarget': dailyCalorieTarget,
      'proteinTarget': proteinTarget,
      'carbsTarget': carbsTarget,
      'fatTarget': fatTarget,
      'bmr': bmr,
      'tdee': tdee,
      'onboardingCompleted': true,
      'updatedAt': DateTime.now().toIso8601String(),
    };
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      gender: map['gender'] ?? 'male',
      age: (map['age'] ?? 25) as int,
      height: (map['height'] ?? 170).toDouble(),
      weight: (map['weight'] ?? 65).toDouble(),
      activityLevel: map['activityLevel'] ?? 'light',
      goal: map['goal'] ?? 'maintain',
      mealsPerDay: (map['mealsPerDay'] ?? 3) as int,
      dailyCalorieTarget: (map['dailyCalorieTarget'] ?? 2000) as int,
      proteinTarget: (map['proteinTarget'] ?? 120) as int,
      carbsTarget: (map['carbsTarget'] ?? 220) as int,
      fatTarget: (map['fatTarget'] ?? 65) as int,
      bmr: (map['bmr'] ?? 1600).toDouble(),
      tdee: (map['tdee'] ?? 2100).toDouble(),
    );
  }
}

