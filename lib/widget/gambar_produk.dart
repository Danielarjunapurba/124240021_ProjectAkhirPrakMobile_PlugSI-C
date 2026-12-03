import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Widget gambar produk hybrid: mendukung aset lokal (`assets/...`) dan URL jaringan (`http(s)://...`).
class GambarProduk extends StatelessWidget {
  final String sumberGambar;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData ikonCadangan;
  final double ukuranIkonCadangan;
  final Color? warnaIkonCadangan;
  final Color? warnaLatarCadangan;

  const GambarProduk({
    super.key,
    required this.sumberGambar,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.ikonCadangan = Icons.shopping_bag_outlined,
    this.ukuranIkonCadangan = 32,
    this.warnaIkonCadangan,
    this.warnaLatarCadangan,
  });

  bool get _sedangFlutterTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  Widget _bangunFallback() {
    return Container(
      width: width,
      height: height,
      color: warnaLatarCadangan ?? Colors.grey.shade200,
      child: Center(
        child: Icon(
          ikonCadangan,
          size: ukuranIkonCadangan,
          color: warnaIkonCadangan ?? Colors.grey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sumber = sumberGambar.trim();
    if (sumber.isEmpty) {
      return _bangunFallback();
    }

    if (sumber.startsWith('assets/')) {
      return Image.asset(
        sumber,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _bangunFallback(),
      );
    }

    if (sumber.startsWith('http://') || sumber.startsWith('https://')) {
      if (_sedangFlutterTest) {
        return _bangunFallback();
      }
      return Image.network(
        sumber,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _bangunFallback(),
      );
    }

    return _bangunFallback();
  }
}
