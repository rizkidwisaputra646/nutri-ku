import 'dart:io';
import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../services/api_service.dart';
import '../services/food_log_service.dart';

// Enum untuk mengatur tampilan loading/error di ResultScreen
enum ScanState { idle, loading, success, error }

class ScanProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FoodLogService _foodLogService = FoodLogService();

  // Menyimpan daftar makanan hasil analisis API
  List<FoodItem> _results = [];
  List<FoodItem> get results => _results;

  // Menyimpan file foto lokal untuk ditampilkan di ResultScreen
  File? _currentImage;
  File? get currentImage => _currentImage;

  // Status proses saat ini
  ScanState _state = ScanState.idle;
  ScanState get state => _state;

  // Fungsi yang dipanggil oleh ScannerScreen
  Future<void> analyzeFood(String base64Image, File imageFile) async {
    _state = ScanState.loading;
    _currentImage = imageFile;
    notifyListeners(); // Memicu UI agar menampilkan loading

    try {
      // Memanggil ApiService milik Anda
      _results = await _apiService.analyzeImage(base64Image);
      _state = ScanState.success;
    } catch (e) {
      _results = [];
      _state = ScanState.error;
      rethrow; // Lempar error kembali ke UI (ScannerScreen) untuk ditampilkan di SnackBar
    } finally {
      notifyListeners(); // Memicu UI (ResultScreen) untuk menampilkan hasil atau error
    }
  }

  // Menyimpan hasil analisa ke Firestore
  Future<void> saveCurrentLog(String userId) async {
    if (_results.isEmpty) return;

    double totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (var item in _results) {
      totalCalories += item.calories;
      totalProtein += item.protein;
      totalCarbs += item.carbs;
      totalFat += item.fat;
    }

    await _foodLogService.saveFoodLog(
      userId: userId,
      items: _results,
      totalCalories: totalCalories,
      totalProtein: totalProtein,
      totalCarbs: totalCarbs,
      totalFat: totalFat,
    );
  }

  // Fungsi untuk mereset data saat user menekan tombol "Selesai"
  void reset() {
    _results = [];
    _currentImage = null;
    _state = ScanState.idle;
    notifyListeners();
  }
}