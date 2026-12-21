import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/photo_repository.dart';
import '../enhance/smart_enhance_screen.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<PhotoRepository>();
    final items = repo.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Photo Library')),
      body: items.isEmpty
          ? const Center(
              child: Text('لا توجد صور محفوظة بعد. التقط صورة بالكاميرا للبدء.'),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SmartEnhanceScreen(photo: item),
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(item.latestPath),
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (item.versions.isNotEmpty)
                        const Positioned(
                          bottom: 4,
                          right: 4,
                          child: Icon(
                            Icons.auto_awesome,
                            size: 16,
                            color: Colors.lightBlueAccent,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
