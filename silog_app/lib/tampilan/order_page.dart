import 'package:flutter/material.dart';
import '../data/order_api.dart';
import '../model/order.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _repo = OrderSyncRepository();
  late Future<List<Order>> _future;

  // Tugas 1: Pencarian order di sisi aplikasi berdasarkan judul
  final _cariCtrl = TextEditingController();
  bool _modeCari = false;
  String _kataCari = '';

  @override
  void initState() {
    super.initState();
    _future = _repo.ambilDenganCadangan();
  }

  @override
  void dispose() {
    _cariCtrl.dispose();
    _repo.tutup();
    super.dispose();
  }

  Future<void> _muatUlang() async {
    setState(() => _future = _repo.ambilDenganCadangan());
  }

  Future<void> _kirimContoh() async {
    try {
      final hasil = await _repo.api.kirimOrder(Order(
        idPelanggan: 7,
        judul: 'Order pengiriman Bandung - Surabaya',
        keterangan: '3 koli, berat total 42 kg, layanan reguler',
      ));
      debugPrint('POST /posts -> Status 201 Created, id=${hasil.id}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order terkirim dengan id ${hasil.id}')),
      );
    } on GagalApi catch (e) {
      debugPrint('POST /posts gagal: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  /// Tugas 2: Uji pembaruan order (PUT) melalui dialog edit
  Future<void> _perbaruiOrder(Order order) async {
    final judulCtrl = TextEditingController(text: order.judul);
    final ketCtrl = TextEditingController(text: order.keterangan);
    final simpan = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Perbarui Order #${order.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: judulCtrl,
              decoration: const InputDecoration(labelText: 'Judul Order'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: ketCtrl,
              decoration: const InputDecoration(labelText: 'Keterangan'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan PUT'),
          ),
        ],
      ),
    );
    if (simpan != true) {
      judulCtrl.dispose();
      ketCtrl.dispose();
      return;
    }
    final judulBaru = judulCtrl.text.trim();
    final ketBaru = ketCtrl.text.trim();
    judulCtrl.dispose();
    ketCtrl.dispose();
    try {
      final diperbarui = await _repo.api.perbaruiOrder(order.salinDengan(
        judul: judulBaru,
        keterangan: ketBaru,
      ));
      debugPrint('PUT /posts/${order.id} -> Status 200 OK, $diperbarui');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${diperbarui.id} berhasil diperbarui (PUT)')),
      );
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal PUT: $e')));
    }
  }

  /// Tugas 2: Uji penghapusan order (DELETE)
  Future<void> _hapusOrder(Order order) async {
    if (order.id == null) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Order'),
        content: Text('Hapus Order #${order.id} dari layanan web?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus DELETE'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await _repo.api.hapusOrder(order.id!);
      debugPrint('DELETE /posts/${order.id} -> Status 200 OK');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.id} berhasil dihapus (DELETE)')),
      );
    } on GagalApi catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal DELETE: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order dari Layanan Web'),
        actions: [
          IconButton(
            icon: Icon(_modeCari ? Icons.close : Icons.search),
            tooltip: 'Cari Order',
            onPressed: () {
              setState(() {
                _modeCari = !_modeCari;
                if (!_modeCari) {
                  _cariCtrl.clear();
                  _kataCari = '';
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: _muatUlang,
          ),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final semua = snapshot.data ?? [];
          if (semua.isEmpty) {
            return const Center(child: Text('Belum ada order yang tercatat'));
          }

          final data = _kataCari.isEmpty
              ? semua
              : semua
                  .where((o) =>
                      o.judul.toLowerCase().contains(_kataCari.toLowerCase()))
                  .toList();

          return Column(
            children: [
              if (_repo.pesanPeringatan != null)
                MaterialBanner(
                  content: Text(_repo.pesanPeringatan!),
                  leading: const Icon(Icons.offline_bolt, color: Colors.orange),
                  actions: [
                    TextButton(
                      onPressed: _muatUlang,
                      child: const Text('Coba Ulang'),
                    ),
                  ],
                ),
              if (_modeCari)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: TextField(
                    controller: _cariCtrl,
                    decoration: InputDecoration(
                      hintText: 'Cari judul order...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _cariCtrl.clear();
                          setState(() => _kataCari = '');
                        },
                      ),
                    ),
                    onChanged: (v) => setState(() => _kataCari = v.trim()),
                  ),
                ),
              Expanded(
                child: data.isEmpty
                    ? const Center(
                        child: Text('Tidak ada order yang sesuai pencarian'))
                    : RefreshIndicator(
                        onRefresh: _muatUlang,
                        child: ListView.separated(
                          itemCount: data.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final o = data[i];
                            return ListTile(
                              leading: CircleAvatar(child: Text('${o.id}')),
                              title: Text(o.judul,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(o.keterangan,
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Plg ${o.idPelanggan}'),
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                    tooltip: 'Perbarui (PUT)',
                                    onPressed: () => _perbaruiOrder(o),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    tooltip: 'Hapus (DELETE)',
                                    onPressed: () => _hapusOrder(o),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _kirimContoh,
        icon: const Icon(Icons.cloud_upload),
        label: const Text('Kirim Order'),
      ),
    );
  }
}
