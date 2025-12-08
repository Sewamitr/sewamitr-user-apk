import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class DraftService {
  static const String _draftKey = 'issue_draft';
  
  // Save draft
  Future<void> saveDraft({
    required List<String> photoPaths,
    required String category,
    required String description,
    required double latitude,
    required double longitude,
    required String address,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final draftData = {
        'photos': photoPaths,
        'category': category,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'savedAt': DateTime.now().toIso8601String(),
      };
      
      await prefs.setString(_draftKey, jsonEncode(draftData));
      print('✅ Draft saved successfully');
    } catch (e) {
      print('❌ Error saving draft: $e');
    }
  }
  
  // Load draft
  Future<Map<String, dynamic>?> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final draftString = prefs.getString(_draftKey);
      
      if (draftString == null) return null;
      
      final draftData = jsonDecode(draftString) as Map<String, dynamic>;
      
      // Check if draft is older than 7 days
      final savedAt = DateTime.parse(draftData['savedAt']);
      final age = DateTime.now().difference(savedAt);
      
      if (age.inDays > 7) {
        // Delete expired draft
        await deleteDraft();
        print('🗑️ Deleted expired draft (${age.inDays} days old)');
        return null;
      }
      
      print('📝 Draft loaded: ${draftData['category']}');
      return draftData;
    } catch (e) {
      print('❌ Error loading draft: $e');
      return null;
    }
  }
  
  // Check if draft exists
  Future<bool> hasDraft() async {
    final draft = await loadDraft();
    return draft != null;
  }
  
  // Delete draft
  Future<void> deleteDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
      print('🗑️ Draft deleted');
    } catch (e) {
      print('❌ Error deleting draft: $e');
    }
  }
  
  // Get draft age in hours
  Future<int?> getDraftAge() async {
    try {
      final draft = await loadDraft();
      if (draft == null) return null;
      
      final savedAt = DateTime.parse(draft['savedAt']);
      final age = DateTime.now().difference(savedAt);
      return age.inHours;
    } catch (e) {
      return null;
    }
  }
}
