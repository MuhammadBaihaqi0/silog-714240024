import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/preferensi.dart';
import '../data/stok_repository.dart';
import '../model/stok.dart';

class PindaiPage extends StatefulWidget {
  const PindaiPage({super.key});

  @override
  State<PindaiPage> createState() => _PindaiPageState();
}

class _PindaiPageState extends State<PindaiPage> {
  final MobileScannerController _kontrol = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final List<String> _hasilPindai = [];
  DateTime _terakhir = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _kontrol.dispose();
    super.dispose();
  }

  /// Tugas 1: Setiap kode yang terbaca menambah 1 unit stok pada gudang aktif
  Future<void> _tambahKeStok(String nilai) async {
    final bagian = nilai.split(';');
    final kodeBarang = bagian.first.trim();
    final namaBarang =
        bagian.length > 1 && bagian[1].trim().isNotEmpty
            ? bagian[1].trim()
            : 'Barang $kodeBarang';

    final gudang = await Preferensi().ambilGudangTerakhir();
    final repo = StokRepository.instance;
    final daftar = await repo.ambilSemua(kodeGudang: gudang);
    final idx = daftar.indexWhere((s) => s.kodeBarang == kodeBarang);

    if (idx >= 0) {
      final ada = daftar[idx];
      await repo.perbarui(ada.salinDengan(jumlah: ada.jumlah + 1));
    } else {
      await repo.simpan(
        Stok(
          kodeBarang: kodeBarang,
          namaBarang: namaBarang,
          kodeGudang: gudang,
          jumlah: 1,
          diperbaruiPada: DateTime.now(),
        ),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Kode terbaca: $nilai (+1 stok gudang $gudang)')),
    );
  }

  void _onDeteksi(BarcodeCapture capture) {
    final sekarang = DateTime.now();
    if (sekarang.difference(_terakhir) < const Duration(milliseconds: 800)) {
      return; // peredam pengulangan
    }
    _terakhir = sekarang;

    for (final kode in capture.barcodes) {
      final nilai = kode.rawValue;
      if (nilai == null || _hasilPindai.contains(nilai)) continue;
      setState(() => _hasilPindai.insert(0, nilai));
      _tambahKeStok(nilai);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pindai Kode Barang'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => _kontrol.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch),
            onPressed: () => _kontrol.switchCamera(),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: MobileScanner(
              controller: _kontrol,
              onDetect: _onDeteksi,
              errorBuilder: (context, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Kamera tidak dapat diakses.\n'
                    'Pastikan izin kamera telah diberikan pada browser.\n'
                    '(${error.errorCode})',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('Barang terpindai: ${_hasilPindai.length}'),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _hasilPindai.length,
              itemBuilder: (context, i) => ListTile(
                leading: const Icon(Icons.qr_code_2),
                title: Text(_hasilPindai[i]),
                subtitle: Text(
                  'Urutan bongkar muat ke-${_hasilPindai.length - i}',
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context, _hasilPindai),
        icon: const Icon(Icons.check),
        label: const Text('Selesai'),
      ),
    );
  }
}
