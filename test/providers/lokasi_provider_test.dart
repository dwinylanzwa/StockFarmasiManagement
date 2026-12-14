import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halobat/models/koordinat.dart';
import 'package:halobat/models/lokasi_state.dart';
import 'package:halobat/providers/current_user_provider.dart';
import 'package:halobat/providers/lokasi_provider.dart';
import 'package:halobat/services/lokasi_service.dart';

class _FakeLokasiService implements LokasiService {
  Object? hasil;

  @override
  Future<Koordinat> ambilLokasi() async {
    final h = hasil;
    if (h is LokasiException) throw h;
    return h! as Koordinat;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container(_FakeLokasiService service) {
  final container = ProviderContainer(
    overrides: [
      lokasiServiceProvider.overrideWithValue(service),
      currentUserProvider.overrideWith((ref) => null),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('awalnya belum diminta', () {
    final container = _container(_FakeLokasiService());
    expect(container.read(lokasiPenggunaProvider), isA<LokasiBelumDiminta>());
  });

  test('berhasil menjadi tersedia dengan koordinat dari service', () async {
    final service = _FakeLokasiService()
      ..hasil = const Koordinat(3.5952, 98.6722);
    final container = _container(service);

    await container.read(lokasiPenggunaProvider.notifier).perbarui();

    final state = container.read(lokasiPenggunaProvider);
    expect(state, isA<LokasiTersedia>());
    expect((state as LokasiTersedia).koordinat, const Koordinat(3.5952, 98.6722));
  });

  test('gagal menjadi bermasalah dengan penyebab yang sama', () async {
    final service = _FakeLokasiService()
      ..hasil = const LokasiException(LokasiMasalah.ditolakPermanen);
    final container = _container(service);

    await container.read(lokasiPenggunaProvider.notifier).perbarui();

    final state = container.read(lokasiPenggunaProvider);
    expect(state, isA<LokasiBermasalah>());
    expect((state as LokasiBermasalah).masalah, LokasiMasalah.ditolakPermanen);
  });
}