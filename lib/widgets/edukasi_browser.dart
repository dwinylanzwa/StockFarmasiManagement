import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/edukasi.dart';
import '../models/edukasi_kategori.dart';
import '../utils/edukasi_filter.dart';
import '../utils/formatters.dart';

/// Daftar artikel dengan pencarian dan filter kategori.
/// Dipakai Pengguna dan Apoteker; aksi ketuk ditentukan pemakainya.
class EdukasiBrowser extends StatefulWidget {
  const EdukasiBrowser({
    required this.edukasiAsync,
    required this.onRetry,
    required this.onTap,
    this.bottomInset = 0,
    super.key,
  });

  final AsyncValue<List<Edukasi>> edukasiAsync;
  final VoidCallback onRetry;
  final ValueChanged<Edukasi> onTap;
  final double bottomInset;

  @override
  State<EdukasiBrowser> createState() => _EdukasiBrowserState();
}

class _EdukasiBrowserState extends State<EdukasiBrowser> {
  final _searchController = TextEditingController();
  String _query = '';
  EdukasiKategori? _kategori;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Cari artikel',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _kategori == null,
                onSelected: (_) => setState(() => _kategori = null),
              ),
              for (final kategori in EdukasiKategori.values) ...[
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(kategori.label),
                  selected: _kategori == kategori,
                  onSelected: (_) => setState(() => _kategori = kategori),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    return widget.edukasiAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat artikel.'),
            TextButton(
              onPressed: widget.onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
      data: (all) {
        if (all.isEmpty) {
          return const Center(child: Text('Belum ada artikel edukasi.'));
        }
        final filtered =
            EdukasiFilter.apply(all, query: _query, kategori: _kategori);
        if (filtered.isEmpty) {
          return const Center(child: Text('Artikel tidak ditemukan.'));
        }
        return ListView.separated(
          padding: EdgeInsets.only(bottom: widget.bottomInset),
          itemCount: filtered.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = filtered[index];
            final meta = [
              item.kategori.label,
              Formatters.date(item.createdAt),
              if (!item.isActive) 'Nonaktif',
            ].join(' • ');
            return Opacity(
              opacity: item.isActive ? 1 : 0.5,
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.menu_book_outlined),
                ),
                title: Text(item.judul),
                subtitle: Text(
                  item.ringkasan.isEmpty ? meta : '${item.ringkasan}\n$meta',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                isThreeLine: item.ringkasan.isNotEmpty,
                onTap: () => widget.onTap(item),
              ),
            );
          },
        );
      },
    );
  }
}