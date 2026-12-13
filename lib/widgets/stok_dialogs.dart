import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../models/batch.dart';
import '../providers/stok_provider.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

Future<void> showBatchFormDialog(BuildContext context, String obatId) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BatchFormDialog(obatId: obatId),
  );
}

Future<void> showIssueStockDialog(
  BuildContext context, {
  required String obatId,
  required int tersedia,
  required bool wajibAlasan,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _IssueStockDialog(
      obatId: obatId,
      tersedia: tersedia,
      wajibAlasan: wajibAlasan,
    ),
  );
}

class _BatchFormDialog extends ConsumerStatefulWidget {
  const _BatchFormDialog({required this.obatId});

  final String obatId;

  @override
  ConsumerState<_BatchFormDialog> createState() => _BatchFormDialogState();
}

class _BatchFormDialogState extends ConsumerState<_BatchFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _lotController = TextEditingController();
  final _jumlahController = TextEditingController();
  final _keteranganController = TextEditingController();

  DateTime? _tanggal;
  bool _saving = false;
  String? _dateError;
  String? _error;

  @override
  void dispose() {
    _lotController.dispose();
    _jumlahController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? DateTime(today.year + 1, today.month, today.day),
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 15),
    );
    if (picked != null && mounted) {
      setState(() {
        _tanggal = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final formValid = _formKey.currentState?.validate() ?? false;
    final tanggal = _tanggal;
    setState(() {
      _dateError = tanggal == null ? 'Pilih tanggal kedaluwarsa.' : null;
    });
    if (!formValid || tanggal == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(stokControllerProvider).tambahBatch(
            obatId: widget.obatId,
            nomorLot: _lotController.text,
            kedaluwarsa: tanggal,
            jumlah: int.parse(_jumlahController.text.trim()),
            keterangan: _keteranganController.text,
          );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Batch ditambahkan.')),
      );
    } on AdminActionException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tanggal = _tanggal;

    return AlertDialog(
      title: const Text('Tambah batch (barang masuk)'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _lotController,
                enabled: !_saving,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                validator: Validators.nomorLot,
                decoration: const InputDecoration(labelText: 'Nomor lot *'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _jumlahController,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                validator: Validators.jumlahStok,
                decoration: const InputDecoration(labelText: 'Jumlah *'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _keteranganController,
                enabled: !_saving,
                textInputAction: TextInputAction.done,
                validator: Validators.alasanStok(wajib: false),
                decoration: const InputDecoration(
                  labelText: 'Keterangan (opsional)',
                  hintText: 'Contoh: pembelian dari PBF',
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _saving ? null : _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  tanggal == null
                      ? 'Pilih tanggal kedaluwarsa *'
                      : 'Kedaluwarsa ${Formatters.date(tanggal)}',
                ),
              ),
              if (_dateError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _dateError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

class _IssueStockDialog extends ConsumerStatefulWidget {
  const _IssueStockDialog({
    required this.obatId,
    required this.tersedia,
    required this.wajibAlasan,
  });

  final String obatId;
  final int tersedia;
  final bool wajibAlasan;

  @override
  ConsumerState<_IssueStockDialog> createState() => _IssueStockDialogState();
}

class _IssueStockDialogState extends ConsumerState<_IssueStockDialog> {
  final _formKey = GlobalKey<FormState>();
  final _jumlahController = TextEditingController();
  final _alasanController = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _jumlahController.dispose();
    _alasanController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(stokControllerProvider).keluarkan(
            obatId: widget.obatId,
            jumlah: int.parse(_jumlahController.text.trim()),
            alasan: _alasanController.text,
          );
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Stok dikeluarkan (FEFO).')),
      );
    } on AdminActionException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Keluarkan stok'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tersedia: ${widget.tersedia}. Stok diambil dari batch yang '
              'paling cepat kedaluwarsa (FEFO). Batch kedaluwarsa tidak '
              'dikeluarkan.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _jumlahController,
              enabled: !_saving,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: Validators.jumlahStok,
              decoration: const InputDecoration(labelText: 'Jumlah keluar *'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _alasanController,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              validator: Validators.alasanStok(wajib: widget.wajibAlasan),
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: widget.wajibAlasan
                    ? 'Alasan / nomor resep *'
                    : 'Alasan (opsional)',
                helperText: widget.wajibAlasan
                    ? 'Wajib untuk narkotika dan psikotropika'
                    : null,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Keluarkan'),
        ),
      ],
    );
  }
}

/// Meminta alasan penghapusan. Mengembalikan alasan, atau `null` jika
/// dibatalkan.
Future<String?> showDeleteBatchDialog(BuildContext context, Batch batch) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DeleteBatchDialog(batch: batch),
  );
}

class _DeleteBatchDialog extends StatefulWidget {
  const _DeleteBatchDialog({required this.batch});

  final Batch batch;

  @override
  State<_DeleteBatchDialog> createState() => _DeleteBatchDialogState();
}

class _DeleteBatchDialogState extends State<_DeleteBatchDialog> {
  final _formKey = GlobalKey<FormState>();
  final _alasanController = TextEditingController();

  @override
  void dispose() {
    _alasanController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_alasanController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final batch = widget.batch;

    return AlertDialog(
      title: const Text('Hapus batch?'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Batch ${batch.nomorLot} (${batch.jumlah} unit) akan dihapus '
              'dari stok dan dicatat di riwayat. Tindakan ini tidak dapat '
              'dibatalkan.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _alasanController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              validator: Validators.alasanStok(wajib: true),
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Alasan penghapusan *',
                hintText: 'Contoh: kedaluwarsa, dimusnahkan',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _submit, child: const Text('Hapus')),
      ],
    );
  }
}