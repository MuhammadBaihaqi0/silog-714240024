import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

import '../model/order.dart';

class GagalApi implements Exception {
  final String pesan;
  final int? kode;
  GagalApi(this.pesan, {this.kode});
  @override
  String toString() => pesan;
}

class OrderApi {
  static const _basis = 'https://jsonplaceholder.typicode.com';
  static const _batasWaktu = Duration(seconds: 12);

  final http.Client _client;
  final String basis;

  OrderApi({http.Client? client, String? basis})
      : _client = client ?? http.Client(),
        basis = basis ?? _basis;

  GagalApi _tanganiStatus(int statusCode, String aksi) {
    if (statusCode == 404) {
      return GagalApi('Data order tidak ditemukan', kode: 404);
    } else if (statusCode == 400) {
      return GagalApi('Permintaan $aksi tidak sah (400)', kode: 400);
    } else if (statusCode == 401) {
      return GagalApi('Akses ditolak, silakan masuk kembali (401)', kode: 401);
    } else if (statusCode >= 500) {
      return GagalApi('Server sedang bermasalah, coba beberapa saat lagi',
          kode: statusCode);
    }
    return GagalApi('Permintaan ditolak server', kode: statusCode);
  }

  Future<T> _jalankan<T>(Future<T> Function() aksi, String konteks) async {
    try {
      return await aksi();
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on http.ClientException {
      throw GagalApi('Tidak ada koneksi internet saat $konteks');
    } on TimeoutException {
      throw GagalApi('Waktu tunggu habis saat $konteks');
    } on FormatException {
      throw GagalApi('Format data dari server tidak sesuai');
    }
  }

  Future<List<Order>> ambilDaftar({int limit = 10}) => _jalankan(() async {
        final url = Uri.parse('$basis/posts?_limit=$limit');
        final res = await _client.get(url).timeout(_batasWaktu);
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as List<dynamic>;
          return data
              .map((e) => Order.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        throw _tanganiStatus(res.statusCode, 'mengambil daftar order');
      }, 'mengambil daftar order');

  Future<Order> kirimOrder(Order order) => _jalankan(() async {
        final url = Uri.parse('$basis/posts');
        final res = await _client
            .post(
              url,
              headers: {'Content-Type': 'application/json; charset=UTF-8'},
              body: jsonEncode(order.toJson()),
            )
            .timeout(_batasWaktu);
        if (res.statusCode == 201 || res.statusCode == 200) {
          return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
        }
        throw _tanganiStatus(res.statusCode, 'mengirim order');
      }, 'mengirim order');

  /// Tugas 2: Memperbarui data order melalui metode PUT
  Future<Order> perbaruiOrder(Order order) => _jalankan(() async {
        if (order.id == null) {
          throw GagalApi('ID order wajib ada untuk pembaruan data');
        }
        final url = Uri.parse('$basis/posts/${order.id}');
        final payload = <String, dynamic>{'id': order.id, ...order.toJson()};
        final res = await _client
            .put(
              url,
              headers: {'Content-Type': 'application/json; charset=UTF-8'},
              body: jsonEncode(payload),
            )
            .timeout(_batasWaktu);
        if (res.statusCode == 200) {
          return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
        }
        throw _tanganiStatus(res.statusCode, 'memperbarui order');
      }, 'memperbarui order');

  /// Tugas 2: Menghapus data order melalui metode DELETE
  Future<void> hapusOrder(int id) => _jalankan(() async {
        final url = Uri.parse('$basis/posts/$id');
        final res = await _client.delete(url).timeout(_batasWaktu);
        if (res.statusCode == 200 || res.statusCode == 204) {
          return;
        }
        throw _tanganiStatus(res.statusCode, 'menghapus order');
      }, 'menghapus order');

  void tutup() => _client.close();
}

/// Tahap F: Cache penyimpanan lokal Sembast untuk sinkronisasi cadangan offline
class OrderCache {
  Database? _db;
  final _store = intMapStoreFactory.store('orders');

  Future<Database> get _database async {
    if (_db != null) return _db!;
    if (kIsWeb) {
      _db = await databaseFactoryWeb.openDatabase('silog.db');
    } else {
      final dir = await getApplicationDocumentsDirectory();
      _db = await databaseFactoryIo.openDatabase('${dir.path}/silog.db');
    }
    return _db!;
  }

  Future<void> simpanSemua(List<Order> daftar) async {
    final db = await _database;
    await db.transaction((txn) async {
      await _store.delete(txn);
      for (final order in daftar) {
        await _store.add(txn, order.toMap());
      }
    });
  }

  Future<List<Order>> ambilSemua() async {
    final db = await _database;
    final rekaman = await _store.find(db);
    return rekaman.map((r) => Order.fromMap(r.value)).toList();
  }
}

/// Tahap F: Pola pengambilan data layanan web dengan cadangan lokal Sembast
class OrderSyncRepository {
  final OrderApi _api;
  final OrderCache _cache;
  String? _pesanPeringatan;

  OrderSyncRepository({OrderApi? api, OrderCache? cache})
      : _api = api ?? OrderApi(),
        _cache = cache ?? OrderCache();

  OrderApi get api => _api;
  String? get pesanPeringatan => _pesanPeringatan;

  Future<List<Order>> ambilDenganCadangan({int limit = 10}) async {
    _pesanPeringatan = null;
    try {
      final daring = await _api.ambilDaftar(limit: limit);
      await _cache.simpanSemua(daring);
      return daring;
    } on GagalApi catch (e) {
      final lokal = await _cache.ambilSemua();
      if (lokal.isEmpty) rethrow;
      _pesanPeringatan = 'Menampilkan data tersimpan. $e';
      return lokal;
    }
  }

  void tutup() => _api.tutup();
}
