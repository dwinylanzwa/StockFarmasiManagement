import 'package:flutter/material.dart';

import '../models/pesanan.dart';

/// Lencana berwarna untuk status pesanan.
///
/// `switch` exhaustive: status baru wajib diberi warna di sini.
class StatusPesananChip extends StatelessWidget {
  const StatusPesananChip({required this.status, super.key});

  final StatusPesanan status;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final (latar, teks) = switch (status) {
      StatusPesanan.menungguPembayaran ||
      StatusPesanan.menungguVerifikasiResep =>
        (s.tertiaryContainer, s.onTertiaryContainer),
      StatusPesanan.diproses ||
      StatusPesanan.dikemas =>
        (s.secondaryContainer, s.onSecondaryContainer),
      StatusPesanan.dalamPengiriman => (s.primaryContainer, s.onPrimaryContainer),
      StatusPesanan.selesai => (s.primary, s.onPrimary),
      StatusPesanan.dibatalkan => (s.errorContainer, s.onErrorContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: teks),
      ),
    );
  }
}