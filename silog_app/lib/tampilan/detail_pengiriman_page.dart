import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;

  const DetailPengirimanPage({super.key, required this.pengiriman});

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  final _picker = ImagePicker();
  final _layananLokasi = LayananLokasi();
  bool _sedangProsesLokasi = false;

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(child: Text(nilai)),
        ],
      ),
    );
  }

  /// Tugas 2: Ubah status ke Diterima sambil mencatat koordinat GPS/lokasi
  Future<void> _tandaiDiterimaDanCatatLokasi() async {
    setState(() => _sedangProsesLokasi = true);
    try {
      final pos = await _layananLokasi.posisiSekarang();
      if (!mounted) return;
      setState(() {
        if (widget.pengiriman.status != 'Diterima') {
          widget.pengiriman.ubahStatus('Diterima');
        }
        widget.pengiriman.latDiterima = pos.latitude;
        widget.pengiriman.lonDiterima = pos.longitude;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status Diterima dicatat @ '
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
          ),
        ),
      );
    } on LokasiDitolak catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.pesan)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat lokasi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangProsesLokasi = false);
      }
    }
  }

  /// Tugas 3: Ambil atau pilih foto bukti serah terima dengan image_picker
  Future<void> _ambilFotoBukti(ImageSource sumber) async {
    try {
      final XFile? berkas = await _picker.pickImage(
        source: sumber,
        maxWidth: 1200,
        imageQuality: 85,
      );
      if (berkas == null) return;
      final bytes = await berkas.readAsBytes();
      if (!mounted) return;
      setState(() {
        widget.pengiriman.fotoBuktiBytes = bytes;
        widget.pengiriman.namaFotoBukti = berkas.name;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto bukti tersimpan: ${berkas.name}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  // Konfirmasi hapus melalui AlertDialog
  Future<void> _konfirmasiHapus() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Apakah Anda yakin ingin menghapus pengiriman ${widget.pengiriman.resi}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pengiriman;
    final tgl = p.tanggalKirim;

    return Scaffold(
      appBar: AppBar(title: Text(p.resi)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Pengiriman',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Nomor Resi', p.resi),
            _baris('Status', p.status),
            _baris('Gudang Asal', p.asal.nama),
            _baris('Kota Tujuan', p.kotaTujuan),
            _baris('Tanggal Kirim', '${tgl.day}/${tgl.month}/${tgl.year}'),
            if (p.latDiterima != null && p.lonDiterima != null)
              _baris(
                'Koordinat Diterima',
                '${p.latDiterima!.toStringAsFixed(6)}, '
                '${p.lonDiterima!.toStringAsFixed(6)}',
              ),
            const SizedBox(height: 16),
            Text(
              'Rincian Barang',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Kode Barang', p.barang.kode),
            _baris('Nama Barang', p.barang.nama),
            _baris('Berat', '${p.barang.beratKg} kg'),
            _baris('Jumlah', '${p.jumlah} ${p.barang.satuan}'),
            _baris('Nilai Barang', 'Rp${p.nilaiBarang.toStringAsFixed(0)}'),
            const SizedBox(height: 16),
            Text(
              'Serah Terima & Bukti Foto',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            if (p.status != 'Diterima' || p.latDiterima == null) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sedangProsesLokasi
                      ? null
                      : _tandaiDiterimaDanCatatLokasi,
                  icon: _sedangProsesLokasi
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.location_on),
                  label: Text(
                    p.status == 'Diterima'
                        ? 'Catat Koordinat Diterima'
                        : 'Tandai Diterima & Catat Lokasi',
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ambilFotoBukti(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Foto Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _ambilFotoBukti(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Pilih Galeri'),
                  ),
                ),
              ],
            ),
            if (p.fotoBuktiBytes != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  p.fotoBuktiBytes!,
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              if (p.namaFotoBukti != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Berkas: ${p.namaFotoBukti}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Daftar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _konfirmasiHapus,
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text(
                  'Hapus Pengiriman',
                  style: TextStyle(color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
