import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:latihan_week8/api/api_service.dart';

/// Halaman yang dibuka ketika notifikasi di-klik
/// (dari notifikasi push maupun dari Kotak Masuk).
class NotificationDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;

  const NotificationDetailScreen({
    super.key,
    required this.data,
  });

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  /// [Materi 9] Backend mengirim "notification_id" di data payload.
  /// Jika ada, beri tahu backend bahwa notifikasi ini sudah dibaca.
  Future<void> _markAsRead() async {
    final id = int.tryParse(widget.data['notification_id']?.toString() ?? '');
    if (id == null) return; // notifikasi dari Postman/Firebase Console

    // Jika app dibuka dari kondisi MATI, sesi login Firebase mungkin belum
    // dipulihkan. Tunggu sebentar (maks. 5 detik) sampai user tersedia.
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance
          .authStateChanges()
          .firstWhere((user) => user != null)
          .timeout(const Duration(seconds: 5), onTimeout: () => null);
    }

    try {
      await ApiService.markAsRead(id);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal menandai dibaca: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final kategori = data['kategori']?.toString() ?? '';

    final IconData notificationIcon = kategori.toLowerCase() == 'promo'
        ? Icons.shopping_cart
        : Icons.notifications_active;

    final Color notificationColor =
        kategori.toLowerCase() == 'promo' ? Colors.orange : Colors.blue;

    // Pisahkan title, body & notification_id dari data tambahan.
    final extraData = Map<String, dynamic>.from(data)
      ..remove('title')
      ..remove('body')
      ..remove('notification_id');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Notifikasi'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(
            notificationIcon,
            size: 80,
            color: notificationColor,
          ),

          const SizedBox(height: 16),

          Text(
            data['title']?.toString() ?? '-',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          Text(
            data['body']?.toString() ?? '-',
            style: const TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          if (kategori.isNotEmpty)
            Center(
              child: Chip(
                label: Text('Kategori: $kategori'),
              ),
            ),

          const Divider(height: 32),

          const Text(
            'Data tambahan (data payload):',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          if (extraData.isEmpty) const Text('Tidak ada data tambahan.'),

          ...extraData.entries.map(
            (entry) => Card(
              child: ListTile(
                title: Text(entry.key),
                subtitle: Text(entry.value.toString()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}