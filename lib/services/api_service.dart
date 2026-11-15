import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_item.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class FoodScanException implements Exception {
  final String message;
  FoodScanException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  // Masukkan URL Worker Anda yang sudah sukses di test
  static final String workerUrl = dotenv.env['WORKER_URL'] ?? '';

  Future<List<FoodItem>> analyzeImage(String base64Image) async {
    try {
      final response = await http.post(
        Uri.parse(workerUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'mime_type': 'image/jpeg',
          'image_base64': base64Image,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        if (responseData['success'] == true && responseData['items'] != null) {
          final List<dynamic> itemsData = responseData['items'];
          return itemsData.map((json) => FoodItem.fromJson(json)).toList();
        } else {
          final errorMsg = responseData['error'] ??
              'Objek pada gambar tidak teridentifikasi sebagai makanan/minuman.';
          throw FoodScanException(errorMsg);
        }
      } else {
        try {
          final Map<String, dynamic> responseData = jsonDecode(response.body);
          if (responseData['error'] != null) {
            throw FoodScanException(responseData['error'].toString());
          }
        } catch (e) {
          if (e is FoodScanException) rethrow;
        }

        if (response.statusCode == 500) {
          throw FoodScanException(
            'Objek tidak terdeteksi sebagai makanan. Pastikan foto memperlihatkan piring atau makanan dengan jelas.',
          );
        }
        throw FoodScanException('Server AI sedang sibuk (Kode: ${response.statusCode}).');
      }
    } on FoodScanException {
      rethrow;
    } catch (e) {
      throw FoodScanException(
        'Objek tidak terdeteksi sebagai makanan atau koneksi terganggu. Silakan foto piring makanan Anda atau gunakan Catat Manual.',
      );
    }
  }
}
