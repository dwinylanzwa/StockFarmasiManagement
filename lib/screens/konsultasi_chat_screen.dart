import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/admin_exception.dart';
import '../models/app_user.dart';
import '../models/konsultasi.dart';
import '../models/konsultasi_status.dart';
import '../models/pesan.dart';
import '../models/user_role.dart';
import '../providers/current_user_provider.dart';
import '../providers/konsultasi_provider.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/emergency_notice.dart';
import '../widgets/konsultasi_status_chip.dart';

/// Apakah [me] boleh mengirim pesan di [k].
bool _canSend(Konsultasi k, AppUser me) {
  return switch (me.role) {
    UserRole.pengguna =>
      k.penggunaId == me.uid && k.status != KonsultasiStatus.selesai,
    UserRole.apoteker =>
      k.apotekerId == me.uid && k.status == KonsultasiStatus.diproses,
    UserRole.superadmin => false,
  };
}

/// Apakah [me] boleh menyelesaikan [k] (pemilik atau Apoteker penangan).
bool _canClose(Konsultasi k, AppUser me) {
  return k.status != KonsultasiStatus.selesai &&
      (k.penggunaId == me.uid || k.apotekerId == me.uid);
}

class KonsultasiChatScreen extends ConsumerWidget {
  const KonsultasiChatScreen({required this.konsultasiId, super.key});

  final String konsultasiId;

  Future<void> _selesaikan(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Selesaikan konsultasi?'),
        content: const Text(
          'Setelah selesai, pesan baru tidak dapat dikirim. Riwayat chat '
          'tetap tersimpan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Selesaikan'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(konsultasiControllerProvider).selesaikan(konsultasiId);
      messenger.showSnackBar(
        const SnackBar(content: Text('Konsultasi diselesaikan.')),
      );
    } on AdminActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(konsultasiByIdProvider(konsultasiId));
    final me = ref.watch(currentUserProvider);
    final konsultasi = async.valueOrNull;
    final canClose =
        konsultasi != null && me != null && _canClose(konsultasi, me);

    return Scaffold(
      appBar: AppBar(
        title: Text(konsultasi?.topik ?? 'Konsultasi'),
        actions: [
          if (canClose)
            IconButton(
              tooltip: 'Selesaikan konsultasi',
              icon: const Icon(Icons.task_alt),
              onPressed: () => _selesaikan(context, ref),
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        // Termasuk konsultasi yang sudah diambil Apoteker lain: Rules
        // menolak baca, jadi tampil sebagai error.
        error: (_, _) => const Center(
          child: Text('Konsultasi tidak tersedia.'),
        ),
        data: (k) => (k == null || me == null)
            ? const Center(child: Text('Konsultasi tidak ditemukan.'))
            : _ChatBody(konsultasi: k, me: me),
      ),
    );
  }
}

class _ChatBody extends ConsumerStatefulWidget {
  const _ChatBody({required this.konsultasi, required this.me});

  final Konsultasi konsultasi;
  final AppUser me;

  @override
  ConsumerState<_ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends ConsumerState<_ChatBody> {
  final _textController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final text = _textController.text;
    if (text.trim().isEmpty) return;

    final error = Validators.pesanKonsultasi(text);
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _busy = true);
    try {
      await ref
          .read(konsultasiControllerProvider)
          .kirim(widget.konsultasi.id, text);
      // Teks dikosongkan hanya jika berhasil, agar tidak hilang saat gagal.
      _textController.clear();
    } on AdminActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claim() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(konsultasiControllerProvider)
          .ambil(widget.konsultasi.id);
    } on AdminActionException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _bannerText(Konsultasi k, AppUser me) {
    final isPengguna = me.role == UserRole.pengguna;
    return switch (k.status) {
      KonsultasiStatus.menunggu => isPengguna
          ? 'Menunggu apoteker mengambil konsultasi Anda. Anda tetap dapat '
              'menambahkan pesan.'
          : 'Konsultasi ini belum diambil. Tekan "Ambil konsultasi" untuk '
              'menanganinya.',
      KonsultasiStatus.diproses =>
        'Ditangani oleh ${k.apotekerNama ?? 'apoteker'}.',
      KonsultasiStatus.selesai => 'Konsultasi telah selesai.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.konsultasi;
    final me = widget.me;
    final theme = Theme.of(context);
    final pesanAsync = ref.watch(pesanKonsultasiProvider(k.id));

    final canSend = _canSend(k, me);
    final canClaim =
        me.role == UserRole.apoteker && k.status == KonsultasiStatus.menunggu;
    final showEmergency =
        me.role == UserRole.pengguna && k.status != KonsultasiStatus.selesai;

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: theme.colorScheme.surfaceContainerHighest,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              KonsultasiStatusChip(status: k.status),
              const SizedBox(width: 12),
              Expanded(child: Text(_bannerText(k, me))),
            ],
          ),
        ),
        if (showEmergency)
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: EmergencyNotice(),
          ),
        Expanded(
          child: pesanAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat pesan.'),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(pesanKonsultasiProvider(k.id)),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
            data: (pesan) {
              if (pesan.isEmpty) {
                return const Center(child: Text('Belum ada pesan.'));
              }
              // reverse: pesan terbaru di bawah, dekat kolom input.
              final items = pesan.reversed.toList();
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _Bubble(
                    pesan: item,
                    isMine: item.senderId == me.uid,
                  );
                },
              );
            },
          ),
        ),
        if (canClaim)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: _busy ? null : _claim,
                icon: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.how_to_reg_outlined),
                label: const Text('Ambil konsultasi'),
              ),
            ),
          )
        else if (canSend)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      enabled: !_busy,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Kirim',
                    onPressed: _busy ? null : _send,
                    icon: _busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.pesan, required this.isMine});

  final Pesan pesan;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final background =
        isMine ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final foreground =
        isMine ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMine)
                Text(
                  pesan.senderRole.label,
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: foreground),
                ),
              SelectableText(
                pesan.teks,
                style: TextStyle(color: foreground),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  Formatters.time(pesan.createdAt),
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}