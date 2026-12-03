import 'package:flutter/material.dart';
import '../layanan/layanan_sensor.dart';
import '../layanan/layanan_api.dart';
import '../layanan/layanan_basisdata_lokal.dart';
import '../layanan/layanan_notifikasi.dart';
import '../layanan/layanan_otentikasi.dart';
import '../model/model_barang_jastip.dart';
import '../widget/kartu_barang.dart';
import 'halaman_detail_barang.dart';

/// Halaman Sensor Suara: Pencarian Produk Jastip Berbasis Mikrofon (Voice Search)
/// Menggantikan sensor giroskop sesuai instruksi TODO_PERBAIKAN_FITUR Poin 3
class HalamanPencarianSuara extends StatefulWidget {
  final String? kataKunciAwal;

  const HalamanPencarianSuara({super.key, this.kataKunciAwal});

  @override
  State<HalamanPencarianSuara> createState() => _HalamanPencarianSuaraState();
}

class _HalamanPencarianSuaraState extends State<HalamanPencarianSuara>
    with SingleTickerProviderStateMixin {
  late AnimationController _animasiPulse;
  bool _sedangMerekam = false;
  String _teksUcapan = '';
  String _statusMikrofon = 'Ketuk ikon mikrofon untuk mulai berbicara...';
  List<ModelBarangJastip> _semuaBarang = [];
  List<ModelBarangJastip> _hasilPencarian = [];
  bool _memuatBarang = true;
  String _peranAktif = 'PEMESAN';
  final TextEditingController _editController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animasiPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    if (widget.kataKunciAwal != null && widget.kataKunciAwal!.isNotEmpty) {
      _teksUcapan = widget.kataKunciAwal!;
      _editController.text = _teksUcapan;
    }

    _muatDaftarBarang();

    if (widget.kataKunciAwal == null || widget.kataKunciAwal!.isEmpty) {
      // Inisialisasi dan otomatis mulai mendengarkan
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mulaiMendengarkanSuara();
      });
    }
  }

  @override
  void dispose() {
    LayananSensorSuara.berhenti();
    _animasiPulse.dispose();
    _editController.dispose();
    super.dispose();
  }

  List<ModelBarangJastip> _hitungHasil(String kataKunci) {
    if (kataKunci.trim().isEmpty || _semuaBarang.isEmpty) {
      return [];
    }
    return LayananApi.cariBarangCerdas(_semuaBarang, kataKunci);
  }

  Future<void> _muatDaftarBarang() async {
    // 1. Muat katalog lokal seketika (tanpa menunggu timeout jaringan)
    try {
      final lokal = LayananBasisDataLokal.ambilSemuaKatalog();
      final daftarInstan = lokal.isNotEmpty
          ? LayananApi.selaraskanFotoDenganSeed(lokal)
          : LayananApi.buatKatalogAwalDatabase();
      if (mounted) {
        setState(() {
          _semuaBarang = daftarInstan;
          _memuatBarang = false;
          if (_teksUcapan.isNotEmpty) {
            _hasilPencarian = _hitungHasil(_teksUcapan);
          }
        });
      }
    } catch (_) {
      final cadangan = LayananApi.buatKatalogAwalDatabase();
      if (mounted) {
        setState(() {
          _semuaBarang = cadangan;
          _memuatBarang = false;
          if (_teksUcapan.isNotEmpty) {
            _hasilPencarian = _hitungHasil(_teksUcapan);
          }
        });
      }
    }

    // 2. Perbarui peran & sinkronkan katalog online di latar belakang
    try {
      final peran = await LayananOtentikasi.ambilPeranAktif();
      final barang = await LayananApi.ambilSemuaBarang();
      if (mounted) {
        setState(() {
          _peranAktif = peran;
          if (barang.isNotEmpty) {
            _semuaBarang = barang;
          }
          _memuatBarang = false;
          if (_teksUcapan.isNotEmpty) {
            _hasilPencarian = _hitungHasil(_teksUcapan);
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _memuatBarang = false);
    }
  }

  Future<void> _mulaiMendengarkanSuara() async {
    setState(() {
      _sedangMerekam = true;
      _statusMikrofon = '🔴 Mendengarkan suara Anda... Silakan berbicara.';
    });

    await LayananSensorSuara.mulaiMendengarkan(
      bahasa: 'id_ID',
      saatMendengar: (hasilTeks, finalResult) {
        if (!mounted) return;
        setState(() {
          if (hasilTeks.trim().isNotEmpty) {
            _teksUcapan = hasilTeks;
            _editController.value = TextEditingValue(
              text: hasilTeks,
              selection: TextSelection.collapsed(offset: hasilTeks.length),
            );
            _hasilPencarian = _hitungHasil(hasilTeks);
          }
          if (finalResult) {
            _sedangMerekam = false;
            _statusMikrofon = _teksUcapan.isNotEmpty
                ? 'Pencarian suara selesai: "$_teksUcapan"'
                : 'Tidak ada suara terdeteksi. Ketuk mic untuk bicara lagi.';
          }
        });
      },
      saatStatusBerubah: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() {
            _sedangMerekam = false;
            _statusMikrofon = _teksUcapan.isNotEmpty
                ? 'Hasil pencarian suara: "$_teksUcapan"'
                : 'Mikrofon berhenti. Ketuk ikon mikrofon untuk bicara lagi.';
          });
        }
      },
      saatError: (pesanError) {
        if (!mounted) return;
        setState(() {
          _sedangMerekam = false;
          _statusMikrofon = pesanError;
        });
      },
    );
  }

  Future<void> _hentikanMendengarkanSuara() async {
    await LayananSensorSuara.berhenti();
    if (mounted) {
      setState(() {
        _sedangMerekam = false;
        _statusMikrofon = _teksUcapan.isNotEmpty
            ? 'Pencarian suara selesai untuk "$_teksUcapan"'
            : 'Mikrofon dijeda. Ketuk tombol mic untuk mencoba lagi.';
      });
    }
  }

  void _terapkanContohSuara(String teks) {
    LayananSensorSuara.berhenti();
    setState(() {
      _teksUcapan = teks;
      _editController.value = TextEditingValue(
        text: teks,
        selection: TextSelection.collapsed(offset: teks.length),
      );
      _statusMikrofon = 'Input suara simulasi: "$teks"';
      _sedangMerekam = false;
      _hasilPencarian = _hitungHasil(teks);
    });

    LayananNotifikasi.kirimNotifikasi(
      context,
      judul: 'Pencarian Suara Aktif 🎙️',
      pesan: 'Mencari produk dengan kata kunci ucapan: "$teks"',
      ikon: Icons.mic_rounded,
      warna: Colors.teal.shade800,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Pencarian Suara (Voice Search)'),
        backgroundColor: Colors.teal.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header Visual Mikrofon & Gelombang Suara Sensor
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade900, Colors.teal.shade700],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.teal.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Tombol Animasi Mikrofon Nyata
                GestureDetector(
                  onTap: () {
                    if (_sedangMerekam) {
                      _hentikanMendengarkanSuara();
                    } else {
                      _mulaiMendengarkanSuara();
                    }
                  },
                  child: AnimatedBuilder(
                    animation: _animasiPulse,
                    builder: (context, child) {
                      return Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: _sedangMerekam ? Colors.red.shade600 : Colors.teal.shade600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: (_sedangMerekam ? Colors.red : Colors.teal.shade300)
                                  .withValues(alpha: 0.35 + (_sedangMerekam ? _animasiPulse.value * 0.45 : 0)),
                              blurRadius: 16 + (_sedangMerekam ? _animasiPulse.value * 14 : 0),
                              spreadRadius: 2 + (_sedangMerekam ? _animasiPulse.value * 8 : 0),
                            ),
                          ],
                        ),
                        child: Icon(
                          _sedangMerekam ? Icons.mic_rounded : Icons.mic_none_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Status Suara Mikrofon
                Text(
                  _statusMikrofon,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),

                // Kotak Teks Transkripsi Ucapan Live (Dapat Diedit Manual Jika Salah Tangkap)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white30),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.record_voice_over_rounded, color: Colors.amberAccent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _editController,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          cursorColor: Colors.amberAccent,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(vertical: 6),
                            border: InputBorder.none,
                            hintText: 'Ucapkan atau ketik: "Tokyo Banana", "Naruto", "Gundam"...',
                            hintStyle: TextStyle(
                              color: Colors.white70,
                              fontStyle: FontStyle.italic,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _teksUcapan = val;
                              _hasilPencarian = _hitungHasil(val);
                              if (val.trim().isEmpty) {
                                _statusMikrofon = 'Ketuk mikrofon untuk mulai berbicara kembali.';
                              }
                            });
                          },
                        ),
                      ),
                      if (_teksUcapan.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white70, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () {
                            setState(() {
                              _teksUcapan = '';
                              _editController.clear();
                              _hasilPencarian = [];
                              _statusMikrofon = 'Ketuk mikrofon untuk mulai berbicara kembali.';
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Saran Kata Kunci Suara Cepat (Quick Voice Chips)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '🗣️ Coba Ucapkan Cepat:',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    Text(
                      'Sensor Mic Suara',
                      style: TextStyle(fontSize: 10, color: Colors.teal.shade800, fontWeight: FontWeight.bold),
                    ),
                  ],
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
                          onPressed: () => _terapkanContohSuara(contoh),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),

          // Hasil Pencarian Katalog Berdasarkan Suara
          Expanded(
            child: _memuatBarang
                ? const Center(child: CircularProgressIndicator())
                : _teksUcapan.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mic_none_rounded, size: 64, color: Colors.teal.shade200),
                            const SizedBox(height: 12),
                            const Text(
                              'Pencarian Katalog dengan Suara',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Gunakan mikrofon atau klik salah satu chip kata kunci di atas.',
                              style: TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                          ],
                        ),
                      )
                    : _hasilPencarian.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off_rounded, size: 54, color: Colors.grey.shade400),
                                const SizedBox(height: 10),
                                Text(
                                  'Tidak ada produk dengan kata "$_teksUcapan"',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Coba ucapkan nama oleh-oleh atau produk lain.',
                                  style: TextStyle(fontSize: 11, color: Colors.black45),
                                ),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                                child: Text(
                                  'Ditemukan ${_hasilPencarian.length} produk untuk "${_teksUcapan.trim()}"',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade900,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: _hasilPencarian.length,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    mainAxisExtent: 292,
                                  ),
                                  itemBuilder: (context, index) {
                                    final barang = _hasilPencarian[index];
                                    return KartuBarang(
                                      barang: barang,
                                      bisaTitip: _peranAktif != 'TRAVELER',
                                      saatDitekan: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => HalamanDetailBarang(barang: barang),
                                          ),
                                        );
                                      },
                                      saatTombolTitip: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => HalamanDetailBarang(barang: barang),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
          ),
        ],
      ),
    );
  }
}
