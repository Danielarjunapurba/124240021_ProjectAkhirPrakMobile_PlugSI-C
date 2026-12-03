import 'package:flutter/material.dart';
import '../model/model_barang_jastip.dart';
import '../layanan/layanan_konversi.dart';
import 'gambar_produk.dart';

// Widget Kartu Barang Jastip Reusable — Gaya E-Commerce Modern Senada Tema Emerald-Teal
class KartuBarang extends StatelessWidget {
  final ModelBarangJastip barang;
  final VoidCallback saatDitekan;
  final VoidCallback saatTombolTitip;
  final bool bisaTitip;

  const KartuBarang({
    super.key,
    required this.barang,
    required this.saatDitekan,
    required this.saatTombolTitip,
    this.bisaTitip = true,
  });

  // Warna badge kategori yang rapi & mudah dibedakan sekilas
  ({Color latar, Color teks}) _warnaKategori(String kategori) {
    final k = kategori.toLowerCase();
    if (k.contains('kuliner')) {
      return (latar: const Color(0xFFFFF7ED), teks: const Color(0xFFC2410C));
    }
    if (k.contains('skincare')) {
      return (latar: const Color(0xFFFDF2F8), teks: const Color(0xFFBE185D));
    }
    if (k.contains('fashion')) {
      return (latar: const Color(0xFFEEF2FF), teks: const Color(0xFF4338CA));
    }
    return (latar: const Color(0xFFF3E8FF), teks: const Color(0xFF7E22CE));
  }

  @override
  Widget build(BuildContext context) {
    final temaKategori = _warnaKategori(barang.kategori);
    final bool populer = barang.jumlahPeminat >= 200;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6EEF0), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF042F33).withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: saatDitekan,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bagian Gambar + Overlay Halus + Lencana Negara, Rating, & Peminat
              SizedBox(
                height: 126,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GambarProduk(
                      sumberGambar: barang.fotoUrl,
                      height: 126,
                      width: double.infinity,
                      ikonCadangan: Icons.shopping_bag_outlined,
                      ukuranIkonCadangan: 38,
                    ),
                    // Scrim bawah lembut agar badge peminat selalu terbaca jelas
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 38,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.42),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Lencana Negara (Kiri Atas)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 96),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF042F33).withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Text(
                          '${barang.benderaNegara} ${barang.negara}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    // Lencana Rating Emas (Kanan Atas)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6.5,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Colors.white,
                              size: 12,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              barang.rating.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Lencana Peminat / Terlaris (Kiri Bawah)
                    Positioned(
                      left: 8,
                      bottom: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: populer
                              ? const Color(0xFFEA580C).withValues(alpha: 0.92)
                              : Colors.black.withValues(alpha: 0.56),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          populer
                              ? '🔥 Terlaris • ${barang.jumlahPeminat}'
                              : '${barang.jumlahPeminat} peminat',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Detail Informasi Barang
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: temaKategori.latar,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    barang.kategori,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: temaKategori.teks,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                barang.kodeMataUang,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            barang.namaBarang,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.0,
                              color: Color(0xFF0F172A),
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            LayananKonversi.formatRupiah(barang.estimasiHargaIdr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF0A5C5B),
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Text(
                            LayananKonversi.formatMataUangAsing(
                              barang.hargaAsli,
                              barang.kodeMataUang,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 10.0,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),

                      // Tombol Aksi Bergradasi
                      Container(
                        width: double.infinity,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: bisaTitip
                                ? const [Color(0xFF0A5C5B), Color(0xFF14968B)]
                                : [
                                    Colors.indigo.shade700,
                                    Colors.indigo.shade500,
                                  ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(11),
                          boxShadow: [
                            BoxShadow(
                              color: (bisaTitip
                                      ? const Color(0xFF0F766E)
                                      : Colors.indigo)
                                  .withValues(alpha: 0.22),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: bisaTitip ? saatTombolTitip : saatDitekan,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  bisaTitip
                                      ? Icons.add_shopping_cart_rounded
                                      : Icons.visibility_outlined,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  bisaTitip ? 'Titip' : 'Detail',
                                  style: const TextStyle(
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
