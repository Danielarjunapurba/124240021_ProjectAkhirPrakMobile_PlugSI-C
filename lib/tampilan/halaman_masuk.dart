import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../layanan/layanan_otentikasi.dart';
import '../layanan/layanan_biometrik.dart';
import '../widget/dialog_peringatan.dart';
import '../widget/komponen_auth.dart';
import 'halaman_daftar.dart';
import 'halaman_utama.dart';

// Halaman Masuk (Login) dengan Password Enkripsi SHA-256 & Biometrik Sidik Jari
class HalamanMasuk extends StatefulWidget {
  final bool pesanSesiKedaluwarsa;

  const HalamanMasuk({super.key, this.pesanSesiKedaluwarsa = false});

  @override
  State<HalamanMasuk> createState() => _HalamanMasukState();
}

class _HalamanMasukState extends State<HalamanMasuk> {
  final _formKunci = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _sedangMemuat = false;
  bool _sembunyikanPassword = true;

  @override
  void initState() {
    super.initState();
    _muatEmailTerakhir();
  }

  Future<void> _muatEmailTerakhir() async {
    final email = await LayananOtentikasi.ambilEmailTerakhir();
    if (email != null && email.isNotEmpty && mounted) {
      setState(() {
        _emailController.text = email;
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Fungsi Masuk Akun
  Future<void> _masukDenganEmailPassword() async {
    if (!_formKunci.currentState!.validate()) return;

    setState(() => _sedangMemuat = true);

    final pengguna = await LayananOtentikasi.prosesMasuk(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _sedangMemuat = false);

    if (pengguna != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HalamanUtama()),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) => const DialogPeringatan(
          judul: 'Gagal Masuk',
          deskripsi:
              'Email atau password yang Anda masukkan salah. Silakan coba lagi.',
        ),
      );
    }
  }

  // Fungsi Masuk Cepat dengan Sensor Sidik Jari / Biometrik
  Future<void> _masukDenganBiometrik() async {
    final String? emailTerdaftar =
        await LayananBiometrik.ambilEmailBiometrikTerdaftar();
    final String? namaTerdaftar =
        await LayananBiometrik.ambilNamaBiometrikTerdaftar();

    if (!mounted) return;

    if (emailTerdaftar == null) {
      showDialog(
        context: context,
        builder: (context) => const DialogPeringatan(
          judul: 'Biometrik Belum Didaftarkan',
          deskripsi:
              'Sensor sidik jari belum dihubungkan ke akun manapun.\n\nSilakan masuk terlebih dahulu menggunakan email dan password akun Anda, lalu aktifkan "Otentikasi Sidik Jari" di menu Profil.',
        ),
      );
      return;
    }

    final bool sukses = await LayananBiometrik.autentikasiSidikJari(
      pesanAlasan:
          'Pindai sidik jari Anda untuk masuk sebagai ${namaTerdaftar ?? emailTerdaftar}',
    );

    if (!mounted) return;

    if (sukses) {
      final pengguna = await LayananOtentikasi.masukDenganBiometrik(
        email: emailTerdaftar,
      );
      if (!mounted) return;
      if (pengguna != null) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HalamanUtama()),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => const DialogPeringatan(
            judul: 'Akun Tidak Ditemukan',
            deskripsi:
                'Data akun yang terdaftar pada sidik jari tidak ditemukan di database.',
          ),
        );
      }
    } else {
      showDialog(
        context: context,
        builder: (context) => const DialogPeringatan(
          judul: 'Biometrik Gagal',
          deskripsi:
              'Otentikasi sidik jari tidak dikenali atau dibatalkan. Silakan gunakan password.',
        ),
      );
    }
  }

  void _isiAkunDemo({
    required String email,
    required String labelPeran,
    required Color warnaSnack,
  }) {
    setState(() {
      _emailController.text = email;
      _passwordController.text = 'password123';
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Kredensial $labelPeran diisi otomatis. Ketuk Masuk Sekarang.'),
          backgroundColor: warnaSnack,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Widget _bangunKartuPeranDemo({
    required String judul,
    required String subjudul,
    required IconData ikon,
    required Color warnaUtama,
    required Color warnaLatar,
    required bool terpilih,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Material(
        color: terpilih ? warnaLatar : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: terpilih ? warnaUtama : const Color(0xFFE2E8F0),
                width: terpilih ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: warnaUtama.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(ikon, size: 17, color: warnaUtama),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: terpilih ? warnaUtama : WarnaAuth.teksUtama,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subjudul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: WarnaAuth.teksSekunder,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String emailAktif = _emailController.text.trim().toLowerCase();
    final bool pilihPemesan = emailAktif == 'pemesan@jastipgo.com';
    final bool pilihTraveler = emailAktif == 'traveler.dimas@jastipgo.com';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: WarnaAuth.latarHalaman,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Bagian Hero Header Melengkung Premium (Tengah Presisi)
                    HeaderAuthMelengkung(
                      tinggiMinimum: 256,
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 58),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Logo Pesawat Frosted-Glass Bersih
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.16),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.flight_takeoff_rounded,
                              size: 36,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'JastipGo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Titip Belanja Mancanegara Aman & Terpercaya',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Capsule 5 Negara Rute Aktif
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '🇯🇵 Jepang  •  🇰🇷 Korea  •  🇨🇳 China  •  🇬🇧 UK  •  🇸🇬 SG',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.94),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Kartu Login Mengambang (Tengah & Seimbang)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: Transform.translate(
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
                          padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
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
                                // Header Kartu + Badge Keamanan
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Selamat Datang',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
                                              color: WarnaAuth.teksUtama,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          SizedBox(height: 3),
                                          Text(
                                            'Masuk ke akun untuk mulai menitip',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: WarnaAuth.teksSekunder,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: const Color(0xFFA7F3D0),
                                        ),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.verified_user_rounded,
                                            size: 13,
                                            color: Color(0xFF047857),
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'SHA-256',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF047857),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                if (widget.pesanSesiKedaluwarsa) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFFBEB),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFFCD34D),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.lock_clock_rounded,
                                          color: Colors.amber.shade900,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Sesi telah kedaluwarsa. Demi keamanan akun Anda, silakan masuk kembali.',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.amber.shade900,
                                              height: 1.35,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),

                                // Input Email
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  onChanged: (_) => setState(() {}),
                                  decoration: dekorasiInputAuth(
                                    label: 'Alamat Email',
                                    hint: 'nama@email.com',
                                    ikon: Icons.email_outlined,
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Email wajib diisi';
                                    }
                                    if (!value.contains('@')) {
                                      return 'Format email tidak valid';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                // Input Password
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _sembunyikanPassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) =>
                                      _masukDenganEmailPassword(),
                                  decoration: dekorasiInputAuth(
                                    label: 'Password',
                                    hint: 'Masukkan password Anda',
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
                                        setState(() {
                                          _sembunyikanPassword =
                                              !_sembunyikanPassword;
                                        });
                                      },
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Password wajib diisi';
                                    }
                                    if (value.length < 6) {
                                      return 'Password minimal 6 karakter';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 22),

                                // Tombol Utama Masuk Gradien
                                TombolGradienAuth(
                                  label: 'Masuk Sekarang',
                                  ikon: Icons.arrow_forward_rounded,
                                  sedangMemuat: _sedangMemuat,
                                  onTap: _masukDenganEmailPassword,
                                ),
                                const SizedBox(height: 18),

                                // Pembatas Halus
                                Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: Colors.grey.shade200,
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'atau masuk lebih cepat',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: Colors.grey.shade200,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Tombol Biometrik Bergaya Aplikasi Fintech
                                Material(
                                  color: const Color(0xFFF0FDFA),
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: _masukDenganBiometrik,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFF99F6E4),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: WarnaAuth.fokusTeal
                                                  .withValues(alpha: 0.14),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.fingerprint_rounded,
                                              size: 22,
                                              color: WarnaAuth.fokusTeal,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          const Expanded(
                                            child: Text(
                                              'Masuk Cepat dengan Sidik Jari',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: WarnaAuth.heroTengah,
                                              ),
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: WarnaAuth.fokusTeal,
                                            size: 20,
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
                        const SizedBox(height: 14),

                        // Kartu Akses Cepat Akun Demo (Rapi & Terintegrasi)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE6EEF0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.bolt_rounded,
                                    size: 15,
                                    color: Colors.amber.shade700,
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'AKSES CEPAT AKUN DEMO',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.7,
                                      color: WarnaAuth.teksSekunder,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _bangunKartuPeranDemo(
                                    judul: 'Akun Pemesan',
                                    subjudul: 'Titip belanja LN',
                                    ikon: Icons.shopping_bag_rounded,
                                    warnaUtama: WarnaAuth.fokusTeal,
                                    warnaLatar: const Color(0xFFF0FDFA),
                                    terpilih: pilihPemesan,
                                    onTap: () => _isiAkunDemo(
                                      email: 'pemesan@jastipgo.com',
                                      labelPeran: 'Akun Pemesan',
                                      warnaSnack: WarnaAuth.heroTengah,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _bangunKartuPeranDemo(
                                    judul: 'Akun Traveler',
                                    subjudul: 'Kelola titipan',
                                    ikon: Icons.flight_takeoff_rounded,
                                    warnaUtama: Colors.indigo.shade700,
                                    warnaLatar: const Color(0xFFEEF2FF),
                                    terpilih: pilihTraveler,
                                    onTap: () => _isiAkunDemo(
                                      email: 'traveler.dimas@jastipgo.com',
                                      labelPeran: 'Akun Traveler',
                                      warnaSnack: Colors.indigo.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Tautan ke Halaman Daftar
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: WarnaAuth.teksSekunder,
                              ),
                            ),
                            GestureDetector(
                              onTap: () async {
                                final String? emailTerdaftar =
                                    await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const HalamanDaftar(),
                                  ),
                                );
                                if (emailTerdaftar != null &&
                                    emailTerdaftar.isNotEmpty) {
                                  setState(() {
                                    _emailController.text = emailTerdaftar;
                                    _passwordController.clear();
                                  });
                                }
                              },
                              child: const Text(
                                'Daftar Sekarang',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: WarnaAuth.fokusTeal,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.lock_rounded,
                              size: 12,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                'Dilindungi Rekber Escrow & Enkripsi SHA-256',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500,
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
            ),
          ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
