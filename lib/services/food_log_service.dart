import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_item.dart';

class FoodLogService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Menyimpan data hasil scan piring makanan ke Firestore
  Future<void> saveFoodLog({
    required String userId,
    required List<FoodItem> items,
    required double totalCalories,
    required double totalProtein,
    required double totalCarbs,
    required double totalFat,
  }) async {
    final String todayStr = DateTime.now().toIso8601String().substring(0, 10); // YYYY-MM-DD
    final logRef = _db.collection('users').doc(userId).collection('food_logs').doc();

    await logRef.set({
      'id': logRef.id,
      'timestamp': FieldValue.serverTimestamp(),
      'date': todayStr,
      'items': items.map((item) => {
        'name': item.name,
        'quantity': item.quantity,
        'portion': item.portion,
        'calories': item.calories,
        'protein': item.protein,
        'carbs': item.carbs,
        'fat': item.fat,
        'sourceDatabase': item.sourceDatabase,
      }).toList(),
      'totalCalories': totalCalories,
      'totalProtein': totalProtein,
      'totalCarbs': totalCarbs,
      'totalFat': totalFat,
    });
  }

  // Stream data makanan hari ini untuk tracker kalori
  Stream<QuerySnapshot> getDailyLogsStream(String userId, String date) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .where('date', isEqualTo: date)
        .snapshots();
  }

  // Stream data log makanan selama 7 hari terakhir
  Stream<QuerySnapshot> getWeeklyLogsStream(String userId) {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
        .snapshots();
  }

  // Stream seluruh data makanan untuk halaman Riwayat
  Stream<QuerySnapshot> getAllLogsStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // Menghapus data log makanan
  Future<void> deleteFoodLog(String userId, String logId) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('food_logs')
        .doc(logId)
        .delete();
  }
}
