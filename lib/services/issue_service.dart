import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import '../models/issue_model.dart';
import 'notification_service.dart';

class IssueService {
  final _supabase = Supabase.instance.client;

  Future<String> uploadFile(File file, String path) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
    final fullPath = '$path/$fileName';
    
    await _supabase.storage.from('sewamitr').upload(fullPath, file);
    return _supabase.storage.from('sewamitr').getPublicUrl(fullPath);
  }

  Future<String> uploadFileBytes(Uint8List bytes, String fileName, String path) async {
    final fullFileName = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final fullPath = '$path/$fullFileName';
    
    await _supabase.storage.from('sewamitr').uploadBinary(fullPath, bytes);
    return _supabase.storage.from('sewamitr').getPublicUrl(fullPath);
  }

  Future<void> createIssue(IssueModel issue) async {
    await _supabase.from('issues').insert(issue.toMap());
  }

  Future<List<IssueModel>> getUserIssues(String userId) async {
    final response = await _supabase
        .from('issues')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    
    return (response as List)
        .map((data) => IssueModel.fromMap(data))
        .toList();
  }

  Future<List<IssueModel>> getAllIssues() async {
    final response = await _supabase
        .from('issues')
        .select()
        .order('created_at', ascending: false);
    
    return (response as List)
        .map((data) => IssueModel.fromMap(data))
        .toList();
  }

  Future<List<IssueModel>> getNearbyIssues(double lat, double lng, double radiusKm) async {
    final response = await _supabase.rpc('get_nearby_issues', params: {
      'lat': lat,
      'lng': lng,
      'radius_km': radiusKm,
    });
    
    return (response as List)
        .map((data) => IssueModel.fromMap(data))
        .toList();
  }

  Future<void> updateIssueStatus(String issueId, String status, int progress, NotificationService notificationService) async {
    // Get issue to find user_id
    final issue = await _supabase
        .from('issues')
        .select('user_id')
        .eq('id', issueId)
        .single();
    
    await _supabase
        .from('issues')
        .update({
          'status': status,
          'progress': progress,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', issueId);
    
    // Create notification for milestone progress
    if (progress == 25 || progress == 50 || progress == 75 || progress == 100) {
      await notificationService.createProgressNotification(
        issue['user_id'],
        issueId,
        progress,
      );
    }
  }

  Future<bool> upvoteIssue(String issueId, String userId) async {
    try {
      // Check if user already voted
      final existing = await _supabase
          .from('votes')
          .select()
          .eq('issue_id', issueId)
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existing != null) {
        return false; // Already voted
      }
      
      // Add vote
      await _supabase.from('votes').insert({
        'issue_id': int.parse(issueId),
        'user_id': userId,
      });
      
      // Increment upvote count
      await _supabase.rpc('upvote_issue', params: {'issue_id': int.parse(issueId)});
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<Set<String>> getUserVotes(String userId) async {
    try {
      final response = await _supabase
          .from('votes')
          .select('issue_id')
          .eq('user_id', userId);
      
      return (response as List)
          .map((data) => data['issue_id'].toString())
          .toSet();
    } catch (e) {
      // Return empty set if votes table doesn't exist yet
      return {};
    }
  }
}