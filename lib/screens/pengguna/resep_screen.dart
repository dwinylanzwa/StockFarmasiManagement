import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../errors/pesanan_exception.dart';
import '../../models/resep.dart';
import '../../navigation/route_paths.dart';
import '../../providers/keranjang_provider.dart';
import '../../providers/pesanan_provider.dart';
import '../../providers/resep_draft_provider.dart';
import '../../services/izin_service.dart';

class ResepScreen extends ConsumerStatefulWidget {
  const ResepScreen({super.key});

  @override
  ConsumerState<ResepScreen> createState() => _ResepScreenState();
}

class _ResepScreenState extends ConsumerState<ResepScreen> {
  bool _memeriksa = false;
  String? _error;

    Future<bool> _dialogPenjelasan(IzinJenis jenis) async {
    final alasan = jenis == IzinJenis.kamera
        ? 'HalObat memerlukan akses kamera untuk memotret resep dokter Anda.'
        : 'HalObat memerlukan akses galeri untuk memilih foto resep dokter Anda.';
    final lanjut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Izinkan akses ${jenis.label}?'),
        content: Text(
          '$alasan Foto hanya dipakai untuk pemeriksaan resep pesanan ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    return lanjut ?? false;
  }

  Future<void> _dialogPengaturan(IzinJenis jenis) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Izin ${jenis.label} dimatikan'),
        content: Text(
          'Akses ${jenis.label} ditolak permanen. Aktifkan lewat Pengaturan '
          'aplikasi untuk mengunggah resep.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await ref.read(izinServiceProvider).bukaPengaturan();
  }

  /// `true` jika izin sudah ada atau baru saja diberikan.
  Future<bool> _pastikanIzin(IzinJenis jenis) async {
    final izin = ref.read(izinServiceProvider);
    var status = await izin.cek(jenis);
    if (status == IzinStatus.diberikan) return true;

    if (status == IzinStatus.ditolak) {
      if (!await _dialogPenjelasan(jenis) || !mounted) return false;
      status = await izin.minta(jenis);
      if (status == IzinStatus.diberikan) return true;
    }
    if (!mounted) return false;

    if (status == IzinStatus.ditolakPermanen) {
      await _dialogPengaturan(jenis);
    } else {
      setState(
        () => _error = 'Izin ${jenis.label} diperlukan untuk mengunggah resep.',
      );
    }
    return false;
  }

  Future<void> _ambil(ImageSource sumber) async {
    if (_memeriksa) return;
    final jenis =
        sumber == ImageSource.camera ? IzinJenis.kamera : IzinJenis.galeri;

    setState(() => _error = null);
    if (!await _pastikanIzin(jenis) || !mounted) return;

    setState(() => _memeriksa = true);
    try {
      final foto = await ref.read(resepFotoServiceProvider).ambil(sumber);
      if (foto == null) return;

      final ai = await ref.read(resepAiServiceProvider).periksa(foto);
      if (!mounted) return;
      ref.read(resepDraftProvider.notifier).simpan(
            ResepDraft(foto: foto, ai: ai),
          );
    } on PesananException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Tidak bisa mengambil foto. Coba lagi atau pilih '
              'sumber lain.',
        );
      }
    } finally {
      if (mounted) setState(() => _memeriksa = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keranjang = ref.watch(keranjangProvider);
    final draft = ref.watch(resepDraftProvider);

    if (keranjang.kosong || !keranjang.adaWajibResep) {
      return Scaffold(
        appBar: AppBar(title: const Text('Unggah Resep')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  keranjang.kosong
                      ? 'Keranjang masih kosong.'
                      : 'Tidak ada obat wajib resep di keranjang.',
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go(
                    keranjang.kosong
                        ? RoutePaths.penggunaObat
                        : RoutePaths.penggunaCheckout,
                  ),
                  child: Text(
                    keranjang.kosong ? 'Cari obat' : 'Lanjut ke Checkout',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final wajib = keranjang.items.where((i) => i.wajibResep).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Unggah Resep')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Obat yang wajib resep dokter',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        for (final item in wajib)
                          Text('• ${item.nama} (${item.jumlah})'),
                        const SizedBox(height: 12),
                        Text(
                          'Foto seluruh lembar resep dengan cahaya cukup. '
                          'Foto diperkecil otomatis agar muat disimpan.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (draft != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 260,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Image.memory(draft.foto, fit: BoxFit.contain),
                    ),
                  ),
                if (draft != null) const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _memeriksa ? null : () => _ambil(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(draft == null ? 'Kamera' : 'Foto ulang'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _memeriksa
                            ? null
                            : () => _ambil(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeri'),
                      ),
                    ),
                  ],
                ),
                if (_memeriksa) ...[
                  const SizedBox(height: 16),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 8),
                  const Text('Memproses foto dan pemeriksaan awal (simulasi)...'),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                if (draft != null && !_memeriksa) ...[
                  const SizedBox(height: 12),
                  _HasilAiCard(ai: draft.ai),
                ],
                const SizedBox(height: 12),
                Text(
                  'Pemeriksaan AI hanya simulasi awal. Keputusan menyetujui '
                  'atau menolak resep tetap dilakukan apoteker.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Material(
            elevation: 8,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: (draft?.bolehLanjut ?? false) && !_memeriksa
                        ? () => context.go(RoutePaths.penggunaCheckout)
                        : null,
                    child: const Text('Lanjut ke Checkout'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HasilAiCard extends StatelessWidget {
  const _HasilAiCard({required this.ai});

  final ResepAiHasil ai;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (warna, teks, ikon) = switch (ai.hasil) {
      HasilAiResep.terbaca => (
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.check_circle_outline,
        ),
      HasilAiResep.perluPemeriksaan => (
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
          Icons.help_outline,
        ),
      HasilAiResep.tidakTerbaca => (
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.error_outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: teks),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hasil AI: ${ai.hasil.label}',
                  style: TextStyle(color: teks, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(ai.catatan, style: TextStyle(color: teks)),
                for (final t in ai.temuan)
                  Text('• $t', style: TextStyle(color: teks)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}