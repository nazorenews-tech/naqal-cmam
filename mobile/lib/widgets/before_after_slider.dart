import 'dart:io';
import 'package:flutter/material.dart';
import '../core/theme/aura_theme.dart';

class BeforeAfterSlider extends StatefulWidget {
  final String beforePath;
  final String afterPath;
  final String beforeLabel;
  final String afterLabel;

  const BeforeAfterSlider({
    super.key,
    required this.beforePath,
    required this.afterPath,
    this.beforeLabel = 'Original',
    this.afterLabel = 'Enhanced',
  });

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final dividerX = width * _split;

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              _split = (_split + details.delta.dx / width).clamp(0.05, 0.95);
            });
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(File(widget.afterPath), fit: BoxFit.cover),
                ClipRect(
                  clipper: _LeftClipper(dividerX),
                  child: Image.file(File(widget.beforePath), fit: BoxFit.cover),
                ),
                Positioned(
                  left: dividerX - 1.5,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: AuraTheme.skyAccent),
                ),
                Positioned(
                  left: dividerX - 18,
                  top: height / 2 - 18,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: AuraTheme.skyAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.compare_arrows,
                      color: Colors.black,
                      size: 20,
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: _badge(widget.beforeLabel),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: _badge(widget.afterLabel),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black54,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AuraTheme.glassBorder),
        ),
        child: Text(text, style: const TextStyle(fontSize: 12)),
      );
}

class _LeftClipper extends CustomClipper<Rect> {
  final double width;
  _LeftClipper(this.width);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, width, size.height);

  @override
  bool shouldReclip(covariant _LeftClipper oldClipper) =>
      oldClipper.width != width;
}
