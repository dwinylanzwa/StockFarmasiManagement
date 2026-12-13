import 'package:flutter/material.dart';

import '../models/konsultasi_status.dart';

/// Lencana berwarna untuk status konsultasi.
///
/// `switch` exhaustive: status baru wajib diberi warna di sini.
class KonsultasiStatusChip extends StatelessWidget {
  const KonsultasiStatusChip({required this.status, super.key});

  final KonsultasiStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      KonsultasiStatus.menunggu => (
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
        ),
      KonsultasiStatus.diproses => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
      KonsultasiStatus.selesai => (
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: foreground),
      ),
    );
  }
}