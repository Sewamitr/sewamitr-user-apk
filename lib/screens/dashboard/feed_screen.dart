import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' show cos, sin, asin, sqrt;
import '../../services/language_service.dart';
import '../../services/issue_service.dart';
import '../../services/location_service.dart';
import '../../services/auth_service.dart';
import '../../models/issue_model.dart';
import '../../widgets/osm_feed_map.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  List<IssueModel> _issues = [];
  bool _isLoading = true;
  String _selectedFilter = 'Nearby';
  String? _currentLocation;
  double? _currentLat;
  double? _currentLng;
  final double _radiusKm = 1.0;
  Set<String> _votedIssues = {};

  @override
  void initState() {
    super.initState();
    _loadLocation();
    _loadIssues();
  }

  Future<void> _loadLocation() async {
    try {
      final location = await LocationService().getCurrentLocation();
      if (!mounted) return;
      final address = await LocationService().getAddressFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (!mounted) return;
      setState(() {
        _currentLat = location.latitude;
        _currentLng = location.longitude;
        _currentLocation = address;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _currentLat = 28.6139;
        _currentLng = 77.2090;
        _currentLocation = 'Location unavailable';
      });
    }
  }

  Future<void> _loadIssues() async {
    try {
      final issues = await IssueService().getAllIssues();
      await _loadUserVotes();
      setState(() {
        _issues = issues;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserVotes() async {
    try {
      final authService = context.read<AuthService>();
      if (authService.currentUser == null) return;
      
      final votes = await IssueService().getUserVotes(authService.currentUser!.id);
      if (mounted) {
        setState(() {
          _votedIssues = votes;
        });
      }
    } catch (e) {
      // Silently fail if votes table doesn't exist
    }
  }

  List<IssueModel> get _filteredIssues {
    // First filter by distance (1km radius)
    List<IssueModel> nearbyIssues = _issues;
    
    if (_currentLat != null && _currentLng != null) {
      nearbyIssues = _issues.where((issue) {
        final distance = _calculateDistance(
          _currentLat!,
          _currentLng!,
          issue.latitude,
          issue.longitude,
        );
        return distance <= _radiusKm;
      }).toList();
    }

    // Then apply additional filters
    switch (_selectedFilter) {
      case 'Trending':
        return nearbyIssues.where((issue) => issue.upvotes > 5).toList();
      case 'Highest Priority':
        return nearbyIssues.where((issue) => issue.status == 'pending').toList();
      case 'New':
        final now = DateTime.now();
        return nearbyIssues.where((issue) {
          final diff = now.difference(issue.createdAt).inDays;
          return diff <= 1;
        }).toList();
      default: // Nearby
        return nearbyIssues;
    }
  }

  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
        sin(dLng / 2) * sin(dLng / 2);
    
    final c = 2 * asin(sqrt(a));
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * 3.141592653589793 / 180;
  }

  @override
  Widget build(BuildContext context) {
    final languageService = context.watch<LanguageService>();

    return Scaffold(
      body: Column(
        children: [
          // Header with Map View toggle
          Container(
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      languageService.translate('map_view'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.layers, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            languageService.translate('heatmap'),
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Location Info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_on, color: Colors.blue[600], size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              languageService.translate('your_location'),
                              style: TextStyle(
                                color: Colors.blue[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _currentLocation ?? 'Loading...',
                              style: TextStyle(
                                color: Colors.blue[800],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Map View
          Container(
            height: 200,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: _isLoading || _currentLat == null || _currentLng == null
                ? Container(
                    color: Colors.grey[200],
                    child: const Center(child: CircularProgressIndicator()),
                  )
                : OSMFeedMap(
                    issues: _filteredIssues,
                  ),
          ),

          // Community Feed Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  languageService.translate('community_feed'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.radar, size: 14, color: Colors.blue[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${_filteredIssues.length} within 1km',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Filter Tabs
          Container(
            height: 50,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildFilterChip('Nearby', languageService.translate('nearby')),
                _buildFilterChip('Trending', languageService.translate('trending')),
                _buildFilterChip('Highest Priority', languageService.translate('highest_priority')),
                _buildFilterChip('New', languageService.translate('new')),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Issues Feed
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredIssues.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.feed, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No issues found',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filteredIssues.length,
                        itemBuilder: (context, index) {
                          final issue = _filteredIssues[index];
                          return _buildFeedCard(issue);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _selectedFilter = value);
        },
        backgroundColor: Colors.grey[100],
        selectedColor: const Color(0xFF2196F3),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildFeedCard(IssueModel issue) {
    String statusLabel;
    
    switch (issue.status) {
      case 'completed':
        statusLabel = 'resolved';
        break;
      case 'in_progress':
        statusLabel = 'in progress';
        break;
      default:
        statusLabel = 'in progress';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Badge
          if (issue.status == 'in_progress')
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          // Issue Image
          if (issue.mediaUrls.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              child: Image.network(
                issue.mediaUrls.first,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: const Icon(Icons.image, size: 48, color: Colors.grey),
                  );
                },
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category
                Text(
                  issue.category.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 8),

                // Title
                Text(
                  issue.description,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // Description
                Text(
                  issue.description,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 12),

                // Location
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        issue.address,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_currentLat != null && _currentLng != null)
                      Text(
                        '• ${_calculateDistance(_currentLat!, _currentLng!, issue.latitude, issue.longitude).toStringAsFixed(1)} km',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Actions
                Row(
                  children: [
                    GestureDetector(
                      onTap: _votedIssues.contains(issue.id) ? null : () async {
                        final authService = context.read<AuthService>();
                        final success = await IssueService().upvoteIssue(
                          issue.id.toString(),
                          authService.currentUser!.id,
                        );
                        
                        if (success) {
                          setState(() {
                            _votedIssues.add(issue.id!);
                          });
                          _loadIssues();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Upvoted!'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Already voted'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        }
                      },
                      child: Row(
                        children: [
                          Icon(
                            _votedIssues.contains(issue.id) ? Icons.thumb_up : Icons.thumb_up_outlined,
                            size: 16,
                            color: _votedIssues.contains(issue.id) ? Colors.blue[800] : Colors.blue[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${issue.upvotes}',
                            style: TextStyle(
                              color: _votedIssues.contains(issue.id) ? Colors.blue[800] : Colors.blue[600],
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.comment, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      '12',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      context.read<LanguageService>().translate('view_details'),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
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
}