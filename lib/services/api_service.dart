import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/food_item.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  // Masukkan URL Worker Anda yang sudah sukses di test
  static final String workerUrl = dotenv.env['WORKER_URL'] ?? '';

  Future<List<FoodItem>> analyzeImage(String base64Image) async {
    try {
      final response = await http.post(
        Uri.parse(workerUrl),
        headers: {
          'Content-Type': 'application/json',
          // Jika Worker belum pakai token auth, header ini bisa dibiarkan atau dihapus dulu
        },
        body: jsonEncode({
          'mime_type': 'image/jpeg',
          'image_base64': base64Image,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Cek apakah response success dan memiliki items
        if (responseData['success'] == true && responseData['items'] != null) {
          final List<dynamic> itemsData = responseData['items'];
          // Mapping list JSON menjadi list object FoodItem
          return itemsData.map((json) => FoodItem.fromJson(json)).toList();
        } else {
          final errorMsg =
              responseData['error'] ??
              'Format JSON tidak sesuai atau API gagal memproses.';
          throw Exception(errorMsg);
        }
      } else {
        try {
          final Map<String, dynamic> responseData = jsonDecode(response.body);
          if (responseData['error'] != null) {
            throw Exception(responseData['error']);
          }
        } catch (_) {
          // Ignore json decode error
        }
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Gagal menghubungi server AI: $e');
    }
  }
}
