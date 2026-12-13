import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/admin_exception.dart';
import '../../models/konsultasi.dart';
import '../../navigation/route_paths.dart';
import '../../providers/konsultasi_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/emergency_notice.dart';

class KonsultasiBaruScreen extends ConsumerStatefulWidget {
  const KonsultasiBaruScreen({super.key});

  @override
  ConsumerState<KonsultasiBaruScreen> createState() =>
      _KonsultasiBaruScreenState();
}

class _KonsultasiBaruScreenState extends ConsumerState<KonsultasiBaruScreen> {
  final _formKey = GlobalKey<FormState>();
  final _topikController = TextEditingController();
  final _pesanController = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _topikController.dispose();
    _pesanController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final router = GoRouter.of(context);
    final controller = ref.read(konsultasiControllerProvider);

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final id = await controller.mulai(
        topik: _topikController.text,
        pesanAwal: _pesanController.text,
      );
      router.go(RoutePaths.penggunaKonsultasiDetail(id));
    } on AdminActionException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Konsultasi Baru')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const EmergencyNotice(),
              const SizedBox(height: 20),
              TextFormField(
                controller: _topikController,
                enabled: !_saving,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: Validators.topikKonsultasi,
                decoration: const InputDecoration(
                  labelText: 'Topik *',
                  hintText: 'Contoh: Efek samping obat batuk',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pesanController,
                enabled: !_saving,
                minLines: 5,
                maxLines: 10,
                maxLength: KonsultasiLimits.pesan,
                textCapitalization: TextCapitalization.sentences,
                validator: Validators.pesanKonsultasi,
                decoration: const InputDecoration(
                  labelText: 'Pertanyaan Anda *',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Kirim'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}