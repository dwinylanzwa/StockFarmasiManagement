import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/pesanan_exception.dart';
import '../../models/keranjang.dart';
import '../../models/pesanan.dart';
import '../../navigation/route_paths.dart';
import '../../providers/keranjang_provider.dart';
import '../../providers/pesanan_provider.dart';
import '../../providers/resep_draft_provider.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _penerima = TextEditingController();
  final _telepon = TextEditingController();
  final _alamat = TextEditingController();
  final _catatan = TextEditingController();

  MetodeBayar _metode = MetodeBayar.transferBank;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _penerima.dispose();
    _telepon.dispose();
    _alamat.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final router = GoRouter.of(context);
    final controller = ref.read(pesananControllerProvider);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final id = await controller.buat(
        penerima: _penerima.text,
        telepon: _telepon.text,
        alamat: _alamat.text,
        catatan: _catatan.text,
        metode: _metode,
      );
      router.go(RoutePaths.pembayaranDi(id));
      controller.bersihkan();
    } on PesananException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == 'permission-denied'
              ? 'Pesanan ditolak server. Pastikan aturan Firestore terbaru '
                  'sudah di-Publish.'
              : 'Gagal membuat pesanan (${e.code}). Coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keranjang = ref.watch(keranjangProvider);
    final draft = ref.watch(resepDraftProvider);

    if (keranjang.kosong) {
      return _Halangan(
        pesan: 'Keranjang masih kosong.',
        label: 'Cari obat',
        onPressed: () => context.go(RoutePaths.penggunaObat),
      );
    }
    if (keranjang.adaWajibResep && !(draft?.bolehLanjut ?? false)) {
      return _Halangan(
        pesan: 'Unggah foto resep yang terbaca sebelum checkout.',
        label: 'Unggah resep',
        onPressed: () => context.go(RoutePaths.penggunaResep),
      );
    }

    final ongkir = OngkirConfig.hitung(keranjang.subtotal);
    final total = keranjang.subtotal + ongkir;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('Ringkasan pesanan', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            keranjang.apotekNama,
                            style: theme.textTheme.titleSmall,
                          ),
                          const Divider(height: 20),
                          for (final item in keranjang.items)
                            _BarisItem(item: item),
                        ],
                      ),
                    ),
                  ),
                  if (keranjang.adaWajibResep && draft != null) ...[
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        leading: SizedBox(
                          width: 48,
                          height: 48,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(draft.foto, fit: BoxFit.cover),
                          ),
                        ),
                        title: const Text('Resep dokter terlampir'),
                        subtitle: Text('Hasil AI: ${draft.ai.hasil.label}'),
                        trailing: TextButton(
                          onPressed: _saving
                              ? null
                              : () => context.go(RoutePaths.penggunaResep),
                          child: const Text('Ganti'),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text('Alamat pengiriman', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _penerima,
                    enabled: !_saving,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: Validators.penerima,
                    decoration: const InputDecoration(
                      labelText: 'Nama penerima *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _telepon,
                    enabled: !_saving,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: Validators.teleponPesanan,
                    decoration: const InputDecoration(
                      labelText: 'Nomor telepon *',
                      hintText: '081234567890',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _alamat,
                    enabled: !_saving,
                    minLines: 2,
                    maxLines: 4,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    validator: Validators.alamatPengiriman,
                    decoration: const InputDecoration(
                      labelText: 'Alamat lengkap *',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _catatan,
                    enabled: !_saving,
                    maxLines: 2,
                    validator: Validators.catatanPesanan,
                    decoration: const InputDecoration(
                      labelText: 'Catatan untuk apotek (opsional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Metode pembayaran', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final m in MetodeBayar.values)
                    _MetodeTile(
                      metode: m,
                      dipilih: m == _metode,
                      onTap: _saving ? null : () => setState(() => _metode = m),
                    ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _BarisBiaya(
                            label: 'Subtotal',
                            nilai: Formatters.rupiah(keranjang.subtotal),
                          ),
                          _BarisBiaya(
                            label: 'Ongkos kirim',
                            nilai:
                                ongkir == 0 ? 'Gratis' : Formatters.rupiah(ongkir),
                          ),
                          const Divider(height: 20),
                          _BarisBiaya(
                            label: 'Total pembayaran',
                            nilai: Formatters.rupiah(total),
                            tebal: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 8),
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
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text('Buat Pesanan • ${Formatters.rupiah(total)}'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Halangan extends StatelessWidget {
  const _Halangan({
    required this.pesan,
    required this.label,
    required this.onPressed,
  });

  final String pesan;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(pesan, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onPressed, child: Text(label)),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarisItem extends StatelessWidget {
  const _BarisItem({required this.item});

  final KeranjangItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text('${item.jumlah} × ${item.nama}')),
          const SizedBox(width: 12),
          Text(Formatters.rupiah(item.subtotal)),
        ],
      ),
    );
  }
}

class _BarisBiaya extends StatelessWidget {
  const _BarisBiaya({
    required this.label,
    required this.nilai,
    this.tebal = false,
  });

  final String label;
  final String nilai;
  final bool tebal;

  @override
  Widget build(BuildContext context) {
    final style = tebal
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(nilai, style: style),
        ],
      ),
    );
  }
}

class _MetodeTile extends StatelessWidget {
  const _MetodeTile({
    required this.metode,
    required this.dipilih,
    required this.onTap,
  });

  final MetodeBayar metode;
  final bool dipilih;
  final VoidCallback? onTap;

  static IconData _ikon(MetodeBayar m) => switch (m) {
        MetodeBayar.transferBank => Icons.account_balance_outlined,
        MetodeBayar.eWallet => Icons.account_balance_wallet_outlined,
        MetodeBayar.qris => Icons.qr_code_2,
        MetodeBayar.cod => Icons.payments_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      color: dipilih ? Theme.of(context).colorScheme.secondaryContainer : null,
      child: ListTile(
        leading: Icon(_ikon(metode)),
        title: Text(metode.label),
        subtitle: Text(metode.deskripsi),
        trailing: Icon(
          dipilih ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        ),
        onTap: onTap,
      ),
    );
  }
}