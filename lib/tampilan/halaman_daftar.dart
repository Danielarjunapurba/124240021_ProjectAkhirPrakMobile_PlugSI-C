import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../layanan/layanan_otentikasi.dart';
import '../widget/dialog_sukses.dart';
import '../widget/dialog_peringatan.dart';
import '../widget/komponen_auth.dart';
import 'halaman_utama.dart';

// Halaman Pendaftaran Akun Baru (Registrasi)
class HalamanDaftar extends StatefulWidget {
  const HalamanDaftar({super.key});

  @override
  State<HalamanDaftar> createState() => _HalamanDaftarState();
}

class _HalamanDaftarState extends State<HalamanDaftar> {
  final _formKunci = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _teleponController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _konfirmasiPasswordController =
      TextEditingController();

  bool _sedangMemuat = false;
  bool _sembunyikanPassword = true;
  bool _sembunyikanKonfirmasi = true;
  String? _pesanErrorDuplikasi;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _teleponController.dispose();
    _passwordController.dispose();
    _konfirmasiPasswordController.dispose();
    super.dispose();
  }

  // Indikator kekuatan password sederhana (1 = lemah, 2 = sedang, 3 = kuat)
  int get _levelPassword {
    final p = _passwordController.text;
    if (p.isEmpty) return 0;
    if (p.length < 6) return 1;
    final bool adaAngka = RegExp(r'[0-9]').hasMatch(p);
    final bool adaHuruf = RegExp(r'[A-Za-z]').hasMatch(p);
    if (p.length >= 8 && adaAngka && adaHuruf) return 3;
    return 2;
  }

  // Fungsi Proses Pendaftaran dengan Pengecekan Akun Duplikat di Database
  Future<void> _prosesDaftar() async {
    if (!_formKunci.currentState!.validate()) return;

    if (_passwordController.text != _konfirmasiPasswordController.text) {
      showDialog(
        context: context,
        builder: (context) => const DialogPeringatan(
          judul: 'Password Berbeda',
          deskripsi:
              'Konfirmasi password tidak cocok dengan password yang Anda masukkan.',
        ),
      );
      return;
    }

    setState(() {
      _sedangMemuat = true;
      _pesanErrorDuplikasi = null;
    });

    // 1. Query pengecekan terlebih dahulu ke database (Database Lokal Hive & Database Online REST API)
    final String? duplikasi = await LayananOtentikasi.periksaDuplikasiAkun(
      email: _emailController.text.trim(),
      namaAtauUsername: _namaController.text.trim(),
    );

    // 2. Jika akun sudah ada di database, gagalkan proses registrasi secara langsung
    if (duplikasi != null) {
      if (!mounted) return;
      setState(() {
        _sedangMemuat = false;
        _pesanErrorDuplikasi = duplikasi;
      });

      showDialog(
        context: context,
        builder: (context) => DialogPeringatan(
          judul: 'Pendaftaran Ditolak',
          deskripsi: duplikasi,
        ),
      );
      return;
    }

    // 3. Pendaftaran hanya boleh berlanjut jika akun benar-benar baru dan belum tercatat di database
    final HasilRegistrasi hasil = await LayananOtentikasi.prosesDaftarAkunBaru(
      nama: _namaController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      nomorTelepon: _teleponController.text.trim(),
      peran: 'PEMESAN',
      lokasi: 'Indonesia 🇮🇩',
    );

    if (!mounted) return;
    setState(() => _sedangMemuat = false);

    if (hasil.berhasil) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => DialogSukses(
          judul: 'Registrasi Berhasil! 🎉',
          deskripsi:
              'Selamat datang, ${_namaController.text.trim()}!\n\nData akun Anda:\n• Nama / Username: ${_namaController.text.trim()}\n• WhatsApp: ${_teleponController.text.trim()}\n• Email: ${_emailController.text.trim()}\n\nAkun Anda telah dienkripsi dengan SHA-256 dan langsung aktif.',
          saatKlikOke: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HalamanUtama()),
              (route) => false,
            );
          },
        ),
      );
    } else {
      final String pesanGagal =
          hasil.pesanError ?? 'Email sudah terdaftar, silakan gunakan email lain';
      setState(() {
        _pesanErrorDuplikasi = pesanGagal;
      });

      showDialog(
        context: context,
        builder: (context) => DialogPeringatan(
          judul: 'Pendaftaran Ditolak',
          deskripsi: pesanGagal,
        ),
      );
    }
  }

  Widget _bangunLabelBagian(String teks, IconData ikon) {
    return Row(
      children: [
        Icon(ikon, size: 14, color: WarnaAuth.fokusTeal),
        const SizedBox(width: 6),
        Text(
          teks,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.85,
            color: WarnaAuth.fokusTeal,
          ),
        ),
      ],
    );
  }

  Widget _bangunIndikatorKekuatanPassword() {
    final int level = _levelPassword;
    if (level == 0) return const SizedBox.shrink();

    final Color warna = level == 1
        ? Colors.red.shade500
        : (level == 2 ? Colors.amber.shade700 : const Color(0xFF10B981));
    final String keterangan = level == 1
        ? 'Terlalu pendek (minimal 6 karakter)'
        : (level == 2
            ? 'Cukup aman • tambahkan angka agar makin kuat'
            : 'Password kuat & siap dienkripsi SHA-256');

    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(3, (i) {
              final aktif = i < level;
              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 4,
                  margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: aktif ? warna : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 5),
          Text(
            keterangan,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: warna,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String konfirmasi = _konfirmasiPasswordController.text;
    final bool konfirmasiTerisi = konfirmasi.isNotEmpty;
    final bool passwordCocok =
        konfirmasiTerisi && konfirmasi == _passwordController.text;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: WarnaAuth.latarHalaman,
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
              // Header Melengkung Senada dengan Halaman Login
              HeaderAuthMelengkung(
                tinggiMinimum: 208,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Tombol Kembali Frosted Glass
                        Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        // Lencana Peran Akun
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shopping_bag_rounded,
                                size: 14,
                                color: WarnaAuth.aksenEmas,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Akun Pemesan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Buat Akun Baru',
                            style: TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Titip belanja dari 5 negara dengan aman & terverifikasi Rekber Escrow.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xD9FFFFFF),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Kartu Formulir Registrasi Mengambang
              Transform.translate(
                offset: const Offset(0, -36),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    builder: (context, nilai, child) {
                      return Opacity(
                        opacity: nilai,
                        child: Transform.translate(
                          offset: Offset(0, (1 - nilai) * 14),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: const Color(0xFFE6EEF0)),
                            boxShadow: [
                              BoxShadow(
                                color: WarnaAuth.heroGelap.withValues(alpha: 0.09),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Form(
                            key: _formKunci,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Kotak Peringatan Error Duplikasi di UI
                                if (_pesanErrorDuplikasi != null) ...[
                                  Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 18),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF2F2),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFFCA5A5),
                                        width: 1.3,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.warning_amber_rounded,
                                          color: Colors.red.shade700,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Email Sudah Terdaftar',
                                                style: TextStyle(
                                                  color: Colors.red.shade900,
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _pesanErrorDuplikasi!,
                                                style: TextStyle(
                                                  color: Colors.red.shade800,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                // Bagian 1: Informasi Pribadi
                                _bangunLabelBagian(
                                  'INFORMASI PRIBADI',
                                  Icons.badge_outlined,
                                ),
                                const SizedBox(height: 12),

                                TextFormField(
                                  controller: _namaController,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) {
                                    if (_pesanErrorDuplikasi != null) {
                                      setState(
                                        () => _pesanErrorDuplikasi = null,
                                      );
                                    }
                                  },
                                  decoration: dekorasiInputAuth(
                                    label: 'Nama Lengkap / Username',
                                    hint: 'Contoh: Siti Nurhaliza',
                                    ikon: Icons.person_outline_rounded,
                                  ),
                                  validator: (value) {
                                    if (value == null ||
                                        value.trim().length < 3) {
                                      return 'Nama minimal 3 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 13),

                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) {
                                    if (_pesanErrorDuplikasi != null) {
                                      setState(
                                        () => _pesanErrorDuplikasi = null,
                                      );
                                    }
                                  },
                                  decoration: dekorasiInputAuth(
                                    label: 'Alamat Email',
                                    hint: 'contoh@email.com',
                                    ikon: Icons.email_outlined,
                                  ),
                                  validator: (value) {
                                    if (value == null || !value.contains('@')) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 13),

                                TextFormField(
                                  controller: _teleponController,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  decoration: dekorasiInputAuth(
                                    label: 'Nomor WhatsApp',
                                    hint: '0812xxxxxxxx',
                                    ikon: Icons.phone_outlined,
                                  ),
                                  validator: (value) {
                                    if (value == null ||
                                        value.trim().length < 10) {
                                      return 'Nomor telepon minimal 10 digit';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),

                                Divider(
                                  color: Colors.grey.shade200,
                                  height: 1,
                                ),
                                const SizedBox(height: 18),

                                // Bagian 2: Keamanan Akun
                                _bangunLabelBagian(
                                  'KEAMANAN AKUN',
                                  Icons.shield_outlined,
                                ),
                                const SizedBox(height: 12),

                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _sembunyikanPassword,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  decoration: dekorasiInputAuth(
                                    label: 'Password',
                                    hint: 'Minimal 6 karakter',
                                    ikon: Icons.lock_outline_rounded,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _sembunyikanPassword
                                            ? Icons.visibility_off_rounded
                                            : Icons.visibility_rounded,
                                        size: 20,
                                        color: WarnaAuth.teksSekunder,
                                      ),
                                      onPressed: () {
                                        setState(
                                          () => _sembunyikanPassword =
                                              !_sembunyikanPassword,
                                        );
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.length < 6) {
                                      return 'Password minimal 6 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                _bangunIndikatorKekuatanPassword(),
                                const SizedBox(height: 13),

                                TextFormField(
                                  controller: _konfirmasiPasswordController,
                                  obscureText: _sembunyikanKonfirmasi,
                                  textInputAction: TextInputAction.done,
                                  onChanged: (_) => setState(() {}),
                                  onFieldSubmitted: (_) => _prosesDaftar(),
                                  decoration: dekorasiInputAuth(
                                    label: 'Ulangi Password',
                                    hint: 'Ketik ulang password',
                                    ikon: Icons.lock_reset_rounded,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _sembunyikanKonfirmasi
                                            ? Icons.visibility_off_rounded
                                            : Icons.visibility_rounded,
                                        size: 20,
                                        color: WarnaAuth.teksSekunder,
                                      ),
                                      onPressed: () {
                                        setState(
                                          () => _sembunyikanKonfirmasi =
                                              !_sembunyikanKonfirmasi,
                                        );
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Konfirmasi password wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                                if (konfirmasiTerisi) ...[
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: Row(
                                      children: [
                                        Icon(
                                          passwordCocok
                                              ? Icons.check_circle_rounded
                                              : Icons.error_outline_rounded,
                                          size: 14,
                                          color: passwordCocok
                                              ? const Color(0xFF10B981)
                                              : Colors.red.shade500,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          passwordCocok
                                              ? 'Password cocok'
                                              : 'Konfirmasi password belum cocok',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: passwordCocok
                                                ? const Color(0xFF059669)
                                                : Colors.red.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 24),

                                // Tombol Daftar Gradien
                                TombolGradienAuth(
                                  label: 'Daftar Akun Baru',
                                  ikon: Icons.person_add_alt_1_rounded,
                                  sedangMemuat: _sedangMemuat,
                                  onTap: _prosesDaftar,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Tautan Kembali ke Halaman Login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Sudah punya akun? ',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: WarnaAuth.teksSekunder,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Text(
                                'Masuk Sekarang',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: WarnaAuth.fokusTeal,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
