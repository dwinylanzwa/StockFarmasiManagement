import 'package:flutter/material.dart';

import '../models/batch.dart';
import '../models/stok_obat.dart';

/// Ringkasan stok satu obat: jumlah tersedia dengan warna sesuai kondisi.
class StokChip extends StatelessWidget {
  const StokChip({required this.stok, super.key});

  /// `null` jika obat belum pernah diberi stok.
  final StokObat? stok;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final tersedia = stok?.tersedia(now) ?? 0;
    final adaExpired = stok?.batchExpired(now).isNotEmpty ?? false;

    final (label, background, foreground) = switch (tersedia) {
      0 => ('Kosong', scheme.errorContainer, scheme.onErrorContainer),
      < StokConfig.batasMenipis => (
          'Menipis: $tersedia',
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
        ),
      _ => (
          'Stok: $tersedia',
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (adaExpired)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Tooltip(
              message: 'Ada batch kedaluwarsa',
              child: Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: scheme.error,
              ),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: foreground),
          ),
        ),
      ],
    );
  }
}