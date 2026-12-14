import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../models/apotek_penyedia.dart';
import '../models/koordinat.dart';
import '../models/lokasi_state.dart';
import '../providers/apotek_provider.dart';
import '../providers/ketersediaan_provider.dart';
import '../providers/lokasi_provider.dart';
import '../utils/formatters.dart';
import '../utils/map_launcher.dart';
import 'app_map.dart';
import 'lokasi_banner.dart';

/// Bagian "Ketersediaan" pada detail obat: lokasi, peta, dan daftar apotek
/// penyedia. Dipakai Pengguna.
class KetersediaanSection extends ConsumerStatefulWidget {
  const KetersediaanSection({
    required this.obatId,
    required this.requiresPrescription,
    super.key,
  });

  final String obatId;
  final bool requiresPrescription;

  @override
  ConsumerState<KetersediaanSection> createState() =>
      _KetersediaanSectionState();
}

class _KetersediaanSectionState extends ConsumerState<KetersediaanSection> {
  final _mapController = MapController();
  bool _mapReady = false;
  String? _selectedId;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  static Koordinat? _koordinatDari(LokasiState state) =>
      state is LokasiTersedia ? state.koordinat : null;

  static List<LatLng> _points(List<ApotekPenyedia> items, Koordinat? user) {
    return [
      for (final item in items)
        LatLng(item.apotek.latitude, item.apotek.longitude),
      if (user != null) LatLng(user.latitude, user.longitude),
    ];
  }

  static CameraFit _fitFor(List<LatLng> points) {
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(48),
      maxZoom: 16,
    );
  }

  /// Menyesuaikan kamera setelah lokasi Pengguna didapat.
  void _fitCamera(Koordinat user) {
    final items = ref.read(apotekPenyediaProvider(widget.obatId)).valueOrNull;
    if (!_mapReady || items == null || items.isEmpty) return;
    _mapController.fitCamera(_fitFor(_points(items, user)));
  }

  void _select(ApotekPenyedia item, {bool moveMap = false}) {
    setState(() => _selectedId = item.apotek.id);
    if (moveMap && _mapReady) {
      _mapController.move(
        LatLng(item.apotek.latitude, item.apotek.longitude),
        AppMapDefaults.pinZoom,
      );
    }
  }

  Future<void> _openRoute(ApotekPenyedia item) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await MapLauncher.openDirections(
      item.apotek.latitude,
      item.apotek.longitude,
    );
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka aplikasi peta.')),
      );
    }
  }

  Marker _marker(ApotekPenyedia item) {
    final scheme = Theme.of(context).colorScheme;
    final selected = item.apotek.id == _selectedId;
    final size = selected ? 52.0 : 40.0;

    return Marker(
      point: LatLng(item.apotek.latitude, item.apotek.longitude),
      width: size,
      height: size,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => _select(item),
        child: Icon(
          Icons.location_on,
          size: size,
          color: item.sedangBuka ? scheme.primary : scheme.outline,
        ),
      ),
    );
  }

  Marker _userMarker(Koordinat user) {
    final scheme = Theme.of(context).colorScheme;
    return Marker(
      point: LatLng(user.latitude, user.longitude),
      width: 22,
      height: 22,
      child: Container(
        decoration: BoxDecoration(
          color: scheme.secondary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)],
        ),
      ),
    );
  }

  Widget _buildMap(List<ApotekPenyedia> items, Koordinat? user) {
    final points = _points(items, user);

    return SizedBox(
      height: 260,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: points.first,
            initialZoom: AppMapDefaults.pinZoom,
            initialCameraFit: points.length > 1 ? _fitFor(points) : null,
            onMapReady: () => _mapReady = true,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.drag |
                  InteractiveFlag.pinchZoom |
                  InteractiveFlag.doubleTapZoom,
            ),
          ),
          children: [
            const OsmTileLayer(),
            // Posisi Pengguna digambar lebih dulu agar pin apotek di atasnya.
            MarkerLayer(
              markers: [
                if (user != null) _userMarker(user),
                for (final item in items) _marker(item),
              ],
            ),
            const OsmAttribution(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final async = ref.watch(apotekPenyediaProvider(widget.obatId));
    final user = _koordinatDari(ref.watch(lokasiPenggunaProvider));

    ref.listen<LokasiState>(lokasiPenggunaProvider, (_, next) {
      final koordinat = _koordinatDari(next);
      if (koordinat != null) _fitCamera(koordinat);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tersedia di apotek', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (widget.requiresPrescription) ...[
          _PrescriptionNote(color: theme.colorScheme),
          const SizedBox(height: 12),
        ],
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => Row(
            children: [
              const Expanded(child: Text('Gagal memuat ketersediaan.')),
              TextButton(
                onPressed: () {
                  ref
                    ..invalidate(ketersediaanObatProvider(widget.obatId))
                    ..invalidate(activeApotekStreamProvider);
                },
                child: const Text('Coba lagi'),
              ),
            ],
          ),
          data: (items) {
            if (items.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada apotek yang menyediakan obat ini saat ini.',
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LokasiBanner(),
                const SizedBox(height: 12),
                _buildMap(items, user),
                const SizedBox(height: 4),
                Text(
                  user == null
                      ? 'Pin berwarna: sedang buka. Pin abu-abu: tutup.'
                      : 'Pin berwarna: sedang buka. Pin abu-abu: tutup. '
                          'Titik berwarna: lokasi Anda.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                for (final item in items)
                  _ApotekCard(
                    item: item,
                    selected: item.apotek.id == _selectedId,
                    onSelect: () => _select(item, moveMap: true),
                    onRoute: () => _openRoute(item),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PrescriptionNote extends StatelessWidget {
  const _PrescriptionNote({required this.color});

  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: color.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Obat ini wajib resep dokter. Tersedia di apotek bukan berarti '
              'dapat dibeli tanpa resep.',
              style: TextStyle(color: color.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApotekCard extends StatelessWidget {
  const _ApotekCard({
    required this.item,
    required this.selected,
    required this.onSelect,
    required this.onRoute,
  });

  final ApotekPenyedia item;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onRoute;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final apotek = item.apotek;
    final exp = item.kedaluwarsaTerdekat;
    final jarak = item.jarakMeter;

    return Card(
      color: selected ? scheme.secondaryContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(apotek.nama, style: theme.textTheme.titleMedium),
                  ),
                  _OpenChip(open: item.sedangBuka),
                ],
              ),
              const SizedBox(height: 4),
              Text(apotek.alamat),
              const SizedBox(height: 8),
              if (jarak != null)
                _InfoRow(
                  icon: Icons.near_me,
                  text: '${Formatters.jarak(jarak)} dari Anda (garis lurus)',
                ),
              _InfoRow(
                icon: Icons.inventory_2_outlined,
                text: exp == null
                    ? 'Tersedia ${item.tersedia} unit'
                    : 'Tersedia ${item.tersedia} unit • kedaluwarsa terdekat '
                        '${Formatters.date(exp)}',
              ),
              _InfoRow(icon: Icons.schedule, text: apotek.jadwal.ringkas),
              if (apotek.telepon.isNotEmpty)
                _InfoRow(icon: Icons.phone_outlined, text: apotek.telepon),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onSelect,
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Lihat di peta'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onRoute,
                      icon: const Icon(Icons.directions),
                      label: const Text('Buka rute'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _OpenChip extends StatelessWidget {
  const _OpenChip({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: open ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        open ? 'Buka' : 'Tutup',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: open ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
            ),
      ),
    );
  }
}