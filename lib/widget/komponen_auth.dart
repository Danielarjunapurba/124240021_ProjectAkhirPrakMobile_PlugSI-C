import 'package:flutter/material.dart';

/// Palet warna modern khusus halaman otentikasi JastipGo (Deep Emerald-Teal & Warm Amber)
class WarnaAuth {
  static const Color heroGelap = Color(0xFF042F33);
  static const Color heroTengah = Color(0xFF0A5C5B);
  static const Color heroTerang = Color(0xFF128C82);
  static const Color aksenEmas = Color(0xFFF59E0B);
  static const Color latarHalaman = Color(0xFFF3F7F8);
  static const Color teksUtama = Color(0xFF0F172A);
  static const Color teksSekunder = Color(0xFF64748B);
  static const Color isiInput = Color(0xFFF4F7F9);
  static const Color garisInput = Color(0xFFDCE6E9);
  static const Color fokusTeal = Color(0xFF0F766E);
}

/// Header melengkung dengan gradasi emerald-teal & ornamen geometris lembut
class HeaderAuthMelengkung extends StatelessWidget {
  final Widget child;
  final double tinggiMinimum;
  final EdgeInsetsGeometry padding;

  const HeaderAuthMelengkung({
    super.key,
    required this.child,
    this.tinggiMinimum = 260,
    this.padding = const EdgeInsets.fromLTRB(24, 14, 24, 54),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: tinggiMinimum),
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
            // Ornamen lingkaran dekoratif kanan atas
            Positioned(
              top: -48,
              right: -38,
              child: Container(
                width: 175,
                height: 175,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
            // Ornamen cincin tipis kiri bawah
            Positioned(
              bottom: -36,
              left: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 22,
                  ),
                ),
              ),
            ),
            // Kilau aksen emas lembut kanan bawah
            Positioned(
              bottom: 18,
              right: 24,
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WarnaAuth.aksenEmas.withValues(alpha: 0.14),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol aksi utama modern bergradasi teal dengan efek bayangan halus
class TombolGradienAuth extends StatelessWidget {
  final String label;
  final IconData ikon;
  final bool sedangMemuat;
  final VoidCallback? onTap;

  const TombolGradienAuth({
    super.key,
    required this.label,
    required this.ikon,
    required this.sedangMemuat,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool aktif = !sedangMemuat && onTap != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 54,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: aktif
              ? const [Color(0xFF0A5C5B), Color(0xFF14968B)]
              : [Colors.grey.shade400, Colors.grey.shade400],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: aktif
            ? [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.32),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: aktif ? onTap : null,
          child: Center(
            child: sedangMemuat
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.4,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(ikon, color: Colors.white, size: 19),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Dekorasi TextFormField modern, lembut, dan konsisten untuk seluruh form otentikasi
InputDecoration dekorasiInputAuth({
  required String label,
  required String hint,
  required IconData ikon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(
      color: WarnaAuth.teksSekunder,
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
    ),
    floatingLabelStyle: const TextStyle(
      color: WarnaAuth.fokusTeal,
      fontWeight: FontWeight.w700,
    ),
    hintStyle: TextStyle(
      color: Colors.grey.shade400,
      fontSize: 13,
    ),
    prefixIcon: Padding(
      padding: const EdgeInsets.only(left: 12, right: 10),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFE6F4F3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(ikon, size: 18, color: WarnaAuth.fokusTeal),
      ),
    ),
    prefixIconConstraints: const BoxConstraints(minWidth: 56, minHeight: 40),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: WarnaAuth.isiInput,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: WarnaAuth.garisInput, width: 1.1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: WarnaAuth.fokusTeal, width: 1.8),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.red.shade400, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.red.shade600, width: 1.8),
    ),
  );
}
