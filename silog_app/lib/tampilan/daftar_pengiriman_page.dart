import 'package:flutter/material.dart';
import '../data/data_contoh.dart';
import '../main.dart';
import '../model/pengiriman.dart';
import '../widget/kartu_pengiriman.dart';
import 'detail_pengiriman_page.dart';
import 'form_pengiriman_page.dart';
import 'order_page.dart';
import 'peta_armada_page.dart';
import 'pindai_page.dart';
import 'stok_page.dart';

class DaftarPengirimanPage extends StatefulWidget {
  const DaftarPengirimanPage({super.key});

  @override
  State<DaftarPengirimanPage> createState() => _DaftarPengirimanPageState();
}

class _DaftarPengirimanPageState extends State<DaftarPengirimanPage> {
  late List<Pengiriman> _daftar;
  String _filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    _daftar = List<Pengiriman>.from(dataPengiriman);
  }

  List<Pengiriman> get _hasilSaring => _filterStatus == 'Semua'
      ? _daftar
      : _daftar.where((p) => p.status == _filterStatus).toList();

  Future<void> _bukaFormulir() async {
    final hasil = await Navigator.push<Pengiriman>(
      context,
      MaterialPageRoute(
        builder: (_) => FormPengirimanPage(daftarResi: _daftar.map((p) => p.resi).toList()),
      ),
    );

    if (hasil != null) {
      setState(() => _daftar.insert(0, hasil));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pengiriman ${hasil.resi} berhasil ditambahkan')),
      );
    }
  }

  void _hapusPengiriman(Pengiriman pengiriman) {
    setState(() => _daftar.remove(pengiriman));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Pengiriman ${pengiriman.resi} berhasil dihapus')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const opsi = ['Semua', 'Menunggu Pickup', 'Dalam Perjalanan', 'Diterima'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pengiriman'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Pindai Kode Barang',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PindaiPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.map),
            tooltip: 'Posisi Armada',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PetaArmadaPage(daftarPengiriman: _daftar),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download),
            tooltip: 'Order Layanan Web',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrderPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.inventory),
            tooltip: 'Stok Gudang',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StokPage()),
            ),
          ),
          IconButton(
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            tooltip: 'Mode Gelap/Terang',
            onPressed: () => SiLogApp.toggleDarkMode(context),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: opsi.map((o) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(o),
                    selected: _filterStatus == o,
                    onSelected: (_) => setState(() => _filterStatus = o),
                  ),
                );
              }).toList(),
            ),
          ),
          Text('Menampilkan ${_hasilSaring.length} dari ${_daftar.length} data'),
          Expanded(
            child: _hasilSaring.isEmpty
                ? const Center(child: Text('Tidak ada data pengiriman'))
                : ListView.builder(
                    itemCount: _hasilSaring.length,
                    itemBuilder: (context, i) {
                      final item = _hasilSaring[i];
                      return KartuPengiriman(
                        pengiriman: item,
                        onTap: () async {
                          final dihapus = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetailPengirimanPage(pengiriman: item),
                            ),
                          );
                          if (dihapus == true) {
                            _hapusPengiriman(item);
                          } else {
                            setState(() {});
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaFormulir,
        icon: const Icon(Icons.add),
        label: const Text('Pengiriman Baru'),
      ),
    );
  }
}
