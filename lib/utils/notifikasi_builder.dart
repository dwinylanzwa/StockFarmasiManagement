import '../models/app_user.dart';
import '../models/edukasi.dart';
import '../models/konsultasi.dart';
import '../models/konsultasi_status.dart';
import '../models/notifikasi_item.dart';
import '../models/user_role.dart';

/// Mengubah data konsultasi dan artikel menjadi notifikasi.
abstract final class NotifikasiBuilder {
  static final DateTime batasNotifikasiArtikel = DateTime(2026, 12, 16, 5, 12);
  static List<NotifikasiItem> dari({
    required Iterable<Konsultasi> konsultasi,
    required AppUser me,
    Iterable<Edukasi> artikel = const [],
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
}
