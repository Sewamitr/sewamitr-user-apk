import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

class PriorityService {
  static const String _apiUrl = 'https://im-di4blo-priority.hf.space/predict';
  static const Duration _timeout = Duration(seconds: 5);

  /// Predicts the priority level of an issue based on an image
  /// Returns 'high', 'medium', or 'low'
  /// Falls back to 'medium' if prediction fails
  Future<String> predictPriority(XFile imageFile) async {
    try {
      // Create multipart request
      var request = http.MultipartRequest('POST', Uri.parse(_apiUrl));
      
      // Add the image file
      var fileBytes = await imageFile.readAsBytes();
      var multipartFile = http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: imageFile.name,
      );
      request.files.add(multipartFile);

      // Send request with timeout
      var streamedResponse = await request.send().timeout(_timeout);
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final priority = data['priority'] as String?;
        
        // Validate priority value
        if (priority != null && ['high', 'medium', 'low'].contains(priority)) {
          print('✅ Priority predicted: $priority (confidence: ${data['confidence']})');
          return priority;
        }
      }
      
      print('⚠️ Priority prediction failed with status ${response.statusCode}, using default');
      return 'medium';
    } catch (e) {
      print('⚠️ Priority prediction error: $e, using default');
      return 'medium';
    }
  }
}
