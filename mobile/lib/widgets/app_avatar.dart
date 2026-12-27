import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/cream.dart';
import '../theme/frames.dart';

/// Decode a `data:image/...;base64,` string into bytes.
///
/// Profile pictures are stored as data URLs: the app has no file host behind it,
/// and a phone user has no way to paste a link. A 256px JPEG is about 20KB, which
/// is small enough to travel in the profile PATCH body and to keep in the row.
Uint8List? dataUrlBytes(String? url) {
  if (url == null || !url.startsWith('data:')) return null;
  final marker = url.indexOf('base64,');
  if (marker < 0) return null;
  try {
    return base64Decode(url.substring(marker + 7));
  } catch (_) {
    return null;
  }
}

/// The picture itself: photo when there is one, first letter when there is not.
class AppAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  const AppAvatar({super.key, required this.url, required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final value = (url ?? '').trim();
    final bytes = dataUrlBytes(value);
    final letter = name.trim().isEmpty ? 'ك' : name.trim().substring(0, 1);
    ImageProvider? image;
    if (bytes != null) {
      image = MemoryImage(bytes);
    } else if (value.startsWith('http')) {
      image = NetworkImage(value);
    }
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: C.cream,
        child: image == null
            ? Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.w900,
                    color: C.goldDeep,
                  ),
                ),
              )
            : Image(
                image: image,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: size * 0.4,
                      fontWeight: FontWeight.w900,
                      color: C.goldDeep,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Picture plus optional cosmetic frame, drawn around it.
class FramedAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final String? frameId;
  const FramedAvatar({super.key, required this.url, required this.name, required this.size, this.frameId});

  @override
  Widget build(BuildContext context) {
    final spec = frameById(frameId);
    if (spec == null) return AppAvatar(url: url, name: name, size: size);
    final inset = size * (spec.thickness * 2.1 + .06);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.square(size), painter: FramePainter(spec)),
          Padding(
            padding: EdgeInsets.all(inset),
            child: AppAvatar(url: url, name: name, size: size - inset * 2),
          ),
        ],
      ),
    );
  }
}
