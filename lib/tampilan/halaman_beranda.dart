import 'package:flutter/material.dart';
import '../model/model_barang_jastip.dart';
import '../model/model_keranjang.dart';
import '../layanan/layanan_api.dart';
import '../layanan/layanan_basisdata_lokal.dart';
import '../layanan/layanan_konversi.dart';
import '../layanan/layanan_notifikasi.dart';
import '../layanan/layanan_otentikasi.dart';
import '../layanan/layanan_sensor.dart';
import '../widget/kartu_barang.dart';
import '../widget/komponen_auth.dart';
import 'halaman_checkout.dart';
import 'halaman_detail_barang.dart';

// Halaman Beranda: Katalog Jastip, Filter Negara Singgah, dan Pencarian Live
class HalamanBeranda extends StatefulWidget {
  final Function(int)? padaPindahTab;

  const HalamanBeranda({super.key, this.padaPindahTab});

  @override
  State<HalamanBeranda> createState() => _HalamanBerandaState();
}

class _HalamanBerandaState extends State<HalamanBeranda> {
  final TextEditingController _pencarianController = TextEditingController();
  String _negaraDipilih = 'Semua';
  String _kategoriDipilih = 'Semua';
  String _urutanHarga = 'Normal';
  List<ModelBarangJastip> _daftarBarang = [];
  bool _sedangMemuat = true;
  String? _pesanError;
  String _peranAktif = 'PEMESAN';
  String _destinasiTraveler = 'Jepang';

  final List<String> _daftarKategori = [
    'Semua',
    'Kuliner',
    'Skincare',
    'Fashion',
    'Hobi & Anime',
  ];

  @override
  void initState() {
    super.initState();
    _muatDataBarang();
  }

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  void _bukaDialogPencarianSuara() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ModalPencarianSuara(
        onKataKunciDidapat: (kataKunci) {
          setState(() {
            _pencarianController.text = kataKunci;
          });
          _muatDataBarang();
          LayananNotifikasi.kirimNotifikasi(
            context,
            judul: 'Pencarian Suara 🎙️',
            pesan: 'Mencari produk dengan kata kunci: "$kataKunci"',
            ikon: Icons.mic_rounded,
            warna: Colors.teal.shade800,
          );
        },
      ),
    );
  }

  Future<void> _muatDataBarang() async {
    setState(() {
      _sedangMemuat = true;
      _pesanError = null;
    });
    try {
      final hasil = await LayananApi.filterBarang(
        negara: _negaraDipilih,
        kategori: _kategoriDipilih,
        kataKunci: _pencarianController.text,
        urutanHarga: _urutanHarga,
      );
      final peran = await LayananOtentikasi.ambilPeranAktif();
      final destinasi = await LayananOtentikasi.ambilDestinasiAktifTraveler();
      if (!mounted) return;
      setState(() {
        _peranAktif = peran;
        _destinasiTraveler = destinasi;
        _daftarBarang = hasil;
        _sedangMemuat = false;
        _pesanError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMemuat = false;
        _pesanError = 'Gagal memuat katalog: $e';
      });
    }
  }

  // Tambahkan barang langsung ke keranjang Hive dengan validasi rute destinasi (Poin 4)
  Future<void> _tambahBarangKeKeranjang(ModelBarangJastip barang) async {
    final destinasi = await LayananOtentikasi.ambilDestinasiAktifTraveler();
    if (!LayananOtentikasi.apakahNegaraSesuai(barang.negara, destinasi)) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.flight_land_rounded, color: Colors.deepOrange.shade700),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Rute Berbeda', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: Text(
            'Traveler saat ini sedang aktif bertugas pada rute perjalanan $destinasi.\n\nAnda hanya dapat menitip barang yang berasal dari $destinasi untuk rute perjalanan ini.',
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      return;
    }

    final itemKeranjang = ModelKeranjang(
      idBarang: barang.id,
      namaBarang: barang.namaBarang,
      negara: barang.negara,
      kodeMataUang: barang.kodeMataUang,
      hargaAsli: barang.hargaAsli,
      hargaIdr: barang.estimasiHargaIdr,
      jumlah: 1,
      fotoUrl: barang.fotoUrl,
    );

    await LayananBasisDataLokal.tambahKeKeranjang(itemKeranjang);

    if (!mounted) return;

    LayananNotifikasi.kirimNotifikasi(
      context,
      judul: 'Ditambahkan ke Keranjang',
      pesan: '${barang.namaBarang} berhasil masuk ke daftar belanja lokal Anda.',
      ikon: Icons.shopping_bag_outlined,
      warna: Colors.teal,
    );
  }

  Map<String, String> _infoRuteDestinasiAktif() {
    final dest = _destinasiTraveler.toLowerCase();
    for (final neg in LayananApi.daftarNegaraSinggah) {
      if (neg['kode'] == 'ALL') continue;
      final nama = (neg['nama'] ?? '').toLowerCase();
      if (dest.contains(nama) ||
          nama.contains(dest) ||
          (dest.contains('korea') && nama.contains('korea')) ||
          ((dest.contains('london') || dest.contains('uk') || dest.contains('inggris')) &&
              nama.contains('london')) ||
          (dest.contains('singap') && nama.contains('singap')) ||
          (dest.contains('china') && nama.contains('china')) ||
          (dest.contains('jepang') && nama.contains('jepang'))) {
        return neg;
      }
    }
    return const {'nama': 'Jepang', 'bendera': '🇯🇵', 'kode': 'JP', 'mataUang': 'JPY'};
  }

  void _bukaModalRequestCustom() {
    final infoRute = _infoRuteDestinasiAktif();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ModalRequestCustomJastip(
        negaraAktif: infoRute['nama'] ?? 'Jepang',
        benderaNegara: infoRute['bendera'] ?? '🇯🇵',
        kodeMataUang: infoRute['mataUang'] ?? 'JPY',
        onTambahKeranjang: (itemCustom) async {
          await LayananBasisDataLokal.tambahKeKeranjang(itemCustom);
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('${itemCustom.namaBarang} masuk ke Keranjang!'),
                backgroundColor: const Color(0xFF0A5C5B),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                action: widget.padaPindahTab != null
                    ? SnackBarAction(
                        label: 'Keranjang',
                        textColor: Colors.amber.shade300,
                        onPressed: () => widget.padaPindahTab!(1),
                      )
                    : null,
              ),
            );
        },
        onLangsungCheckout: (itemCustom) {
          if (!mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HalamanCheckout(daftarItem: [itemCustom]),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool adalahTraveler = _peranAktif == 'TRAVELER';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F7F8),
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: const Icon(
                Icons.flight_takeoff_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'JastipGo',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  adalahTraveler
                      ? 'Mode Traveler • $_destinasiTraveler'
                      : 'Global & Domestic Jastip',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.white.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        backgroundColor:
            adalahTraveler ? const Color(0xFF1E1B4B) : const Color(0xFF042F33),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!adalahTraveler)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Material(
                color: Colors.white.withValues(alpha: 0.15),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Keranjang',
                  icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                  onPressed: () {
                    if (widget.padaPindahTab != null) {
                      widget.padaPindahTab!(1); // Pindah ke tab keranjang
                    }
                  },
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade400,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '✈️ $_destinasiTraveler',
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _muatDataBarang,
        color: adalahTraveler ? Colors.indigo : const Color(0xFF0F766E),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Banner Utama Atmosferik Senada dengan Halaman Login & Splash
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: adalahTraveler
                          ? const [
                              Color(0xFF1E1B4B),
                              Color(0xFF3730A3),
                              Color(0xFF4F46E5),
                            ]
                          : const [
                              Color(0xFF042F33),
                              Color(0xFF0A5C5B),
                              Color(0xFF128C82),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (adalahTraveler
                                ? const Color(0xFF312E81)
                                : const Color(0xFF042F33))
                            .withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Ornamen lingkaran dekoratif kanan atas
                      Positioned(
                        top: -36,
                        right: -28,
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.07),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -24,
                        right: 42,
                        child: Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                    ),
                                  ),
                                  child: Text(
                                    adalahTraveler
                                        ? '✈️ MODE TRAVELER AKTIF'
                                        : '✈️ OPEN PO AKTIF',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBBF24),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '📍 Rute: $_destinasiTraveler',
                                    style: const TextStyle(
                                      color: Color(0xFF1E293B),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              adalahTraveler
                                  ? 'Kelola Titipan & Riset Barang'
                                  : 'Titip Barang Impian Dari Luar Negeri',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              adalahTraveler
                                  ? 'Rute tugas aktif: $_destinasiTraveler. Anda dapat mengubah destinasi di menu Profil.'
                                  : 'Traveler aktif melayani rute $_destinasiTraveler dengan jaminan 100% produk original.',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.84),
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Strip Kepercayaan Ringkas
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '🛡️ Rekber Escrow   •   ✨ 100% Original   •   📦 ${_daftarBarang.length} Produk',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Kotak Pencarian Live Modern + Tombol Voice Search Menonjol
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2ECEF)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF042F33).withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _pencarianController,
                  onChanged: (val) => _muatDataBarang(),
                  decoration: InputDecoration(
                    hintText: 'Cari oleh-oleh, skincare, anime, atau toko...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade400,
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(left: 12, right: 6),
                      child: Icon(
                        Icons.search_rounded,
                        color: Color(0xFF0F766E),
                        size: 22,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 42),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_pencarianController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _pencarianController.clear();
                              _muatDataBarang();
                            },
                          ),
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Material(
                            color: const Color(0xFFE6F4F3),
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: _bukaDialogPencarianSuara,
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.mic_rounded,
                                  color: Color(0xFF0F766E),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (!adalahTraveler) ...[
                const SizedBox(height: 12),
                // Kartu Aksi Cepat Request Barang Custom (Titip di Luar Katalog)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFCDE5E3)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF042F33).withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4F3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add_shopping_cart_rounded,
                          color: Color(0xFF0A5C5B),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Barang tidak ada di katalog?',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Titip barang custom khusus rute $_destinasiTraveler',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: const Color(0xFF0A5C5B),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _bukaModalRequestCustom,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_rounded, color: Colors.white, size: 15),
                                SizedBox(width: 3),
                                Text(
                                  'Titip Custom',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Pilihan Negara Singgah (Filter Pill Modern)
              const Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 16,
                    color: Color(0xFF0F766E),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Negara Singgah',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: LayananApi.daftarNegaraSinggah.map((neg) {
                    final bool aktif = _negaraDipilih == neg['nama'];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _negaraDipilih = neg['nama']!;
                          });
                          _muatDataBarang();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8.5,
                          ),
                          decoration: BoxDecoration(
                            gradient: aktif
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF0A5C5B),
                                      Color(0xFF14968B),
                                    ],
                                  )
                                : null,
                            color: aktif ? null : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: aktif
                                  ? Colors.transparent
                                  : const Color(0xFFDCE6E9),
                            ),
                            boxShadow: aktif
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF0F766E)
                                          .withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            '${neg['bendera']} ${neg['nama']}',
                            style: TextStyle(
                              color: aktif
                                  ? Colors.white
                                  : const Color(0xFF334155),
                              fontWeight:
                                  aktif ? FontWeight.w800 : FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Pilihan Kategori & Filter Urutan dalam Pill Rapi
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDCE6E9)),
                      ),
                      child: DropdownButton<String>(
                        value: _kategoriDipilih,
                        isExpanded: true,
                        underline: const SizedBox(),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 19,
                          color: Color(0xFF0F766E),
                        ),
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        items: _daftarKategori.map((k) {
                          return DropdownMenuItem(
                            value: k,
                            child: Text(
                              k == 'Semua' ? 'Kategori: Semua' : k,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _kategoriDipilih = val);
                            _muatDataBarang();
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDCE6E9)),
                      ),
                      child: DropdownButton<String>(
                        value: _urutanHarga,
                        isExpanded: true,
                        underline: const SizedBox(),
                        icon: const Icon(
                          Icons.sort_rounded,
                          size: 18,
                          color: Color(0xFF0F766E),
                        ),
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        items:
                            ['Normal', 'Termurah', 'Termahal', 'Populer'].map((u) {
                          return DropdownMenuItem(
                            value: u,
                            child: Text(
                              'Urut: $u',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _urutanHarga = val);
                            _muatDataBarang();
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Header Seksi Katalog
              if (!_sedangMemuat && _pesanError == null && _daftarBarang.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Katalog Pilihan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4F3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_daftarBarang.length} produk',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0A5C5B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Daftar Barang (Grid 2 Kolom dengan State Loading, Error, dan Data Kosong)
              _sedangMemuat
                  ? Container(
                      padding: const EdgeInsets.all(40),
                      alignment: Alignment.center,
                      child: Column(
                        children: [
                          const CircularProgressIndicator(
                            color: Color(0xFF0F766E),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Memuat katalog produk jastip...',
                            style: TextStyle(
                              color: Colors.teal.shade800,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _pesanError != null
                      ? Container(
                          padding: const EdgeInsets.all(32),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              Icon(Icons.cloud_off_rounded, size: 56, color: Colors.red.shade400),
                              const SizedBox(height: 12),
                              Text(
                                'Gagal Memuat Produk',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _pesanError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _muatDataBarang,
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Coba Lagi'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0A5C5B),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : _daftarBarang.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(40),
                              alignment: Alignment.center,
                              child: Column(
                                children: [
                                  Icon(Icons.search_off_rounded, size: 64, color: Colors.grey.shade400),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Tidak ada barang ditemukan.',
                                    style: TextStyle(color: Colors.black54, fontSize: 14),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Coba ganti kata kunci atau pilih negara singgah lain.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.black38, fontSize: 12),
                                  ),
                                ],
                              ),
                            )
                          : GridView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: _daftarBarang.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                mainAxisExtent: 292,
                              ),
                              itemBuilder: (context, index) {
                                final barang = _daftarBarang[index];
                                return KartuBarang(
                                  barang: barang,
                                  bisaTitip: !adalahTraveler,
                                  saatDitekan: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => HalamanDetailBarang(barang: barang),
                                      ),
                                    );
                                  },
                                  saatTombolTitip: () => _tambahBarangKeKeranjang(barang),
                                );
                              },
                            ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal Bottom Sheet Sensor Suara untuk Pencarian Cepat di Beranda
class _ModalPencarianSuara extends StatefulWidget {
  final Function(String kataKunci) onKataKunciDidapat;

  const _ModalPencarianSuara({required this.onKataKunciDidapat});

  @override
  State<_ModalPencarianSuara> createState() => _ModalPencarianSuaraState();
}

class _ModalPencarianSuaraState extends State<_ModalPencarianSuara>
    with SingleTickerProviderStateMixin {
  late AnimationController _animasiPulse;
  bool _sedangMendengarkan = false;
  String _teksUcapan = '';
  String _status = 'Mengaktifkan sensor mikrofon...';

  @override
  void initState() {
    super.initState();
    _animasiPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mulaiDengar();
    });
  }

  @override
  void dispose() {
    LayananSensorSuara.berhenti();
    _animasiPulse.dispose();
    super.dispose();
  }

  Future<void> _mulaiDengar() async {
    setState(() {
      _sedangMendengarkan = true;
      _status = '🔴 Mendengarkan suara Anda... Silakan berbicara.';
    });

    await LayananSensorSuara.mulaiMendengarkan(
      bahasa: 'id_ID',
      saatMendengar: (hasilTeks, finalResult) {
        if (!mounted) return;
        setState(() {
          if (hasilTeks.trim().isNotEmpty) {
            _teksUcapan = hasilTeks;
          }
          if (finalResult) {
            _sedangMendengarkan = false;
            _status = _teksUcapan.isNotEmpty
                ? 'Berhasil mengenali: "$_teksUcapan"'
                : 'Suara belum terdeteksi. Ketuk mikrofon untuk coba lagi.';
          }
        });
        if (finalResult && _teksUcapan.trim().isNotEmpty) {
          final kataCari = _teksUcapan;
          Future.delayed(const Duration(milliseconds: 400), () {
            if (mounted) {
              Navigator.pop(context);
              widget.onKataKunciDidapat(kataCari);
            }
          });
        }
      },
      saatStatusBerubah: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _sedangMendengarkan = false;
            if (_teksUcapan.trim().isEmpty) {
              _status = 'Mikrofon berhenti. Ketuk mikrofon untuk bicara lagi.';
            }
          });
        }
      },
      saatError: (err) {
        if (!mounted) return;
        setState(() {
          _sedangMendengarkan = false;
          _status = err;
        });
      },
    );
  }

  void _pilihContoh(String contoh) {
    LayananSensorSuara.berhenti();
    Navigator.pop(context);
    widget.onKataKunciDidapat(contoh);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.mic_rounded, color: Colors.teal.shade800, size: 22),
                  const SizedBox(width: 8),
                  const Text(
                    'Pencarian Suara (Voice Search)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tombol Mic Berdenyut
          GestureDetector(
            onTap: () {
              if (_sedangMendengarkan) {
                LayananSensorSuara.berhenti();
                setState(() {
                  _sedangMendengarkan = false;
                  _status = 'Mikrofon dijeda. Ketuk untuk mengulang.';
                });
              } else {
                _mulaiDengar();
              }
            },
            child: AnimatedBuilder(
              animation: _animasiPulse,
              builder: (context, child) {
                return Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: _sedangMendengarkan ? Colors.teal.shade700 : Colors.teal.shade800,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.teal.withValues(
                          alpha: 0.25 + (_sedangMendengarkan ? _animasiPulse.value * 0.45 : 0),
                        ),
                        blurRadius: 16 + (_sedangMendengarkan ? _animasiPulse.value * 12 : 0),
                        spreadRadius: 2 + (_sedangMendengarkan ? _animasiPulse.value * 6 : 0),
                      ),
                    ],
                  ),
                  child: Icon(
                    _sedangMendengarkan ? Icons.mic_rounded : Icons.mic_none_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          Text(
            _status,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _sedangMendengarkan ? Colors.teal.shade900 : Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),

          // Teks Hasil Live Transkrip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.teal.shade100),
            ),
            child: Text(
              _teksUcapan.isNotEmpty
                  ? '"$_teksUcapan"'
                  : 'Katakan nama produk (contoh: Tokyo Banana, Gundam, Matcha)...',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                fontStyle: _teksUcapan.isNotEmpty ? FontStyle.normal : FontStyle.italic,
                color: _teksUcapan.isNotEmpty ? Colors.teal.shade900 : Colors.black45,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 14),

          // Quick Chips
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Atau pilih contoh suara:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54),
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: LayananSensorSuara.daftarContohSuara.map((contoh) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    avatar: const Icon(Icons.mic, size: 14, color: Colors.teal),
                    backgroundColor: const Color(0xFFF0FDF4),
                    side: BorderSide(color: Colors.teal.shade200),
                    label: Text(
                      contoh,
                      style: TextStyle(fontSize: 11, color: Colors.teal.shade900, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () => _pilihContoh(contoh),
                  ),
                );
              }).toList(),
            ),
          ),

          if (_teksUcapan.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade800,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  LayananSensorSuara.berhenti();
                  Navigator.pop(context);
                  widget.onKataKunciDidapat(_teksUcapan);
                },
                icon: const Icon(Icons.search, size: 18),
                label: Text('Cari "$_teksUcapan" Sekarang'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Modal Bottom Sheet Request Barang Custom (Titip Barang di Luar 50 Katalog)
class ModalRequestCustomJastip extends StatefulWidget {
  final String negaraAktif;
  final String benderaNegara;
  final String kodeMataUang;
  final Future<void> Function(ModelKeranjang itemCustom) onTambahKeranjang;
  final void Function(ModelKeranjang itemCustom) onLangsungCheckout;

  const ModalRequestCustomJastip({
    super.key,
    required this.negaraAktif,
    required this.benderaNegara,
    required this.kodeMataUang,
    required this.onTambahKeranjang,
    required this.onLangsungCheckout,
  });

  @override
  State<ModalRequestCustomJastip> createState() =>
      _ModalRequestCustomJastipState();
}

class _ModalRequestCustomJastipState extends State<ModalRequestCustomJastip> {
  final _formKunci = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _tokoController = TextEditingController();
  final TextEditingController _hargaController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();
  int _jumlah = 1;
  bool _sedangMenyimpan = false;

  @override
  void dispose() {
    _namaController.dispose();
    _tokoController.dispose();
    _hargaController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  double get _hargaAsli {
    final bersih = _hargaController.text.trim().replaceAll(',', '.');
    return double.tryParse(bersih) ?? 0.0;
  }

  int get _estimasiSatuanIdr =>
      _hargaAsli > 0
          ? LayananKonversi.konversiKeRupiah(_hargaAsli, widget.kodeMataUang)
          : 0;

  int get _estimasiTotalIdr => _estimasiSatuanIdr * _jumlah;

  ModelKeranjang? _bangunItemCustom() {
    if (!_formKunci.currentState!.validate()) return null;
    final String nama = _namaController.text.trim();
    final String toko = _tokoController.text.trim();
    final String catatan = _catatanController.text.trim();
    final int idUnik = 900000 + (DateTime.now().millisecondsSinceEpoch % 99999);

    return ModelKeranjang(
      idBarang: idUnik,
      namaBarang: '[Custom] $nama',
      negara: widget.negaraAktif,
      kodeMataUang: widget.kodeMataUang,
      hargaAsli: _hargaAsli,
      hargaIdr: _estimasiSatuanIdr,
      jumlah: _jumlah,
      fotoUrl: '',
      catatanKhusus: catatan.isNotEmpty ? 'Toko: $toko • $catatan' : 'Toko: $toko',
    );
  }

  Future<void> _simpanKeKeranjang() async {
    final item = _bangunItemCustom();
    if (item == null) return;
    setState(() => _sedangMenyimpan = true);
    await widget.onTambahKeranjang(item);
    if (!mounted) return;
    setState(() => _sedangMenyimpan = false);
    Navigator.pop(context);
  }

  void _checkoutSekarang() {
    final item = _bangunItemCustom();
    if (item == null) return;
    Navigator.pop(context);
    widget.onLangsungCheckout(item);
  }

  @override
  Widget build(BuildContext context) {
    final double kursSatuan =
        LayananKonversi.nilaiKursKeRupiah[widget.kodeMataUang] ?? 1.0;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Form(
            key: _formKunci,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header Judul & Badge Rute Aktif
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F4F3),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_box_rounded,
                        color: Color(0xFF0A5C5B),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Request Barang Custom',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'Titip barang di luar 50 katalog resmi',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Pill Rute Aktif & Mata Uang
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF99F6E4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.flight_takeoff_rounded,
                        size: 16,
                        color: Color(0xFF0A5C5B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Rute Aktif: ${widget.benderaNegara} ${widget.negaraAktif} (${widget.kodeMataUang})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0A5C5B),
                          ),
                        ),
                      ),
                      Text(
                        '1 ${widget.kodeMataUang} ≈ ${LayananKonversi.formatRupiah(kursSatuan.round())}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F766E),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Input Nama Barang
                TextFormField(
                  controller: _namaController,
                  textInputAction: TextInputAction.next,
                  decoration: dekorasiInputAuth(
                    label: 'Nama Barang Custom',
                    hint: 'Contoh: KitKat Matcha Donki / Sepatu Limited',
                    ikon: Icons.inventory_2_outlined,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 3) {
                      return 'Nama barang minimal 3 karakter';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Input Nama Toko / Lokasi Beli
                TextFormField(
                  controller: _tokoController,
                  textInputAction: TextInputAction.next,
                  decoration: dekorasiInputAuth(
                    label: 'Nama Toko / Lokasi Pembelian',
                    hint: 'Contoh: Don Quijote Shibuya / Mall terdekat',
                    ikon: Icons.storefront_outlined,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 2) {
                      return 'Nama toko wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Input Harga Asli Mata Uang Negara + Stepper Jumlah
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _hargaController,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() {}),
                        decoration: dekorasiInputAuth(
                          label: 'Harga (${widget.kodeMataUang})',
                          hint: 'Misal: 2500',
                          ikon: Icons.currency_exchange_rounded,
                        ),
                        validator: (val) {
                          final parsed = double.tryParse(
                            (val ?? '').trim().replaceAll(',', '.'),
                          );
                          if (parsed == null || parsed <= 0) {
                            return 'Masukkan harga valid';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: WarnaAuth.isiInput,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: WarnaAuth.garisInput),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _jumlah > 1
                                  ? () => setState(() => _jumlah--)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  Icons.remove_rounded,
                                  size: 18,
                                  color: _jumlah > 1
                                      ? const Color(0xFF0A5C5B)
                                      : Colors.grey.shade400,
                                ),
                              ),
                            ),
                            Text(
                              '$_jumlah',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () => setState(() => _jumlah++),
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 18,
                                  color: Color(0xFF0A5C5B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Catatan Opsional (Ukuran / Warna / Varian)
                TextFormField(
                  controller: _catatanController,
                  textInputAction: TextInputAction.done,
                  decoration: dekorasiInputAuth(
                    label: 'Catatan Varian / Ukuran (Opsional)',
                    hint: 'Contoh: Warna putih ukuran 42, varian original',
                    ikon: Icons.edit_note_rounded,
                  ),
                ),
                const SizedBox(height: 14),

                // Kartu Preview Konversi Otomatis ke Rupiah (LayananKonversi)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF042F33), Color(0xFF0A5C5B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimasi Konversi Rupiah ($_jumlah item)',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              LayananKonversi.formatRupiah(_estimasiTotalIdr),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade400,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '🛡️ Rekber',
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Tombol Aksi: Masuk Keranjang atau Langsung Checkout
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0A5C5B),
                            side: const BorderSide(
                              color: Color(0xFF0F766E),
                              width: 1.4,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _sedangMenyimpan ? null : _simpanKeKeranjang,
                          icon: const Icon(Icons.add_shopping_cart_rounded, size: 17),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Keranjang',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TombolGradienAuth(
                        label: 'Checkout Sekarang',
                        ikon: Icons.arrow_forward_rounded,
                        sedangMemuat: _sedangMenyimpan,
                        onTap: _checkoutSekarang,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
