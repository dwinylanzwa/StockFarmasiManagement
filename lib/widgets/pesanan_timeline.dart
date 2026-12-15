import 'package:flutter/material.dart';

import '../models/pesanan.dart';
import '../utils/pesanan_langkah.dart';

enum _Keadaan { lewat, sekarang, nanti, batal }

/// Garis waktu langkah status pesanan.
class PesananTimeline extends StatelessWidget {
  const PesananTimeline({required this.pesanan, super.key});

  final Pesanan pesanan;

  @override
  Widget build(BuildContext context) {
    final langkah = PesananLangkah.untuk(pesanan);
    final aktif = PesananLangkah.indeks(pesanan);
    final batal = pesanan.status == StatusPesanan.dibatalkan;
    final tuntas = pesanan.status == StatusPesanan.selesai;

    _Keadaan keadaan(int i) {
      if (batal) return _Keadaan.nanti;
      if (tuntas || i < aktif) return _Keadaan.lewat;
      return i == aktif ? _Keadaan.sekarang : _Keadaan.nanti;
    }

    return Column(
      children: [
        for (var i = 0; i < langkah.length; i++)
          _Baris(
            label: langkah[i].label,
            keadaan: keadaan(i),
            terakhir: i == langkah.length - 1 && !batal,
          ),
        if (batal)
          const _Baris(label: 'Dibatalkan', keadaan: _Keadaan.batal, terakhir: true),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.label,
    required this.keadaan,
    required this.terakhir,
  });

  final String label;
  final _Keadaan keadaan;
  final bool terakhir;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (ikon, warna) = switch (keadaan) {
      _Keadaan.lewat => (Icons.check_circle, scheme.primary),
      _Keadaan.sekarang => (Icons.radio_button_checked, scheme.primary),
      _Keadaan.nanti => (Icons.radio_button_unchecked, scheme.outline),
      _Keadaan.batal => (Icons.cancel, scheme.error),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Icon(ikon, size: 22, color: warna),
                if (!terakhir)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: warna.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: terakhir ? 0 : 20, top: 2),
              child: Text(
                label,
                style: TextStyle(
                  color: keadaan == _Keadaan.nanti ? scheme.outline : null,
                  fontWeight:
                      keadaan == _Keadaan.sekarang ? FontWeight.w700 : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}