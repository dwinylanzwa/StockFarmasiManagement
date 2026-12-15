import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/batch.dart';
import 'package:halobat/models/konsultasi.dart';
import 'package:halobat/models/konsultasi_status.dart';
import 'package:halobat/models/stok_obat.dart';
import 'package:halobat/utils/notifikasi_sumber.dart';

final _now = DateTime(2026, 12, 15, 10);

Konsultasi _k({
  KonsultasiStatus status = KonsultasiStatus.diproses,
  String lastSender = '',
  DateTime? lastMessageAt,
  DateTime? updatedAt,
}) {
  final t = DateTime(2026, 12, 15, 9);
  return Konsultasi(
    id: 'k1',
    penggunaId: 'u1',
    penggunaNama: 'Budi',
    apotekerId: 'apt',
    apotekerNama: 'Sari',
    topik: 'Efek samping',
    status: status,
    lastMessage: 'x',
    lastMessageAt: lastMessageAt ?? t,
    createdAt: t,
    updatedAt: updatedAt ?? t,
    lastSenderId: lastSender,
  );
}

void main() {
  group('Pengguna', () {
    List<String> judul(Konsultasi k) => NotifikasiSumber.untukPengguna(
          uid: 'u1',
          konsultasi: [k],
          edukasi: const [],
        ).map((n) => n.judul).toList();

    test('balasan apoteker menjadi notifikasi', () {
      expect(judul(_k(lastSender: 'apt')), ['Balasan dari apoteker']);
    });

    test('pesan sendiri tidak menjadi notifikasi', () {
      expect(
        judul(_k(status: KonsultasiStatus.menunggu, lastSender: 'u1')),
        isEmpty,
      );
    });

    test('konsultasi diambil dan selesai', () {
      expect(
        judul(_k(lastSender: 'u1', updatedAt: DateTime(2026, 12, 15, 9, 5))),
        ['Konsultasi Anda diambil apoteker'],
      );
      expect(
        judul(_k(status: KonsultasiStatus.selesai)),
        ['Konsultasi selesai'],
      );
    });
  });

  group('Apoteker', () {
    List<String> judul({
      List<Konsultasi> antrean = const [],
      List<Konsultasi> ditangani = const [],
      Map<String, StokObat> stok = const {},
    }) {
      return NotifikasiSumber.untukApoteker(
        uid: 'apt',
        antrean: antrean,
        ditangani: ditangani,
        stok: stok,
        now: _now,
      ).map((n) => n.judul).toList();
    }

    test('antrean menjadi notifikasi', () {
      expect(
        judul(antrean: [_k(status: KonsultasiStatus.menunggu)]),
        ['Konsultasi baru menunggu'],
      );
    });

    test('konsultasi yang baru diambil tidak dihitung pesan baru', () {
      final baruDiambil = _k(
        lastSender: 'u1',
        lastMessageAt: DateTime(2026, 12, 15, 9),
        updatedAt: DateTime(2026, 12, 15, 9, 5),
      );
      expect(judul(ditangani: [baruDiambil]), isEmpty);
    });

    test('pesan baru dari Pengguna menjadi notifikasi', () {
      final t = DateTime(2026, 12, 15, 9, 30);
      expect(
        judul(ditangani: [_k(lastSender: 'u1', lastMessageAt: t, updatedAt: t)]),
        ['Pesan baru dari Budi'],
      );
    });

    test('ringkasan stok hanya muncul jika ada masalah', () {
      const aman = StokObat(
        obatId: 'o1',
        batches: const [
          Batch(id: 'a', nomorLot: 'A', kedaluwarsa: 20280101, jumlah: 50),
        ],
      );
      const bermasalah = StokObat(
        obatId: 'o2',
        batches: const [
          Batch(id: 'b', nomorLot: 'B', kedaluwarsa: 20261101, jumlah: 50),
        ],
      );
      expect(judul(stok: {'o1': aman}), isEmpty);
      expect(
        judul(stok: {'o1': aman, 'o2': bermasalah}),
        ['Ada batch kedaluwarsa di stok'],
      );
    });
  });
}