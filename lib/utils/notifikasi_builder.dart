import '../models/app_user.dart';
import '../models/edukasi.dart';
import '../models/konsultasi.dart';
import '../models/konsultasi_status.dart';
import '../models/notifikasi_item.dart';
import '../models/pesanan.dart';
import '../models/user_role.dart';

/// Mengubah data konsultasi, artikel, dan pesanan menjadi notifikasi.
abstract final class NotifikasiBuilder {
  static final DateTime batasNotifikasiArtikel = DateTime(2026, 12, 16, 5, 12);

  static final DateTime batasNotifikasiPesanan = DateTime(2026, 12, 16, 5, 42);

  static List<NotifikasiItem> dari({
    required Iterable<Konsultasi> konsultasi,
    required AppUser me,
    Iterable<Edukasi> artikel = const [],
    Iterable<Pesanan> pesanan = const [],
  }) {
    final hasil = <String, NotifikasiItem>{};

    for (final k in konsultasi) {
      final items = switch (me.role) {
        UserRole.pengguna => _untukPengguna(k, me),
        UserRole.apoteker => _untukApoteker(k, me),
        UserRole.superadmin => const <NotifikasiItem>[],
      };

      for (final item in items) {
        hasil[item.key] = item;
      }
    }

    // Artikel baru hanya ditujukan kepada pengguna.
    if (me.role == UserRole.pengguna) {
      for (final a in artikel) {
        if (!a.isActive || !a.createdAt.isAfter(batasNotifikasiArtikel)) {
          continue;
        }

        final item = NotifikasiItem(
          key: 'artikel:${a.id}',
          jenis: NotifikasiJenis.artikelBaru,
          judul: 'Artikel Baru',
          isi: a.judul,
          waktu: a.createdAt,
          artikelId: a.id,
        );

        hasil[item.key] = item;
      }
    }

    // Notifikasi pesanan.
    for (final p in pesanan) {
      final items = switch (me.role) {
        UserRole.pengguna => _pesananUntukPengguna(p, me),
        UserRole.apoteker => _pesananUntukApoteker(p, me),
        UserRole.superadmin => const <NotifikasiItem>[],
      };

      for (final item in items) {
        hasil[item.key] = item;
      }
    }

    return hasil.values.toList()..sort((a, b) => b.waktu.compareTo(a.waktu));
  }

  static List<NotifikasiItem> _untukPengguna(Konsultasi k, AppUser me) {
    if (k.penggunaId != me.uid) return const [];

    final diambil = k.status == KonsultasiStatus.diproses;
    final pesan = _pesanBaru(k, me, k.apotekerNama ?? 'apoteker');

    return [
      if (diambil)
        NotifikasiItem(
          key: '${k.id}:diambil',
          jenis: NotifikasiJenis.konsultasiDiambil,
          judul: 'Konsultasi diterima',
          isi:
              '${k.apotekerNama ?? 'Apoteker'} mengambil konsultasi '
              '"${k.topik}".',
          waktu: k.updatedAt,
          konsultasiId: k.id,
        ),
      ?pesan,
    ];
  }

  static List<NotifikasiItem> _untukApoteker(Konsultasi k, AppUser me) {
    if (k.status == KonsultasiStatus.menunggu) {
      return [
        NotifikasiItem(
          key: '${k.id}:baru',
          jenis: NotifikasiJenis.konsultasiBaru,
          judul: 'Permintaan konsultasi baru',
          isi: '${k.penggunaNama}: ${k.topik}',
          waktu: k.createdAt,
          konsultasiId: k.id,
        ),
      ];
    }

    if (k.apotekerId != me.uid) return const [];

    final pesan = _pesanBaru(k, me, k.penggunaNama);
    return [?pesan];
  }

  static NotifikasiItem? _pesanBaru(
    Konsultasi k,
    AppUser me,
    String namaPengirim,
  ) {
    if (k.status == KonsultasiStatus.selesai) return null;
    if (k.lastSenderId.isEmpty || k.lastSenderId == me.uid) return null;

    return NotifikasiItem(
      key: '${k.id}:pesan:${k.lastMessageAt.millisecondsSinceEpoch}',
      jenis: NotifikasiJenis.pesanBaru,
      judul: 'Pesan baru dari $namaPengirim',
      isi: k.lastMessage,
      waktu: k.lastMessageAt,
      konsultasiId: k.id,
    );
  }

  // Notifikasi pesanan untuk pengguna.
  static List<NotifikasiItem> _pesananUntukPengguna(Pesanan p, AppUser me) {
    if (p.userId != me.uid) return const [];

    final waktu = p.updatedAt;
    if (waktu == null || !waktu.isAfter(batasNotifikasiPesanan)) {
      return const [];
    }

    final nama = p.apotekNama;

    // Resep ditolak.
    if (p.statusResep == StatusResep.ditolak) {
      return [
        NotifikasiItem(
          key: 'pesanan:${p.id}:resep:ditolak',
          jenis: NotifikasiJenis.resepDitolak,
          judul: 'Resep Ditolak',
          isi:
              'Resep kamu ditolak oleh apoteker. Silakan lakukan pembelian '
              'ulang dengan resep yang sesuai.',
          waktu: waktu,
          pesananId: p.id,
        ),
      ];
    }

    // Resep disetujui hanya muncul sebelum obat mulai dikemas.
    if (p.statusResep == StatusResep.disetujui &&
        p.status == StatusPesanan.diproses) {
      return [
        NotifikasiItem(
          key: 'pesanan:${p.id}:resep:disetujui',
          jenis: NotifikasiJenis.resepDisetujui,
          judul: 'Resep Disetujui',
          isi: 'Resep kamu telah disetujui oleh apoteker.',
          waktu: waktu,
          pesananId: p.id,
        ),
      ];
    }

    // Notifikasi status pesanan.
    return switch (p.status) {
      // Diproses baru muncul ketika apoteker menekan tombol Dikemas.
      StatusPesanan.dikemas => [
        NotifikasiItem(
          key: 'pesanan:${p.id}:diproses',
          jenis: NotifikasiJenis.pesananDiproses,
          judul: 'Pesanan Diproses',
          isi: 'Pesanan kamu di $nama sedang disiapkan.',
          waktu: waktu,
          pesananId: p.id,
        ),
      ],
      StatusPesanan.dalamPengiriman => [
        NotifikasiItem(
          key: 'pesanan:${p.id}:dikirim',
          jenis: NotifikasiJenis.pesananDikirim,
          judul: 'Pesanan Dikirim',
          isi: 'Pesanan kamu dari $nama sedang dalam pengiriman.',
          waktu: waktu,
          pesananId: p.id,
        ),
      ],
      StatusPesanan.selesai => [
        NotifikasiItem(
          key: 'pesanan:${p.id}:selesai',
          jenis: NotifikasiJenis.pesananSelesai,
          judul: 'Pesanan Selesai',
          isi: 'Pesanan kamu telah selesai.',
          waktu: waktu,
          pesananId: p.id,
        ),
      ],
      _ => const [],
    };
  }

  // Notifikasi pesanan untuk apoteker.
  static List<NotifikasiItem> _pesananUntukApoteker(Pesanan p, AppUser me) {
    if (me.apotekId == null || p.apotekId != me.apotekId) {
      return const [];
    }

    final dibuat = p.dibuat;
    if (dibuat == null || !dibuat.isAfter(batasNotifikasiPesanan)) {
      return const [];
    }

    final hasil = <NotifikasiItem>[
      NotifikasiItem(
        key: 'pesanan:${p.id}:baru',
        jenis: NotifikasiJenis.pesananBaru,
        judul: 'Pesanan Baru',
        isi: 'Ada pesanan baru dari ${p.penerima}.',
        waktu: dibuat,
        pesananId: p.id,
      ),
    ];

    return hasil;

  }
}
