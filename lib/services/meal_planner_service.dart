import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';
import 'nutrition_calculator.dart';

class IngredientItem {
  final String name;
  final String portion; // misal: "100 gram", "1 butir (55g)", dll.
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  IngredientItem({
    required this.name,
    required this.portion,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'portion': portion,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }

  factory IngredientItem.fromMap(Map<String, dynamic> map) {
    return IngredientItem(
      name: map['name'] ?? '',
      portion: map['portion'] ?? '',
      calories: (map['calories'] ?? 0) as int,
      protein: (map['protein'] ?? 0).toDouble(),
      carbs: (map['carbs'] ?? 0).toDouble(),
      fat: (map['fat'] ?? 0).toDouble(),
    );
  }
}

class MealItem {
  final String name;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final String desc;
  final List<IngredientItem> ingredients;

  MealItem({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.desc,
    this.ingredients = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'desc': desc,
      'ingredients': ingredients.map((i) => i.toMap()).toList(),
    };
  }

  factory MealItem.fromMap(Map<String, dynamic> map) {
    final rawIngredients = map['ingredients'] as List<dynamic>? ?? [];
    return MealItem(
      name: map['name'] ?? '',
      calories: (map['calories'] ?? 0) as int,
      protein: (map['protein'] ?? 0) as int,
      carbs: (map['carbs'] ?? 0) as int,
      fat: (map['fat'] ?? 0) as int,
      desc: map['desc'] ?? '',
      ingredients: rawIngredients
          .map((i) => IngredientItem.fromMap(Map<String, dynamic>.from(i)))
          .toList(),
    );
  }
}

class DailyPlan {
  final int dayNumber;
  final Map<String, MealItem> meals;
  bool isCompleted;

  DailyPlan({
    required this.dayNumber,
    required this.meals,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'dayNumber': dayNumber,
      'meals': meals.map((key, value) => MapEntry(key, value.toMap())),
      'isCompleted': isCompleted,
    };
  }

  factory DailyPlan.fromMap(Map<String, dynamic> map) {
    final rawMeals = map['meals'] as Map<String, dynamic>? ?? {};
    final parsedMeals = rawMeals.map(
      (key, val) => MapEntry(key, MealItem.fromMap(Map<String, dynamic>.from(val))),
    );

    return DailyPlan(
      dayNumber: (map['dayNumber'] ?? 1) as int,
      meals: parsedMeals,
      isCompleted: map['isCompleted'] == true,
    );
  }
}

class MealPlannerService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<List<DailyPlan>> getSavedMealPlan(String userId) async {
    try {
      final doc = await _db.collection('users').doc(userId).collection('meal_plans').doc('30_days').get();
      if (!doc.exists) return [];
      final data = doc.data();
      if (data == null || data['days'] == null) return [];

      final List<dynamic> daysList = data['days'];
      return daysList.map((e) => DailyPlan.fromMap(Map<String, dynamic>.from(e))).toList();
    } catch (_) {
      return [];
    }
  }

  /// Mendapatkan metadata rencana makan (target kalori dan frekuensi makan yang tersimpan saat digenerate)
  Future<Map<String, int>?> getSavedPlanMetadata(String userId) async {
    try {
      final doc = await _db.collection('users').doc(userId).collection('meal_plans').doc('30_days').get();
      if (!doc.exists) return null;
      final data = doc.data();
      if (data == null) return null;

      final calTarget = (data['dailyCalorieTarget'] ?? 0) as int;
      final mealsPerDay = (data['mealsPerDay'] ?? 0) as int;
      if (calTarget == 0 && mealsPerDay == 0) return null;

      return {
        'dailyCalorieTarget': calTarget,
        'mealsPerDay': mealsPerDay,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> toggleDayCompletion(String userId, int dayIndex, bool isCompleted) async {
    final docRef = _db.collection('users').doc(userId).collection('meal_plans').doc('30_days');
    final doc = await docRef.get();
    if (!doc.exists) return;

    final data = doc.data();
    if (data == null || data['days'] == null) return;

    final List<dynamic> daysList = List.from(data['days']);
    if (dayIndex >= 0 && dayIndex < daysList.length) {
      daysList[dayIndex]['isCompleted'] = isCompleted;
      await docRef.update({'days': daysList});
    }
  }

  /// Mengacak ulang (re-shuffle) menu 30 hari secara lokal (0 Token Gemini, 100% Cepat & Hemat)
  Future<List<DailyPlan>> reshuffleCurrentPlan(String userId, List<DailyPlan> currentPlans) async {
    if (currentPlans.isEmpty) return [];

    final random = Random();
    // Copy daftar meals dari currentPlans
    final List<Map<String, MealItem>> allMeals = currentPlans.map((p) => p.meals).toList();
    // Kocok secara acak menggunakan Fisher-Yates shuffle
    allMeals.shuffle(random);

    final List<DailyPlan> reshuffled = [];
    for (int i = 0; i < allMeals.length; i++) {
      reshuffled.add(DailyPlan(
        dayNumber: i + 1,
        meals: allMeals[i],
        isCompleted: false, // Reset checklist agar fresh
      ));
    }

    // Simpan hasil kocokan baru ke Firestore
    final docRef = _db.collection('users').doc(userId).collection('meal_plans').doc('30_days');
    await docRef.set({
      'generatedAt': DateTime.now().toIso8601String(),
      'days': reshuffled.map((d) => d.toMap()).toList(),
    }, SetOptions(merge: true));

    return reshuffled;
  }

  Future<List<DailyPlan>> generateAndSave30DaysPlan(UserProfile profile) async {
    final slotBudgets = NutritionCalculator.calculateMealSlotBudgets(
      dailyCalories: profile.dailyCalorieTarget,
      mealsPerDay: profile.mealsPerDay,
    );

    final Map<String, List<MealItem>> pool = await _fetchMealPool(profile, slotBudgets);

    final List<DailyPlan> thirtyDays = [];
    for (int day = 1; day <= 30; day++) {
      final Map<String, MealItem> dayMeals = {};

      slotBudgets.forEach((slotName, budget) {
        final list = pool[slotName] ?? [];
        if (list.isNotEmpty) {
          final index = (day - 1 + slotName.length) % list.length;
          dayMeals[slotName] = list[index];
        } else {
          dayMeals[slotName] = MealItem(
            name: 'Menu Sehat Seimbang',
            calories: budget,
            protein: (budget * 0.25 / 4).round(),
            carbs: (budget * 0.50 / 4).round(),
            fat: (budget * 0.25 / 9).round(),
            desc: 'Porsi seimbang protein, sayur, dan karbo kompleks.',
            ingredients: [
              IngredientItem(name: 'Karbohidrat Kompleks', portion: '100g', calories: (budget * 0.4).round(), protein: 4, carbs: 40, fat: 1),
              IngredientItem(name: 'Lauk Protein Utama', portion: '120g', calories: (budget * 0.4).round(), protein: 28, carbs: 0, fat: 8),
              IngredientItem(name: 'Sayuran Hijau', portion: '100g', calories: (budget * 0.2).round(), protein: 3, carbs: 8, fat: 2),
            ],
          );
        }
      });

      thirtyDays.add(DailyPlan(dayNumber: day, meals: dayMeals));
    }

    await _db
        .collection('users')
        .doc(profile.uid)
        .collection('meal_plans')
        .doc('30_days')
        .set({
      'generatedAt': DateTime.now().toIso8601String(),
      'dailyCalorieTarget': profile.dailyCalorieTarget,
      'mealsPerDay': profile.mealsPerDay,
      'days': thirtyDays.map((d) => d.toMap()).toList(),
    });

    return thirtyDays;
  }

  Future<Map<String, List<MealItem>>> _fetchMealPool(
    UserProfile profile,
    Map<String, int> slotBudgets,
  ) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

    if (apiKey.isEmpty) {
      return _generateLocalHealthyPool(slotBudgets);
    }

    try {
      final prompt = '''
Anda adalah nutrisionis ahli. Buatkan POOL variasi menu masakan Indonesia sehat untuk program ${profile.goal} (${profile.dailyCalorieTarget} kcal/hari).
Jatah kalori per sesi:
${slotBudgets.entries.map((e) => '- ${e.key}: ~${e.value} kcal').join('\n')}

Untuk masing-masing sesi buatkan 5 variasi menu.
SANGAT PENTING: Untuk setiap menu, cantumkan rincian bahan makanan spesifik beserta takaran berat (gram) dan nutrisinya!

Balas HANYA JSON murni tanpa markdown:
{
  ${slotBudgets.keys.map((k) => '"$k": [{"name": "string", "calories": number, "protein": number, "carbs": number, "fat": number, "desc": "string", "ingredients": [{"name": "string", "portion": "string (cth: 150g)", "calories": number, "protein": number, "carbs": number, "fat": number}]}]').join(',\n')}
}
''';

      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
      );

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 2500,
          }
        }),
      ).timeout(const Duration(seconds: 18));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final rawText = data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? '';
        final cleanJson = rawText.replaceAll('```json', '').replaceAll('```', '').trim();
        final Map<String, dynamic> parsed = jsonDecode(cleanJson);

        final Map<String, List<MealItem>> result = {};
        slotBudgets.forEach((slot, _) {
          if (parsed[slot] != null && parsed[slot] is List) {
            result[slot] = (parsed[slot] as List)
                .map((item) => MealItem.fromMap(Map<String, dynamic>.from(item)))
                .toList();
          }
        });

        if (result.isNotEmpty) return result;
      }
    } catch (_) {}

    return _generateLocalHealthyPool(slotBudgets);
  }

  Map<String, List<MealItem>> _generateLocalHealthyPool(Map<String, int> slotBudgets) {
    final Map<String, List<MealItem>> pool = {};

    final presetBreakfast = [
      MealItem(
        name: 'Oatmeal Pisang & Telur Rebus',
        calories: 350,
        protein: 18,
        carbs: 48,
        fat: 8,
        desc: 'Oatmeal hangat dengan irisan pisang dan telur rebus kaya serat.',
        ingredients: [
          IngredientItem(name: 'Rolled Oat Utuh', portion: '45g', calories: 170, protein: 6, carbs: 30, fat: 3),
          IngredientItem(name: 'Pisang Cavendish Iris', portion: '100g (1 buah)', calories: 90, protein: 1.2, carbs: 23, fat: 0.3),
          IngredientItem(name: 'Telur Ayam Rebus', portion: '55g (1 butir)', calories: 78, protein: 6.3, carbs: 0.6, fat: 5.3),
          IngredientItem(name: 'Susu UHT Rendah Lemak', portion: '100ml', calories: 45, protein: 3.5, carbs: 4.8, fat: 1.2),
        ],
      ),
      MealItem(
        name: 'Roti Gandum Panggang & Omelet Sayur',
        calories: 360,
        protein: 20,
        carbs: 40,
        fat: 12,
        desc: 'Roti gandum utuh disajikan bersama telur dadar bayam tanpa minyak jenuh.',
        ingredients: [
          IngredientItem(name: 'Roti Gandum Utuh', portion: '70g (2 lembar)', calories: 160, protein: 8, carbs: 28, fat: 2),
          IngredientItem(name: 'Telur Ayam Utuh', portion: '100g (2 butir)', calories: 140, protein: 12, carbs: 1, fat: 9.5),
          IngredientItem(name: 'Daun Bayam Segar Cincang', portion: '40g', calories: 10, protein: 1.1, carbs: 1.4, fat: 0.1),
          IngredientItem(name: 'Tomat Ceri Potong', portion: '50g', calories: 10, protein: 0.5, carbs: 2.0, fat: 0.1),
        ],
      ),
      MealItem(
        name: 'Bubur Ayam Sehat Kuah Bening',
        calories: 340,
        protein: 22,
        carbs: 45,
        fat: 7,
        desc: 'Bubur beras merah dengan suwiran dada ayam kukus dan seledri segar.',
        ingredients: [
          IngredientItem(name: 'Beras Merah (dimasak bubur)', portion: '150g', calories: 170, protein: 3.5, carbs: 36, fat: 1.2),
          IngredientItem(name: 'Dada Ayam Kukus Suwir', portion: '80g', calories: 130, protein: 24, carbs: 0, fat: 2.8),
          IngredientItem(name: 'Kuah Kaldu Bening Herbal', portion: '150ml', calories: 20, protein: 2, carbs: 1, fat: 0.5),
          IngredientItem(name: 'Kacang Kedelai Sangrai', portion: '10g', calories: 40, protein: 3.5, carbs: 3, fat: 1.8),
        ],
      ),
    ];

    final presetLunch = [
      MealItem(
        name: 'Nasi Merah + Dada Ayam Bakar + Sayur Asem',
        calories: 540,
        protein: 42,
        carbs: 58,
        fat: 10,
        desc: 'Menu favorit kaya protein dan serat segar untuk energi siang.',
        ingredients: [
          IngredientItem(name: 'Nasi Merah Pulen', portion: '150g (1 centong)', calories: 195, protein: 4.5, carbs: 42, fat: 1.5),
          IngredientItem(name: 'Dada Ayam Bakar Bumbu Rempah', portion: '130g', calories: 215, protein: 39, carbs: 1, fat: 4.5),
          IngredientItem(name: 'Sayur Asem (Kacang Panjang, Labu Siam)', portion: '150g', calories: 65, protein: 2.2, carbs: 11, fat: 1.0),
          IngredientItem(name: 'Tempe Ungkep Bakar', portion: '40g (1 potong)', calories: 75, protein: 7.5, carbs: 3.5, fat: 3.0),
        ],
      ),
      MealItem(
        name: 'Gado-Gado Segar Telur Rebus + Tahu Tempe',
        calories: 480,
        protein: 24,
        carbs: 52,
        fat: 16,
        desc: 'Sayuran rebus dengan saus kacang porsi terkontrol dan protein nabati.',
        ingredients: [
          IngredientItem(name: 'Sayuran (Kangkung, Tauge, Kacang Panjang)', portion: '150g', calories: 50, protein: 3.5, carbs: 9, fat: 0.5),
          IngredientItem(name: 'Kentang Rebus Potong Dadu', portion: '100g', calories: 87, protein: 2, carbs: 20, fat: 0.1),
          IngredientItem(name: 'Telur Ayam Rebus', portion: '55g (1 butir)', calories: 78, protein: 6.3, carbs: 0.6, fat: 5.3),
          IngredientItem(name: 'Tahu & Tempe Kukus', portion: '80g', calories: 130, protein: 12, carbs: 6, fat: 6.5),
          IngredientItem(name: 'Bumbu Kacang Alami Terkontrol', portion: '35g (2 sdm)', calories: 135, protein: 5.5, carbs: 8, fat: 9.5),
        ],
      ),
      MealItem(
        name: 'Ikan Kembung Bakar Sambal Matah + Lalapan',
        calories: 510,
        protein: 38,
        carbs: 42,
        fat: 14,
        desc: 'Kaya asam lemak Omega-3 dan rempah segar untuk stamina.',
        ingredients: [
          IngredientItem(name: 'Nasi Merah', portion: '120g', calories: 156, protein: 3.6, carbs: 34, fat: 1.2),
          IngredientItem(name: 'Ikan Kembung Bakar Tanpa Minyak', portion: '120g (1 ekor)', calories: 200, protein: 28, carbs: 0, fat: 9.0),
          IngredientItem(name: 'Sambal Matah Minyak Zaitun', portion: '25g', calories: 65, protein: 0.8, carbs: 3, fat: 5.5),
          IngredientItem(name: 'Lalapan Segar (Timun, Kemangi, Kubis)', portion: '100g', calories: 25, protein: 1.5, carbs: 4.5, fat: 0.2),
        ],
      ),
    ];

    final presetDinner = [
      MealItem(
        name: 'Ikan Nila Panggang + Cah Kangkung Bawang Putih',
        calories: 450,
        protein: 36,
        carbs: 35,
        fat: 11,
        desc: 'Makan malam ringan tinggi protein mudah dicerna sebelum tidur.',
        ingredients: [
          IngredientItem(name: 'Nasi Merah Porsi Malam', portion: '100g', calories: 130, protein: 3, carbs: 28, fat: 1),
          IngredientItem(name: 'Fillet Ikan Nila Bakar Teplon', portion: '130g', calories: 165, protein: 32, carbs: 0, fat: 3.5),
          IngredientItem(name: 'Tumis Kangkung Minyak Wijen', portion: '120g', calories: 65, protein: 3.2, carbs: 4.5, fat: 4.0),
          IngredientItem(name: 'Tahu Bakar Bumbu Kunyit', portion: '60g', calories: 55, protein: 5.5, carbs: 2, fat: 2.8),
        ],
      ),
      MealItem(
        name: 'Sup Ayam Jamur Wortel + Tahu Kukus',
        calories: 410,
        protein: 34,
        carbs: 38,
        fat: 9,
        desc: 'Sup hangat rendah kalori dengan jamur tiram dan dada ayam lembut.',
        ingredients: [
          IngredientItem(name: 'Dada Ayam Rebus Potong Dadu', portion: '110g', calories: 180, protein: 33, carbs: 0, fat: 3.5),
          IngredientItem(name: 'Jamur Tiram & Wortel Rebus', portion: '120g', calories: 55, protein: 2.8, carbs: 10, fat: 0.4),
          IngredientItem(name: 'Kentang Rebus Dadu', portion: '80g', calories: 70, protein: 1.6, carbs: 16, fat: 0.1),
          IngredientItem(name: 'Tahu Putih Kukus Daun Pisang', portion: '70g', calories: 55, protein: 6, carbs: 1.8, fat: 2.5),
        ],
      ),
    ];

    final presetSnack = [
      MealItem(
        name: 'Buah Apel Malang + Segelas Susu Kedelai',
        calories: 180,
        protein: 8,
        carbs: 28,
        fat: 3,
        desc: 'Camilan segar penunda lapar kaya antioksidan.',
        ingredients: [
          IngredientItem(name: 'Apel Malang Segar', portion: '120g (1 buah sedang)', calories: 70, protein: 0.4, carbs: 18, fat: 0.2),
          IngredientItem(name: 'Susu Kedelai Murni Tanpa Gula', portion: '200ml', calories: 95, protein: 7.2, carbs: 8, fat: 3.5),
        ],
      ),
      MealItem(
        name: 'Edamame Rebus Gurih',
        calories: 140,
        protein: 12,
        carbs: 10,
        fat: 5,
        desc: 'Kaya protein nabati dan serat tinggi.',
        ingredients: [
          IngredientItem(name: 'Kacang Edamame Polong Rebus', portion: '100g (bersih)', calories: 122, protein: 11.5, carbs: 9.8, fat: 5.2),
        ],
      ),
    ];

    slotBudgets.forEach((slot, budget) {
      if (slot.contains('Sarapan') || slot == 'Makan 1') {
        pool[slot] = presetBreakfast.map((m) => _adjustItemCalorie(m, budget)).toList();
      } else if (slot.contains('Siang') || slot == 'Makan 2') {
        pool[slot] = presetLunch.map((m) => _adjustItemCalorie(m, budget)).toList();
      } else if (slot.contains('Camilan') || slot.contains('Snack')) {
        pool[slot] = presetSnack.map((m) => _adjustItemCalorie(m, budget)).toList();
      } else {
        pool[slot] = presetDinner.map((m) => _adjustItemCalorie(m, budget)).toList();
      }
    });

    return pool;
  }

  MealItem _adjustItemCalorie(MealItem item, int targetBudget) {
    if (item.calories == 0) return item;
    final factor = targetBudget / item.calories;
    return MealItem(
      name: item.name,
      calories: targetBudget,
      protein: (item.protein * factor).round(),
      carbs: (item.carbs * factor).round(),
      fat: (item.fat * factor).round(),
      desc: item.desc,
      ingredients: item.ingredients.map((ing) {
        // Skalakan juga angka gramasi di teks porsi (misal "150g" jadi "120g")
        String updatedPortion = ing.portion;
        final match = RegExp(r'(\d+)\s*g').firstMatch(ing.portion);
        if (match != null) {
          final int originalGrams = int.tryParse(match.group(1)!) ?? 0;
          if (originalGrams > 0) {
            final int newGrams = (originalGrams * factor).round();
            updatedPortion = ing.portion.replaceFirst('${match.group(1)}g', '${newGrams}g');
          }
        }

        return IngredientItem(
          name: ing.name,
          portion: updatedPortion,
          calories: (ing.calories * factor).round(),
          protein: double.parse((ing.protein * factor).toStringAsFixed(1)),
          carbs: double.parse((ing.carbs * factor).toStringAsFixed(1)),
          fat: double.parse((ing.fat * factor).toStringAsFixed(1)),
        );
      }).toList(),
    );
  }
}
