import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../providers/stok_provider.dart';
import '../utils/validators.dart';

Future<void> showHargaDialog(
  BuildContext context, {
  required String obatId,
  required int hargaSaatIni,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _HargaDialog(obatId: obatId, hargaSaatIni: hargaSaatIni),
  );
}

class _HargaDialog extends ConsumerStatefulWidget {
  const _HargaDialog({required this.obatId, required this.hargaSaatIni});

  final String obatId;
  final int hargaSaatIni;

  @override
  ConsumerState<_HargaDialog> createState() => _HargaDialogState();
}

class _HargaDialogState extends ConsumerState<_HargaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(
    text: widget.hargaSaatIni > 0 ? '${widget.hargaSaatIni}' : '',
  );

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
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
      await ref.read(stokControllerProvider).aturHarga(
            obatId: widget.obatId,
            harga: int.parse(_controller.text.trim()),
          );
      navigator.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Harga disimpan.')));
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
      title: const Text('Harga jual per unit'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _controller,
              enabled: !_saving,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.done,
              validator: Validators.hargaObat,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Harga (Rp) *',
                prefixText: 'Rp ',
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
              : const Text('Simpan'),
        ),
      ],
    );
  }
}