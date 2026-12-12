import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../errors/admin_exception.dart';
import '../../models/edukasi.dart';
import '../../models/edukasi_draft.dart';
import '../../models/edukasi_kategori.dart';
import '../../navigation/route_paths.dart';
import '../../providers/edukasi_provider.dart';
import '../../utils/validators.dart';

/// Form tulis artikel ([edukasiId] `null`) atau ubah artikel.
class EdukasiFormScreen extends ConsumerWidget {
  const EdukasiFormScreen({this.edukasiId, super.key});

  final String? edukasiId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = edukasiId;
    if (id == null) return const _EdukasiForm();

    return ref.watch(edukasiByIdProvider(id)).when(
          loading: () => const _Shell(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const _Shell(
            child: Center(child: Text('Gagal memuat artikel.')),
          ),
          data: (item) => item == null
              ? const _Shell(
                  child: Center(child: Text('Artikel tidak ditemukan.')),
                )
              : _EdukasiForm(initial: item),
        );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Artikel')),
      body: child,
    );
  }
}

class _EdukasiForm extends ConsumerStatefulWidget {
  const _EdukasiForm({this.initial});

  final Edukasi? initial;

  @override
  ConsumerState<_EdukasiForm> createState() => _EdukasiFormState();
}

class _EdukasiFormState extends ConsumerState<_EdukasiForm> {
  final _formKey = GlobalKey<FormState>();

  late final _judulController =
      TextEditingController(text: widget.initial?.judul);
  late final _ringkasanController =
      TextEditingController(text: widget.initial?.ringkasan);
  late final _isiController = TextEditingController(text: widget.initial?.isi);

  EdukasiKategori? _kategori;
  late bool _isActive;

  bool _saving = false;
  String? _kategoriError;
  String? _error;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    _kategori = widget.initial?.kategori;
    _isActive = widget.initial?.isActive ?? true;
  }

  @override
  void dispose() {
    _judulController.dispose();
    _ringkasanController.dispose();
    _isiController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;

    final formValid = _formKey.currentState?.validate() ?? false;
    final kategori = _kategori;
    setState(() {
      _kategoriError = kategori == null ? 'Pilih kategori artikel.' : null;
    });
    if (!formValid || kategori == null) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final controller = ref.read(edukasiControllerProvider);
    final initial = widget.initial;

    final draft = EdukasiDraft(
      judul: _judulController.text,
      kategori: kategori,
      ringkasan: _ringkasanController.text,
      isi: _isiController.text,
    );

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      if (initial == null) {
        await controller.create(draft);
      } else {
        await controller.update(initial.id, draft);
        if (_isActive != initial.isActive) {
          await controller.setActive(initial.id, isActive: _isActive);
        }
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEdit ? 'Artikel diperbarui.' : 'Artikel berhasil dipublikasikan.',
          ),
        ),
      );
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RoutePaths.apotekerEdukasi);
      }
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
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Artikel' : 'Tulis Artikel')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _judulController,
                enabled: !_saving,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: Validators.judulEdukasi,
                decoration: const InputDecoration(labelText: 'Judul *'),
              ),
              const SizedBox(height: 20),
              Text('Kategori *', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final kategori in EdukasiKategori.values)
                    ChoiceChip(
                      label: Text(kategori.label),
                      selected: _kategori == kategori,
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _kategori = kategori),
                    ),
                ],
              ),
              if (_kategoriError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _kategoriError!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              TextFormField(
                controller: _ringkasanController,
                enabled: !_saving,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                validator: Validators.optionalMaxLength(
                  EdukasiLimits.ringkasan,
                  'Ringkasan',
                ),
                decoration: const InputDecoration(
                  labelText: 'Ringkasan',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _isiController,
                enabled: !_saving,
                minLines: 8,
                maxLines: 20,
                textCapitalization: TextCapitalization.sentences,
                validator: Validators.isiEdukasi,
                decoration: const InputDecoration(
                  labelText: 'Isi artikel *',
                  alignLabelWithHint: true,
                ),
              ),
              if (_isEdit) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Artikel aktif'),
                  subtitle: const Text(
                    'Artikel nonaktif tidak tampil untuk Pengguna.',
                  ),
                  value: _isActive,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _isActive = value),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEdit ? 'Simpan perubahan' : 'Publikasikan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}