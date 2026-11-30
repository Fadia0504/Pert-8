import 'package:flutter/material.dart';

class NotificationDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;

  const NotificationDetailScreen({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final kategori = data['kategori']?.toString() ?? '';

    final IconData notificationIcon =
        kategori.toLowerCase() == 'promo'
            ? Icons.shopping_cart
            : Icons.notifications_active;

    final Color notificationColor =
        kategori.toLowerCase() == 'promo'
            ? Colors.orange
            : Colors.blue;

    // Pisahkan title dan body dari data tambahan.
    final extraData = Map<String, dynamic>.from(data)
      ..remove('title')
      ..remove('body');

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

          if (extraData.isEmpty)
            const Text('Tidak ada data tambahan.'),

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