import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_item.dart';

class FoodLogService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Menyimpan data hasil scan piring makanan ke Firestore
  Future<void> saveFoodLog({
    required String userId,
    required List<FoodItem> items,
    required String mealSlot,
    required double totalCalories,
    required double totalProtein,
    required double totalCarbs,
    required double totalFat,
    String? targetDate, // YYYY-MM-DD (Dukungan Backdated Logging)
  }) async {
    final String dateStr = targetDate ?? DateTime.now().toIso8601String().substring(0, 10);
    final logRef = _db.collection('users').doc(userId).collection('food_logs').doc();

    await logRef.set({
      'id': logRef.id,
      'timestamp': FieldValue.serverTimestamp(),
      'date': dateStr,
      'mealSlot': mealSlot,
      'items': items.map((item) => item.toMap()).toList(),
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
    });
  }

  /// Menyimpan catatan makanan secara MANUAL (Quick Manual Log)
  /// Mendukung pencatatan mundur (Backdated Food Logging) ke tanggal yang dipilih
  Future<void> saveManualFoodLog({
    required String userId,
    required String foodName,
    required String mealSlot,
    required double calories,
    double? protein,
    double? carbs,
    double? fat,
    double portion = 1.0,
    String? targetDate, // YYYY-MM-DD
  }) async {
    final String dateStr = targetDate ?? DateTime.now().toIso8601String().substring(0, 10);
    final logRef = _db.collection('users').doc(userId).collection('food_logs').doc();

    // Estimasi cerdas makro jika pengguna hanya mengisi kalori
    final double finalProtein = protein ?? (calories * 0.25 / 4.0);
    final double finalCarbs = carbs ?? (calories * 0.50 / 4.0);
    final double finalFat = fat ?? (calories * 0.25 / 9.0);

    final manualItem = FoodItem(
      name: foodName,
      quantity: 1,
      portion: portion * 100, // gram
      calories: calories,
      protein: finalProtein,
      carbs: finalCarbs,
      fat: finalFat,
      sourceDatabase: 'Manual Log',
    );

    await logRef.set({
      'id': logRef.id,
      'timestamp': FieldValue.serverTimestamp(),
      'date': dateStr,
      'mealSlot': mealSlot,
      'items': [manualItem.toMap()],
      'totalCalories': calories,
      'totalProtein': finalProtein,
      'totalCarbs': finalCarbs,
      'totalFat': finalFat,
      'isManual': true,
    });
  }

  /// Update data log makanan yang sudah ada (Edit Food Log)
  Future<void> updateFoodLog({
    required String userId,
    required String logId,
    required String foodName,
    required String mealSlot,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    final logRef = _db.collection('users').doc(userId).collection('food_logs').doc(logId);
    final doc = await logRef.get();
    if (!doc.exists) return;

    final manualItem = FoodItem(
      name: foodName,
      quantity: 1,
      portion: 100,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      sourceDatabase: 'Edited Log',
    );

    await logRef.update({
      'mealSlot': mealSlot,
      'items': [manualItem.toMap()],
      'totalCalories': calories,
      'totalProtein': protein,
      'totalCarbs': carbs,
      'totalFat': fat,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stream data makanan pada tanggal tertentu (YYYY-MM-DD)
  Stream<QuerySnapshot> getDailyLogsStream(String userId, String date) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .where('date', isEqualTo: date)
        .snapshots();
  }

  /// Stream data log makanan selama 7 hari terakhir (untuk halaman Insights / Analitik)
  Stream<QuerySnapshot> getWeeklyLogsStream(String userId) {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
        .snapshots();
  }

  /// Stream seluruh riwayat log makanan (diurutkan dari yang terbaru)
  Stream<QuerySnapshot> getAllLogsStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Mengambil kumpulan tanggal unik (`Set<String>`) yang memiliki catatan makanan (untuk dot indicator di kalender)
  Stream<Set<String>> getLoggedDatesStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .snapshots()
        .map((snapshot) {
      final Set<String> dates = {};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        if (data['date'] != null) {
          dates.add(data['date'] as String);
        }
      }
      return dates;
    });
  }

  /// Menghapus log makanan
  Future<void> deleteFoodLog(String userId, String logId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .doc(logId)
        .delete();
  }
}
