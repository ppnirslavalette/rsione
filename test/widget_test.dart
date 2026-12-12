import 'package:flutter_test/flutter_test.dart';
import 'package:rsione/data/models.dart';
import 'package:rsione/data/repository.dart';

void main() {
  group('DemoRepository', () {
    test('login menolak kredensial kosong', () async {
      final repo = DemoRepository();
      expect(() => repo.login('', ''), throwsA(isA<Exception>()));
    });

    test('login demo berhasil dengan kredensial terisi', () async {
      final repo = DemoRepository();
      final profile = await repo.login('pegawai', 'rahasia');
      expect(profile.name, isNotEmpty);
      expect(repo.isDemo, isTrue);
    });

    test('check-in demo mengembalikan status sukses', () async {
      final repo = DemoRepository();
      final result = await repo.checkIn(const {});
      expect('${result['status']}', 'success');
    });
  });

  group('jsonRows', () {
    test('membaca list langsung', () {
      final rows = jsonRows([
        {'a': 1},
        {'a': 2},
      ]);
      expect(rows.length, 2);
    });

    test('membaca list bersarang pada key data', () {
      final rows = jsonRows({
        'data': [
          {'a': 1},
        ],
      });
      expect(rows.length, 1);
      expect(rows.first['a'], 1);
    });

    test('nilai tak dikenal menghasilkan list kosong', () {
      expect(jsonRows('bukan json'), isEmpty);
    });
  });

  group('AttendanceRecord', () {
    test('memakai fallback saat field tidak lengkap', () {
      final record = AttendanceRecord.fromJson(const {});
      expect(record.type, isNotEmpty);
      expect(record.time, isNotEmpty);
    });
  });
}
