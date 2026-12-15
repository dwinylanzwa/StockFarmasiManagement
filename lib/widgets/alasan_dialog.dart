import 'package:flutter/material.dart';

import '../utils/validators.dart';

/// Meminta alasan (wajib). Mengembalikan alasan, atau `null` jika dibatalkan.
Future<String?> tampilkanAlasanDialog(
  BuildContext context, {
  required String judul,
  required String petunjuk,
  required String tombol,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AlasanDialog(judul: judul, petunjuk: petunjuk, tombol: tombol),
  );
}

class _AlasanDialog extends StatefulWidget {
  const _AlasanDialog({
    required this.judul,
    required this.petunjuk,
    required this.tombol,
  });

  final String judul;
  final String petunjuk;
  final String tombol;

  @override
  State<_AlasanDialog> createState() => _AlasanDialogState();
}

class _AlasanDialogState extends State<_AlasanDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.judul),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.petunjuk),
            const SizedBox(height: 16),
            TextFormField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              validator: Validators.alasanPesanan,
              decoration: const InputDecoration(labelText: 'Alasan *'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.tombol)),
      ],
    );
  }
}