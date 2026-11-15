import 'dart:io';
import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../services/api_service.dart';
import '../services/food_log_service.dart';

enum ScanState { idle, loading, success, error }

class ScanProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FoodLogService _foodLogService = FoodLogService();

  List<FoodItem> _results = [];
  List<FoodItem> get results => _results;

  File? _currentImage;
  File? get currentImage => _currentImage;

  ScanState _state = ScanState.idle;
  ScanState get state => _state;

  // Selected meal session (default: Lunch / Makan Siang)
  String _selectedMealSlot = 'Makan Siang';
  String get selectedMealSlot => _selectedMealSlot;

  void setMealSlot(String slot) {
    _selectedMealSlot = slot;
    notifyListeners();
  }

  // Update porsi / gramasi pada item spesifik
  void updateItemPortion(int index, double newGrams, int newQty) {
    if (index >= 0 && index < _results.length) {
      _results[index].updatePortionAndQuantity(newPortion: newGrams, newQuantity: newQty);
      notifyListeners();
    }
  }

  // Hapus item dari piring
  void removeItem(int index) {
    if (index >= 0 && index < _results.length) {
      _results.removeAt(index);
      notifyListeners();
    }
  }

  Future<void> analyzeFood(String base64Image, File imageFile) async {
    _state = ScanState.loading;
    _currentImage = imageFile;
    notifyListeners();

    try {
      _results = await _apiService.analyzeImage(base64Image);
      _state = ScanState.success;
    } catch (e) {
      _results = [];
      _state = ScanState.error;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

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
      mealSlot: _selectedMealSlot,
      totalCalories: totalCalories,
      totalProtein: totalProtein,
      totalCarbs: totalCarbs,
      totalFat: totalFat,
    );

    _results = [];
    _currentImage = null;
    _state = ScanState.idle;
    notifyListeners();
  }
}
