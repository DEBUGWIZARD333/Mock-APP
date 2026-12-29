import 'dart:typed_data';

import 'package:flutter/material.dart';

class PrivateStorageImage extends StatefulWidget {
  const PrivateStorageImage({
    required this.loadImage,
    required this.height,
    required this.fit,
    super.key,
  });

  final Future<Uint8List> Function() loadImage;
  final double height;
  final BoxFit fit;

  @override
  State<PrivateStorageImage> createState() => _PrivateStorageImageState();
}

class _PrivateStorageImageState extends State<PrivateStorageImage> {
  late final Future<Uint8List> _image = widget.loadImage();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _image,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return SizedBox(
            height: widget.height,
            child: const Center(child: Text('Photo unavailable')),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null) {
          return SizedBox(
            height: widget.height,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        return Image.memory(
          bytes,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (context, error, stackTrace) => SizedBox(
            height: widget.height,
            child: const Center(child: Text('Photo unavailable')),
          ),
        );
      },
    );
  }
}
