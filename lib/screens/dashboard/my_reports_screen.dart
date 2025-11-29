import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../services/language_service.dart';
import '../../services/issue_service.dart';
import '../../services/auth_service.dart';
import '../../models/issue_model.dart';
import '../../theme/app_theme.dart';
import '../../utils/animations.dart';
import '../../utils/category_helper.dart';
import 'comments_bottom_sheet.dart';
import 'reopen_issue_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  List<IssueModel> _myIssues = [];
  bool _isLoading = true;
  Map<String, int> _commentCounts = {};

  @override
  void initState() {
    super.initState();
    _loadMyIssues();
  }

  Future<void> _loadMyIssues() async {
    final authService = context.read<AuthService>();
    if (authService.currentUser != null) {
      try {
        final issues = await IssueService().getUserIssues(authService.currentUser!.id);
        
        // Load comment counts
        for (var issue in issues) {
          if (issue.id != null) {
            final count = await IssueService().getCommentCount(issue.id!);
            _commentCounts[issue.id!] = count;
          }
        }

        if (!mounted) return;
        setState(() {
          _myIssues = issues;
          _isLoading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _shareIssue(IssueModel issue) async {
    final languageService = context.read<LanguageService>();
    final statusEmoji = issue.status == 'resolved' ? '✅' : 
                       issue.status == 'in_progress' ? '🚧' : '🆕';
    
    final shareText = '''
$statusEmoji *${languageService.translate('civic_issue_reporting_platform')}*

📍 *${languageService.translate('location')}:* ${issue.address}
🏷️ *${languageService.translate('category')}:* ${issue.category}
📝 *${languageService.translate('description')}:* ${issue.description}
👍 *${languageService.translate('upvotes')}:* ${issue.upvotes}

${languageService.translate('help_improve_your_community')}!
#SewaMitr #CivicIssue #${issue.category.replaceAll(' ', '')}
''';

    await Share.share(shareText);
  }

  @override
  Widget build(BuildContext context) {
    final languageService = context.watch<LanguageService>();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120.0,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.background,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          languageService.translate('my_reports'),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${_myIssues.length} reports submitted',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_myIssues.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_outlined, size: 64, color: Colors.grey[300]),
                    const SizedBox(height: 16),
                    Text(
                      languageService.translate('no_issues_reported'),
                      style: TextStyle(color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final issue = _myIssues[index];
                  return FadeInSlide(
                    delay: index * 0.1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: _buildReportCard(issue),
                    ),
                  );
                },
                childCount: _myIssues.length,
              ),
            ),
            
          const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
        ],
      ),
    );
  }

  Widget _buildReportCard(IssueModel issue) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          if (issue.mediaUrls.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Image.network(
                issue.mediaUrls.first,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getCategoryColor(issue.category).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getCategoryIcon(issue.category),
                            size: 14,
                            color: _getCategoryColor(issue.category),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            issue.category.toUpperCase(),
                            style: TextStyle(
                              color: _getCategoryColor(issue.category),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(issue.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        issue.status.toUpperCase().replaceAll('_', ' '),
                        style: TextStyle(
                          color: _getStatusColor(issue.status),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  issue.description,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  _formatDate(issue.createdAt),
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: issue.progress / 100,
                  backgroundColor: Colors.grey[100],
                  valueColor: AlwaysStoppedAnimation<Color>(_getStatusColor(issue.status)),
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                Text(
                  '${issue.progress}% Completed',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Container(height: 1, color: Colors.grey[100]),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildActionButton(
                      icon: Icons.thumb_up,
                      label: '${issue.upvotes}',
                      color: AppTheme.primary,
                      onTap: () {}, // User can't upvote their own issue again
                    ),
                    _buildActionButton(
                      icon: Icons.comment_outlined,
                      label: '${_commentCounts[issue.id] ?? 0}',
                      color: Colors.grey[600]!,
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => CommentsBottomSheet(issue: issue),
                        ).then((_) {
                          // Refresh comment count when returning
                          if (issue.id != null) {
                            IssueService().getCommentCount(issue.id!).then((count) {
                              if (mounted) {
                                setState(() {
                                  _commentCounts[issue.id!] = count;
                                });
                              }
                            });
                          }
                        });
                      },
                    ),
                    _buildActionButton(
                      icon: Icons.share_outlined,
                      label: 'Share',
                      color: Colors.grey[600]!,
                      onTap: () => _shareIssue(issue),
                    ),
                    if (_canReopenIssue(issue))
                      _buildActionButton(
                        icon: Icons.refresh,
                        label: 'Reopen',
                        color: Colors.orange[700]!,
                        onTap: () => _reopenIssue(issue),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                      onPressed: () => _confirmDelete(issue),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(IssueModel issue) async {
    final languageService = context.read<LanguageService>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Issue'),
        content: const Text('Are you sure you want to delete this issue? This will permanently remove all photos, audio, and data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(languageService.translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && issue.id != null) {
      try {
        await IssueService().deleteIssue(issue.id!);
        if (!mounted) return;
        setState(() => _myIssues.removeWhere((i) => i.id == issue.id));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Issue deleted successfully'), backgroundColor: Colors.green),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting issue: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  IconData _getCategoryIcon(String category) => CategoryHelper.getCategoryIcon(category);
  Color _getCategoryColor(String category) => CategoryHelper.getCategoryColor(category);

  bool _canReopenIssue(IssueModel issue) {
    final now = DateTime.now();
    
    // Check if within 48 hours of creation
    final hoursSinceCreation = now.difference(issue.createdAt).inHours;
    if (hoursSinceCreation <= 48) return true;
    
    // Check if within 48 hours of completion
    if (issue.completedAt != null) {
      final hoursSinceCompletion = now.difference(issue.completedAt!).inHours;
      if (hoursSinceCompletion <= 48) return true;
    }
    
    return false;
  }

  Future<void> _reopenIssue(IssueModel issue) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ReopenIssueScreen(issue: issue)),
    );
    
    if (result == true) {
      _loadMyIssues();
    }
  }
}