import 'package:vpn_detector/vpn_detector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;

/// Service class to handle VPN detection
/// Note: VPN detection only works on Android and iOS platforms
class VpnService {
  static final VpnService _instance = VpnService._internal();
  factory VpnService() => _instance;
  VpnService._internal();

  final VpnDetector _vpnDetector = VpnDetector();

  /// Check if the current platform supports VPN detection
  bool get _isPlatformSupported {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (e) {
      return false;
    }
  }

  /// Check if VPN is currently active
  /// Returns true if VPN is connected, false otherwise
  /// On unsupported platforms (web, desktop), always returns false
  Future<bool> isVpnActive() async {
    // VPN detection only works on mobile platforms
    if (!_isPlatformSupported) {
      print('VPN detection not supported on this platform');
      return false;
    }

    try {
      final status = await _vpnDetector.isVpnActive();
      return status == VpnStatus.active;
    } catch (e) {
      // If detection fails, assume VPN is not active to avoid blocking users
      print('VPN detection error: $e');
      return false;
    }
  }

  /// Get the current VPN status
  /// Returns VpnStatus enum (active or notActive)
  /// On unsupported platforms, always returns notActive
  Future<VpnStatus> getVpnStatus() async {
    if (!_isPlatformSupported) {
      return VpnStatus.notActive;
    }

    try {
      return await _vpnDetector.isVpnActive();
    } catch (e) {
      print('VPN status check error: $e');
      return VpnStatus.notActive;
    }
  }
}
