import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:silog_app/data/layanan_lokasi.dart';
import 'package:silog_app/model/barang.dart';
import 'package:silog_app/model/gudang.dart';
import 'package:silog_app/model/pengiriman.dart';

void main() {
  test('LayananLokasi jarakMeter calculates realistic distance', () {
    final layanan = LayananLokasi();
    // Gudang Bandung (-6.8842, 107.5731) -> Alun-alun Bandung (-6.9218, 107.6070)
    final jarak = layanan.jarakMeter(-6.8842, 107.5731, -6.9218, 107.6070);
    expect(jarak, greaterThan(4500));
    expect(jarak, lessThan(6500));
  });

  test('Pengiriman records Diterima coordinates and proof photo bytes', () {
    final p = Pengiriman.baru(
      resi: 'SLG-2026-0099',
      asal: Gudang(kode: 'GD-BDG', nama: 'Gudang Bandung', kota: 'Bandung'),
      kotaTujuan: 'Jakarta',
      barang: Barang(kode: 'B-01', nama: 'Paket Uji', hargaSatuan: 10000),
      jumlah: 2,
    );

    p.ubahStatus('Diterima');
    p.latDiterima = -6.2088;
    p.lonDiterima = 106.8456;
    p.fotoBuktiBytes = Uint8List.fromList([1, 2, 3]);
    p.namaFotoBukti = 'bukti.jpg';

    expect(p.status, 'Diterima');
    expect(p.latDiterima, -6.2088);
    expect(p.fotoBuktiBytes?.length, 3);
  });
}
