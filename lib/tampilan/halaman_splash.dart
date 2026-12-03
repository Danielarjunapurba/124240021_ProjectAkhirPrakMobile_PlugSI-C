import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widget/komponen_auth.dart';
import 'halaman_masuk.dart';
import 'halaman_utama.dart';

/// Halaman Splash Screen Beranimasi JastipGo (Tema Deep Emerald-Teal & Warm Amber)
class HalamanSplash extends StatefulWidget {
  final bool sudahMasuk;
  final Duration durasi;

  const HalamanSplash({
    super.key,
    required this.sudahMasuk,
    this.durasi = const Duration(milliseconds: 1700),
  });

  @override
  State<HalamanSplash> createState() => _HalamanSplashState();
}

class _HalamanSplashState extends State<HalamanSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _skalaLogo;
  late final Animation<double> _geserPesawat;
  late final Animation<double> _opasitasTeks;
  late final Animation<double> _progresBar;
  Timer? _timerNavigasi;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _skalaLogo = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _geserPesawat = Tween<double>(begin: 18.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.08, 0.62, curve: Curves.easeOutCubic),
      ),
    );

    _opasitasTeks = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.22, 0.72, curve: Curves.easeOut),
      ),
    );

    _progresBar = Tween<double>(begin: 0.08, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    _controller.forward();

    _timerNavigasi = Timer(widget.durasi, _navigasiKeTujuan);
  }

  void _navigasiKeTujuan() {
    if (!mounted) return;
    final Widget tujuan = widget.sudahMasuk
        ? const HalamanUtama()
        : const HalamanMasuk();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => tujuan,
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _timerNavigasi?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                WarnaAuth.heroGelap,
                WarnaAuth.heroTengah,
                WarnaAuth.heroTerang,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Ornamen lingkaran lembut kanan atas
              Positioned(
                top: -70,
                right: -55,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              // Ornamen cincin kiri bawah
              Positioned(
                bottom: -85,
                left: -60,
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                      width: 28,
                    ),
                  ),
                ),
              ),
              // Kilau aksen emas lembut tengah kanan
              Positioned(
                top: 190,
                right: 36,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: WarnaAuth.aksenEmas.withValues(alpha: 0.14),
                  ),
                ),
              ),

              SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Spacer(flex: 3),

                          // Logo Frosted-Glass + Animasi Pesawat Meluncur
                          Transform.scale(
                            scale: _skalaLogo.value,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: Transform.translate(
                                offset: Offset(
                                  -_geserPesawat.value,
                                  _geserPesawat.value * 0.6,
                                ),
                                child: const Icon(
                                  Icons.flight_takeoff_rounded,
                                  size: 46,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Nama Brand & Tagline
                          Opacity(
                            opacity: _opasitasTeks.value.clamp(0.05, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, (1 - _opasitasTeks.value) * 14),
                              child: Column(
                                children: [
                                  const Text(
                                    'JastipGo',
                                    style: TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: -0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Smart Global & Domestic Jastip',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.13,
                                      ),
                                      borderRadius: BorderRadius.circular(30),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '🇯🇵 Jepang  •  🇰🇷 Korea  •  🇨🇳 China  •  🇬🇧 UK  •  🇸🇬 SG',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.94,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const Spacer(flex: 3),

                          // Progress Bar Halus & Badge Keamanan Bawah
                          Padding(
                            padding: const EdgeInsets.only(bottom: 34),
                            child: Column(
                              children: [
                                Container(
                                  width: 148,
                                  height: 4.5,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: _progresBar.value,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFBBF24),
                                            Colors.white,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.verified_user_rounded,
                                      size: 13,
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Rekber Escrow • Enkripsi SHA-256',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withValues(
                                          alpha: 0.72,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
