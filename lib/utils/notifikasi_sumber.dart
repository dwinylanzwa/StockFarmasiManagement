import '../models/app_user.dart';
import '../models/batch.dart';
import '../models/edukasi.dart';
import '../models/konsultasi.dart';
import '../models/konsultasi_status.dart';
import '../models/notifikasi.dart';
import '../models/stok_obat.dart';
import '../models/user_role.dart';

/// Menurunkan notifikasi dari data yang sudah dibaca aplikasi.
abstract final class NotifikasiSumber {
  static const int maks = 30;

  /// Terbaru di atas, dibatasi [maks].
  static List<Notifikasi> urutkan(List<Notifikasi> daftar) {
    final hasil = [...daftar]..sort((a, b) => b.waktu.compareTo(a.waktu));
    return hasil.take(maks).toList();
  }

  static List<Notifikasi> untukPengguna({
    required String uid,
    required List<Konsultasi> konsultasi,
    required List<Edukasi> edukasi,
  }) {
    final hasil = <Notifikasi>[];
    for (final k in konsultasi) {
      final n = _konsultasi(k, uid, sebagaiPengguna: true);
      if (n != null) hasil.add(n);
    }
    for (final e in edukasi.take(10)) {
      hasil.add(
        Notifikasi(
          id: 'edu-${e.id}',
          tipe: NotifikasiTipe.edukasi,
          judul: 'Artikel edukasi baru',
          isi: e.judul,
          rute: '/pengguna/edukasi/${e.id}',
          waktu: e.createdAt,
        ),
      );
    }
    return hasil;
  }

  static List<Notifikasi> untukApoteker({
    required String uid,
    required List<Konsultasi> antrean,
    required List<Konsultasi> ditangani,
    required Map<String, StokObat> stok,
    required DateTime now,
  }) {
    final hasil = <Notifikasi>[];
    for (final k in antrean) {
      hasil.add(
        Notifikasi(
          id: 'antre-${k.id}',
          tipe: NotifikasiTipe.konsultasi,
          judul: 'Konsultasi baru menunggu',
          isi: '${k.penggunaNama}: ${k.topik}',
          rute: '/apoteker/konsultasi',
          waktu: k.createdAt,
        ),
      );
    }
    for (final k in ditangani) {
      final n = _konsultasi(k, uid, sebagaiPengguna: false);
      if (n != null) hasil.add(n);
    }
    final ringkasan = _ringkasanStok(stok, now);
    if (ringkasan != null) hasil.add(ringkasan);
    return hasil;
  }

  static List<Notifikasi> untukSuperadmin({
    required String uid,
    required List<AppUser> users,
  }) {
    final baru = users.where((u) => u.uid != uid).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final u in baru.take(20))
        Notifikasi(
          id: 'user-${u.uid}',
          tipe: NotifikasiTipe.penggunaBaru,
          judul: u.role == UserRole.apoteker
              ? 'Apoteker baru bergabung'
              : 'Pengguna baru terdaftar',
          isi: '${u.nama} (${u.email})',
          rute: '/superadmin/users',
          waktu: u.createdAt,
        ),
    ];
  }

  /// Satu notifikasi per konsultasi, menurut kejadian terbarunya. Isi pesan
  /// sengaja tidak dimasukkan (tampil di layar kunci).
  static Notifikasi? _konsultasi(
    Konsultasi k,
    String uid, {
    required bool sebagaiPengguna,
  }) {
    final rute = sebagaiPengguna
        ? '/pengguna/konsultasi/${k.id}'
        : '/apoteker/konsultasi/${k.id}';

    if (k.status == KonsultasiStatus.selesai) {
      return Notifikasi(
        id: 'kons-${k.id}-selesai',
        tipe: NotifikasiTipe.konsultasi,
        judul: 'Konsultasi selesai',
        isi: 'Konsultasi "${k.topik}" telah diselesaikan.',
        rute: rute,
        waktu: k.updatedAt,
      );
    }

    // Pesan dari lawan bicara dan itu perubahan terakhir. Pada konsultasi
    // yang baru diambil, updatedAt lebih baru dari pesan terakhir sehingga
    // pesan awal Pengguna tidak dihitung "pesan baru" bagi Apoteker.
    final dariLawan = k.lastSenderId.isNotEmpty && k.lastSenderId != uid;
    if (dariLawan && !k.lastMessageAt.isBefore(k.updatedAt)) {
      return Notifikasi(
        id: 'kons-${k.id}-pesan-${k.lastMessageAt.millisecondsSinceEpoch}',
        tipe: NotifikasiTipe.konsultasi,
        judul: sebagaiPengguna
            ? 'Balasan dari apoteker'
            : 'Pesan baru dari ${k.penggunaNama}',
        isi: 'Konsultasi: ${k.topik}',
        rute: rute,
        waktu: k.lastMessageAt,
      );
    }

    if (sebagaiPengguna && k.status == KonsultasiStatus.diproses) {
      return Notifikasi(
        id: 'kons-${k.id}-diproses',
        tipe: NotifikasiTipe.konsultasi,
        judul: 'Konsultasi Anda diambil apoteker',
        isi: '${k.apotekerNama ?? 'Apoteker'} menangani "${k.topik}".',
        rute: rute,
        waktu: k.updatedAt,
      );
    }
    return null;
  }

  /// Ringkasan stok hari ini (satu per hari). `null` jika semua aman.
  static Notifikasi? _ringkasanStok(Map<String, StokObat> stok, DateTime now) {
    var kedaluwarsa = 0;
    var segera = 0;
    var menipis = 0;
    for (final s in stok.values) {
      kedaluwarsa += s.batchExpired(now).length;
      segera += s.batchSegera(now).length;
      if (s.tersedia(now) < StokConfig.batasMenipis) menipis++;
    }
    if (kedaluwarsa + segera + menipis == 0) return null;

    final bagian = [
      if (kedaluwarsa > 0) '$kedaluwarsa batch kedaluwarsa',
      if (segera > 0) '$segera batch segera kedaluwarsa',
      if (menipis > 0) '$menipis obat menipis atau habis',
    ];
    final hari = DateTime(now.year, now.month, now.day);
    return Notifikasi(
      id: 'stok-${Batch.encodeDate(hari)}',
      tipe: NotifikasiTipe.stok,
      judul: kedaluwarsa > 0
          ? 'Ada batch kedaluwarsa di stok'
          : 'Pantauan stok hari ini',
      isi: '${bagian.join(', ')}.',
      rute: '/apoteker/stok',
      waktu: hari,
    );
  }
}