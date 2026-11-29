import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:silog_app/data/order_api.dart';
import 'package:silog_app/model/order.dart';

void main() {
  group('Order serialization', () {
    test('fromJson handles missing optional fields safely', () {
      final order = Order.fromJson({'id': 5});
      expect(order.id, 5);
      expect(order.idPelanggan, 0);
      expect(order.judul, '(tanpa judul)');
      expect(order.keterangan, '');
    });

    test('toJson maps fields to API contract', () {
      final order = Order(
        id: 10,
        idPelanggan: 7,
        judul: 'Bandung - Surabaya',
        keterangan: '3 koli',
      );
      expect(order.toJson(), {
        'userId': 7,
        'title': 'Bandung - Surabaya',
        'body': '3 koli',
      });
    });
  });

  group('OrderApi', () {
    test('ambilDaftar parses 200 OK list', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/posts');
        expect(req.url.queryParameters['_limit'], '2');
        return http.Response(
          jsonEncode([
            {'id': 1, 'userId': 7, 'title': 'Kargo A', 'body': 'Isi A'},
            {'id': 2, 'userId': 8, 'title': 'Kargo B', 'body': 'Isi B'},
          ]),
          200,
        );
      });

      final api = OrderApi(client: client);
      final daftar = await api.ambilDaftar(limit: 2);
      expect(daftar.length, 2);
      expect(daftar.first.judul, 'Kargo A');
    });

    test('kirimOrder handles 201 Created', () async {
      final client = MockClient((req) async {
        expect(req.method, 'POST');
        return http.Response(
          jsonEncode({'id': 101, 'userId': 7, 'title': 'Baru', 'body': 'Ket'}),
          201,
        );
      });

      final api = OrderApi(client: client);
      final hasil = await api.kirimOrder(
        Order(idPelanggan: 7, judul: 'Baru', keterangan: 'Ket'),
      );
      expect(hasil.id, 101);
    });

    test('perbaruiOrder handles PUT 200 OK', () async {
      final client = MockClient((req) async {
        expect(req.method, 'PUT');
        expect(req.url.path, '/posts/1');
        return http.Response(
          jsonEncode({'id': 1, 'userId': 7, 'title': 'Ubah', 'body': 'Baru'}),
          200,
        );
      });

      final api = OrderApi(client: client);
      final hasil = await api.perbaruiOrder(
        Order(id: 1, idPelanggan: 7, judul: 'Ubah', keterangan: 'Baru'),
      );
      expect(hasil.judul, 'Ubah');
    });

    test('hapusOrder handles DELETE 200 OK', () async {
      final client = MockClient((req) async {
        expect(req.method, 'DELETE');
        expect(req.url.path, '/posts/1');
        return http.Response('{}', 200);
      });

      final api = OrderApi(client: client);
      await expectLater(api.hapusOrder(1), completes);
    });

    test('maps 404, 500, and SocketException to GagalApi', () async {
      final api404 = OrderApi(
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );
      await expectLater(
        api404.ambilDaftar(),
        throwsA(isA<GagalApi>().having((e) => e.kode, 'kode', 404)),
      );

      final api500 = OrderApi(
        client: MockClient((_) async => http.Response('Err', 500)),
      );
      await expectLater(
        api500.ambilDaftar(),
        throwsA(isA<GagalApi>().having((e) => e.kode, 'kode', 500)),
      );

      final apiOffline = OrderApi(
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        apiOffline.ambilDaftar(),
        throwsA(isA<GagalApi>()
            .having((e) => e.pesan, 'pesan', 'Tidak ada koneksi internet')),
      );
    });
  });
}
