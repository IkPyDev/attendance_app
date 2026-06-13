import 'package:attendance_app/screens/face_scan_screen.dart';
import 'package:attendance_app/screens/login_screen.dart';
import 'package:attendance_app/services/api_service.dart';
import 'package:attendance_app/services/auth_storage.dart';
import 'package:attendance_app/services/location_service.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

enum AttendanceAction { checkIn, checkOut }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;

  // Server javobi
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getLocation();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _logout();
        return;
      }
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await AuthStorage.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _startAttendance(AttendanceAction action) async {
    if (_data == null) return;
    final loc = _data!['location'] as Map<String, dynamic>;
    final targetLat = (loc['lat'] as num).toDouble();
    final targetLng = (loc['lng'] as num).toDouble();
    final radius = 50000;

    // 1. Joriy GPS olish
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    final pos = await LocationService.getCurrentPosition();
    if (!mounted) return;
    Navigator.pop(context); // loader

    if (pos == null) {
      _snack('GPS o\'chiq yoki ruxsat berilmagan');
      return;
    }

    // 2. Masofani hisoblash
    final distance = Geolocator.distanceBetween(
        pos.latitude, pos.longitude, targetLat, targetLng);

    if (distance > radius) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Hududda emassiz'),
          content: Text(
              'Sizgacha bo\'lgan masofa: ${distance.toStringAsFixed(1)} m\nRuxsat etilgan radius: ${radius.toStringAsFixed(0)} m'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    // 3. Yuzni skanerlash uchun ekranni ochish
    final user = _data!['user'] as Map<String, dynamic>;
    final photoUrl = ApiService.resolvePhotoUrl(user['photo_url'] as String);

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FaceScanScreen(
          referencePhotoUrl: photoUrl,
          action: action,
        ),
      ),
    );

    if (ok == true) {
      _snack(action == AttendanceAction.checkIn
          ? 'Check-in muvaffaqiyatli'
          : 'Check-out muvaffaqiyatli');
      _load();
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Davomat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 56, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                child: const Text('Qayta urinish'),
              ),
            ],
          ),
        ),
      );
    }
    if (_data == null) return const SizedBox.shrink();

    final user = _data!['user'] as Map<String, dynamic>;
    final att = _data!['attendance'] as Map<String, dynamic>;
    final loc = _data!['location'] as Map<String, dynamic>;
    final photoUrl = ApiService.resolvePhotoUrl(user['photo_url'] as String);

    final checkIn = att['check_in'] as String?;
    final checkOut = att['check_out'] as String?;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 56,
              backgroundColor: Colors.grey.shade200,
              backgroundImage: NetworkImage(photoUrl),
            ),
          ),
          const SizedBox(height: 24),
          _statusCard(checkIn, checkOut),
          const SizedBox(height: 16),
          _locationCard(loc),
          const SizedBox(height: 24),
          _actionButtons(checkIn, checkOut),
        ],
      ),
    );
  }

  Widget _statusCard(String? checkIn, String? checkOut) {
    String title;
    Color color;
    IconData icon;
    if (checkIn == null) {
      title = 'Hali kelmagansiz';
      color = Colors.orange;
      icon = Icons.schedule;
    } else if (checkOut == null) {
      title = 'Kelgansiz';
      color = Colors.green;
      icon = Icons.login;
    } else {
      title = 'Bugun ish tugagan';
      color = Colors.blueGrey;
      icon = Icons.check_circle;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 12),
            _timeRow('Kelgan', checkIn),
            const SizedBox(height: 4),
            _timeRow('Ketgan', checkOut),
          ],
        ),
      ),
    );
  }

  Widget _timeRow(String label, String? iso) {
    String value = '—';
    if (iso != null) {
      try {
        final dt = DateTime.parse(iso).toLocal();
        value = DateFormat('HH:mm').format(dt);
      } catch (_) {
        value = iso;
      }
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _locationCard(Map<String, dynamic> loc) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.location_on, color: Colors.blue),
                SizedBox(width: 8),
                Text('Ruxsat etilgan joy',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
                'lat: ${loc['lat']}, lng: ${loc['lng']}\nradius: ${loc['radius_meters']} m'),
          ],
        ),
      ),
    );
  }

  Widget _actionButtons(String? checkIn, String? checkOut) {
    final canCheckIn = checkIn == null;
    final canCheckOut = checkIn != null && checkOut == null;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: canCheckIn
                ? () => _startAttendance(AttendanceAction.checkIn)
                : null,
            icon: const Icon(Icons.login),
            label: const Text('Check-in'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: canCheckOut
                ? () => _startAttendance(AttendanceAction.checkOut)
                : null,
            icon: const Icon(Icons.logout),
            label: const Text('Check-out'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
