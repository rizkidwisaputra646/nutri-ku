import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';
import 'nutrition_calculator.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Ambil profil user dari Firestore
  Future<UserProfile?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      final data = doc.data() ?? {};
      if (data['onboardingCompleted'] != true) return null;
      return UserProfile.fromMap(uid, data);
    } catch (e) {
      return null;
    }
  }

  /// Cek apakah user sudah menyelesaikan onboarding
  Future<bool> hasCompletedOnboarding(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) return false;
      return doc.data()?['onboardingCompleted'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Simpan atau perbarui profil nutrisi user
  Future<UserProfile> saveUserProfile({
    required String uid,
    required String gender,
    required int age,
    required double height,
    required double weight,
    required String activityLevel,
    required String goal,
    required int mealsPerDay,
  }) async {
    final bmr = NutritionCalculator.calculateBMR(
      gender: gender,
      weightKg: weight,
      heightCm: height,
      age: age,
    );

    final tdee = NutritionCalculator.calculateTDEE(
      bmr: bmr,
      activityLevel: activityLevel,
    );

    final dailyCalories = NutritionCalculator.calculateDailyCalorieTarget(
      tdee: tdee,
      goal: goal,
      gender: gender,
    );

    final macros = NutritionCalculator.calculateMacros(
      dailyCalories: dailyCalories,
      goal: goal,
    );

    final profile = UserProfile(
      uid: uid,
      gender: gender,
      age: age,
      height: height,
      weight: weight,
      activityLevel: activityLevel,
      goal: goal,
      mealsPerDay: mealsPerDay,
      dailyCalorieTarget: dailyCalories,
      proteinTarget: macros['protein']!,
      carbsTarget: macros['carbs']!,
      fatTarget: macros['fat']!,
      bmr: bmr,
      tdee: tdee,
    );

    await _db.collection('users').doc(uid).set(
      profile.toMap(),
      SetOptions(merge: true),
    );

    return profile;
  }
}

