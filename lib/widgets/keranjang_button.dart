import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../navigation/route_paths.dart';
import '../providers/keranjang_provider.dart';

/// Ikon keranjang dengan badge jumlah unit di keranjang.
class KeranjangButton extends ConsumerWidget {
  const KeranjangButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumlah = ref.watch(keranjangProvider.select((k) => k.totalJumlah));

    return IconButton(
      tooltip: 'Keranjang',
      onPressed: () => context.go(RoutePaths.penggunaKeranjang),
      icon: Badge(
        isLabelVisible: jumlah > 0,
        label: Text(jumlah > 99 ? '99+' : '$jumlah'),
        child: const Icon(Icons.shopping_cart_outlined),
      ),
    );
  }
}