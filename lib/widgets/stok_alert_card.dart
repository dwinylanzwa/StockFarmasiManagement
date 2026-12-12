import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/batch.dart';
import '../navigation/route_paths.dart';
import '../providers/current_user_provider.dart';
import '../providers/stok_provider.dart';

/// Ringkasan kondisi stok apotek: batch kedaluwarsa, segera kedaluwarsa,
/// dan obat yang menipis atau habis.
class StokAlertCard extends ConsumerWidget {
  const StokAlertCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apotekId = ref.watch(currentUserProvider.select((u) => u?.apotekId));
    if (apotekId == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final stokAsync = ref.watch(myStokProvider);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go(RoutePaths.apotekerStok),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: stokAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => const Text('Gagal memuat pantauan stok.'),
            data: (stokMap) {
              final now = DateTime.now();
              var expired = 0;
              var segera = 0;
              var menipis = 0;
              for (final stok in stokMap.values) {
                expired += stok.batchExpired(now).length;
                segera += stok.batchSegera(now).length;
                if (stok.tersedia(now) < StokConfig.batasMenipis) menipis++;
              }

              final aman = expired + segera + menipis == 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pantauan stok', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (aman)
                    const Text('Semua stok dalam kondisi aman.')
                  else ...[
                    _AlertRow(
                      icon: Icons.error_outline,
                      color: theme.colorScheme.error,
                      text: '$expired batch kedaluwarsa',
                    ),
                    _AlertRow(
                      icon: Icons.schedule,
                      color: theme.colorScheme.tertiary,
                      text: '$segera batch segera kedaluwarsa '
                          '(≤ ${StokConfig.segeraHari} hari)',
                    ),
                    _AlertRow(
                      icon: Icons.trending_down,
                      color: theme.colorScheme.tertiary,
                      text: '$menipis obat menipis atau habis',
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}