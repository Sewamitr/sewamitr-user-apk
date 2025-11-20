import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/issue_model.dart';

class OSMFeedMap extends StatelessWidget {
  final List<IssueModel> issues;
  final Function(IssueModel)? onMarkerTap;

  const OSMFeedMap({
    super.key,
    required this.issues,
    this.onMarkerTap,
  });

  @override
  Widget build(BuildContext context) {
    final center = issues.isNotEmpty
        ? LatLng(issues.first.latitude, issues.first.longitude)
        : const LatLng(28.6139, 77.2090);

    return FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: 12,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.sewamitr.app',
        ),
        MarkerLayer(
          markers: issues.map((issue) {
            return Marker(
              point: LatLng(issue.latitude, issue.longitude),
              width: 40,
              height: 40,
              child: GestureDetector(
                onTap: () => onMarkerTap?.call(issue),
                child: Icon(
                  Icons.location_pin,
                  color: _getCategoryColor(issue.category),
                  size: 40,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'road':
        return Colors.orange;
      case 'water':
        return Colors.blue;
      case 'electricity':
        return Colors.yellow;
      case 'garbage':
        return Colors.green;
      case 'streetlight':
        return Colors.purple;
      case 'drainage':
        return Colors.brown;
      default:
        return Colors.red;
    }
  }
}
