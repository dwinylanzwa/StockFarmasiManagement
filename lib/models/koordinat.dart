import 'package:equatable/equatable.dart';

/// Titik lokasi sederhana (derajat). Sengaja tidak bergantung pada
/// package peta atau GPS.
class Koordinat extends Equatable {
  const Koordinat(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  List<Object?> get props => [latitude, longitude];
}