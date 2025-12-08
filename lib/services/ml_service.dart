import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// ML Service for image validation via Hugging Face Spaces
class MLService {
  // Get API URL from environment or use default
  static String get _apiUrl => dotenv.env['ML_API_URL'] ?? 'http://localhost:7860';
  
  // Minimum confidence threshold
  static const double _minConfidenceThreshold = 0.5;

  /// Validates if the image matches the selected category
  /// Returns a Map with 'isValid' (bool), 'confidence' (double), and 'detectedLabels' (List<String>)
  Future<Map<String, dynamic>> validateImageCategory(
    XFile imageFile,
    String selectedCategory,
  ) async {
    try {
      print('🔍 ML Validation - Category: $selectedCategory');
      print('📸 Image: ${imageFile.path}');
      print('🌐 API: $_apiUrl');
      
      // If category is 'others', always return valid
      if (selectedCategory.toLowerCase() == 'others') {
        return {
          'isValid': true,
          'confidence': 1.0,
          'detectedLabels': ['others'],
          'message': 'Category "Others" accepts any image'
        };
      }

      // Read image file and convert to base64 (works on web and mobile)
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);
      
      // Call Flask API
      final response = await http.post(
        Uri.parse('$_apiUrl/predict'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'image': base64Image,
          'category': selectedCategory.toLowerCase(),
        }),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('ML API timeout - please check your internet connection');
        },
      );
      
      if (response.statusCode == 200) {
        final prediction = jsonDecode(response.body) as Map<String, dynamic>;
        
        // Check for errors
        if (prediction.containsKey('error')) {
          throw Exception(prediction['error']);
        }
        
        final isValid = prediction['is_valid'] as bool;
        final confidence = (prediction['confidence'] as num).toDouble();
        final predictedCategory = prediction['predicted_category'] as String;
        final allPredictions = prediction['all_predictions'] as Map<String, dynamic>;
        
        // Create detected labels list
        final detectedLabels = <String>[];
        final sortedPredictions = allPredictions.entries.toList()
          ..sort((a, b) => (b.value as num).compareTo(a.value as num));
        
        for (var i = 0; i < 3 && i < sortedPredictions.length; i++) {
          final entry = sortedPredictions[i];
          final conf = ((entry.value as num) * 100).toStringAsFixed(0);
          detectedLabels.add('${entry.key} ($conf%)');
        }
        
        if (isValid) {
          print('✅ MATCH: "$predictedCategory" (${(confidence * 100).toStringAsFixed(1)}%)');
        } else {
          print('❌ NO MATCH. Predicted: $predictedCategory, Expected: $selectedCategory, Confidence: ${(confidence * 100).toStringAsFixed(1)}%');
        }
        
        return {
          'isValid': isValid,
          'confidence': confidence,
          'detectedLabels': detectedLabels,
          'message': isValid
              ? 'Image matches category "$selectedCategory"'
              : 'Image may not match category "$selectedCategory". Detected: $predictedCategory'
        };
      } else {
        throw Exception('ML API error: ${response.statusCode}');
      }
      
    } catch (e) {
      print('❌ ML validation error: $e');
      // On error, return valid to not block user
      return {
        'isValid': true,
        'confidence': 0.0,
        'detectedLabels': [],
        'message': 'ML validation unavailable: $e'
      };
    }
  }

  void dispose() {
    // Cleanup if needed
  }
}
