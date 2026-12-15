/// Kumpulan validator untuk `TextFormField`.
///
/// Setiap fungsi mengembalikan `null` jika valid, atau pesan error
/// berbahasa Indonesia jika tidak valid.
/// 
library;
import '../models/apotek_draft.dart';
import '../models/batch.dart';
import '../models/edukasi_draft.dart';
import '../models/konsultasi.dart';
import '../models/obat_draft.dart';
import '../models/stok_obat.dart';
import '../models/transaksi_stok.dart';

abstract final class Validators {
  static final RegExp _emailRegex =
      RegExp(r'^[\w.+\-]+@([\w\-]+\.)+[A-Za-z]{2,}$');

  static String? nama(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama wajib diisi.';
    if (text.length < 2) return 'Nama minimal 2 karakter.';
    if (text.length > 50) return 'Nama maksimal 50 karakter.';
    return null;
  }
  static String? namaObat(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama obat wajib diisi.';
    if (text.length < 2) return 'Nama obat minimal 2 karakter.';
    if (text.length > ObatLimits.nama) {
      return 'Nama obat maksimal ${ObatLimits.nama} karakter.';
    }
    return null;
  }
    static String? namaApotek(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama apotek wajib diisi.';
    if (text.length < 2) return 'Nama apotek minimal 2 karakter.';
    if (text.length > ApotekLimits.nama) {
      return 'Nama apotek maksimal ${ApotekLimits.nama} karakter.';
    }
    return null;
  }
    static String? nomorLot(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nomor lot wajib diisi.';
    if (text.length > 50) return 'Nomor lot maksimal 50 karakter.';
    return null;
  }

  static String? jumlahStok(String? value) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null) return 'Masukkan angka bulat.';
    if (number <= 0) return 'Jumlah harus lebih dari 0.';
    if (number > StokConfig.maxJumlah) return 'Jumlah terlalu besar.';
    return null;
  }

  /// Validator alasan/keterangan transaksi stok.
  static String? Function(String?) alasanStok({required bool wajib}) {
    return (value) {
      final text = value?.trim() ?? '';
      if (wajib && text.length < TransaksiLimits.alasanMin) {
        return 'Alasan wajib diisi (minimal ${TransaksiLimits.alasanMin} '
            'karakter).';
      }
      if (text.length > TransaksiLimits.alasan) {
        return 'Maksimal ${TransaksiLimits.alasan} karakter.';
      }
      return null;
    };
  }

  static String? alamatApotek(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Alamat wajib diisi.';
    if (text.length < 5) return 'Alamat minimal 5 karakter.';
    if (text.length > ApotekLimits.alamat) {
      return 'Alamat maksimal ${ApotekLimits.alamat} karakter.';
    }
    return null;
  }

  static String? judulEdukasi(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Judul wajib diisi.';
    if (text.length < 3) return 'Judul minimal 3 karakter.';
    if (text.length > EdukasiLimits.judul) {
      return 'Judul maksimal ${EdukasiLimits.judul} karakter.';
    }
    return null;
  }

  static String? isiEdukasi(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Isi artikel wajib diisi.';
    if (text.length < 10) return 'Isi artikel minimal 10 karakter.';
    if (text.length > EdukasiLimits.isi) {
      return 'Isi artikel maksimal ${EdukasiLimits.isi} karakter.';
    }
    return null;
  }

  static String? topikKonsultasi(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Topik wajib diisi.';
    if (text.length < 3) return 'Topik minimal 3 karakter.';
    if (text.length > KonsultasiLimits.topik) {
      return 'Topik maksimal ${KonsultasiLimits.topik} karakter.';
    }
    return null;
  }

  static String? pesanKonsultasi(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Pesan tidak boleh kosong.';
    if (text.length > KonsultasiLimits.pesan) {
      return 'Pesan maksimal ${KonsultasiLimits.pesan} karakter.';
    }
    return null;
  }

  /// Validator untuk field opsional yang hanya dibatasi panjangnya.
  static String? Function(String?) optionalMaxLength(int max, String label) {
    return (value) {
      if ((value?.trim().length ?? 0) > max) {
        return '$label maksimal $max karakter.';
      }
      return null;
    };
  }
  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email wajib diisi.';
    if (!_emailRegex.hasMatch(text)) return 'Format email tidak valid.';
    return null;
  }

  /// Untuk halaman login: hanya memastikan tidak kosong, agar akun lama
  /// dengan aturan password berbeda tetap bisa masuk.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    return null;
  }

  /// Untuk password baru (register): min. 8 karakter, ada huruf dan angka.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi.';
    if (value.length < 8) return 'Password minimal 8 karakter.';
    if (!RegExp('[A-Za-z]').hasMatch(value)) {
      return 'Password harus mengandung huruf.';
    }
    if (!RegExp('[0-9]').hasMatch(value)) {
      return 'Password harus mengandung angka.';
    }
    return null;
  }

  /// Membuat validator konfirmasi password. [original] dipanggil saat
  /// validasi agar selalu membandingkan dengan isi terbaru.
  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) {
        return 'Konfirmasi password wajib diisi.';
      }
      if (value != original()) return 'Konfirmasi password tidak sama.';
      return null;
    };
  }

  static String? hargaObat(String? value) {
    final angka = int.tryParse((value ?? '').trim());
    if (angka == null) return 'Masukkan angka bulat, tanpa titik atau koma.';
    if (angka <= 0) return 'Harga harus lebih dari 0.';
    if (angka > HargaLimits.maks) return 'Harga terlalu besar.';
    return null;
  }

  static String? penerima(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 2) return 'Nama penerima minimal 2 karakter.';
    if (v.length > 80) return 'Nama penerima maksimal 80 karakter.';
    return null;
  }

  static String? teleponPesanan(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^(\+62|62|0)\d{8,13}$').hasMatch(v)) {
      return 'Masukkan nomor telepon yang valid, contoh 081234567890.';
    }
    return null;
  }

  static String? alamatPengiriman(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 10) {
      return 'Tulis alamat selengkapnya (jalan, nomor, kelurahan).';
    }
    if (v.length > 300) return 'Alamat maksimal 300 karakter.';
    return null;
  }

  static String? catatanPesanan(String? value) {
    if ((value ?? '').trim().length > 200) {
      return 'Catatan maksimal 200 karakter.';
    }
    return null;
  }
  
    /// Alasan pembatalan atau penolakan pesanan.
  static String? alasanPesanan(String? value) {
    final v = (value ?? '').trim();
    if (v.length < 3) return 'Alasan wajib diisi (minimal 3 karakter).';
    if (v.length > 200) return 'Alasan maksimal 200 karakter.';
    return null;
  }
}