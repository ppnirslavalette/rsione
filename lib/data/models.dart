import 'package:flutter/foundation.dart';

@immutable
class AttendanceRecord {
  const AttendanceRecord({
    required this.date,
    required this.type,
    required this.time,
    required this.status,
    this.location,
  });

  final DateTime date;
  final String type;
  final String time;
  final String status;
  final String? location;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      date:
          DateTime.tryParse('${json['tanggal'] ?? json['date'] ?? ''}') ??
          DateTime.now(),
      type:
          '${json['jenis_absensi'] ?? json['tipe_absensi'] ?? json['jenis'] ?? 'Absensi'}',
      time: '${json['jam_masuk'] ?? json['waktu'] ?? json['time'] ?? '--:--'}',
      status:
          '${json['status_kehadiran'] ?? json['status_absensi'] ?? json['status'] ?? 'Tercatat'}',
      location: json['lokasi']?.toString(),
    );
  }
}

@immutable
class WorkShift {
  const WorkShift({
    required this.date,
    required this.shift,
    required this.start,
    required this.end,
    required this.status,
  });

  final DateTime date;
  final String shift;
  final String start;
  final String end;
  final String status;

  factory WorkShift.fromJson(Map<String, dynamic> json) {
    return WorkShift(
      date: DateTime.tryParse('${json['tanggal'] ?? ''}') ?? DateTime.now(),
      shift: '${json['nama_shift'] ?? json['shift'] ?? 'Jadwal'}',
      start: '${json['jam_mulai'] ?? '--:--'}',
      end: '${json['jam_selesai'] ?? '--:--'}',
      status: '${json['status_hari'] ?? json['status'] ?? 'Terjadwal'}',
    );
  }
}

@immutable
class DutyAssignment {
  const DutyAssignment({
    required this.id,
    required this.title,
    required this.destination,
    required this.dateRange,
    required this.status,
  });

  final String id;
  final String title;
  final String destination;
  final String dateRange;
  final String status;

  factory DutyAssignment.fromJson(Map<String, dynamic> json) {
    return DutyAssignment(
      id: '${json['id_penugasan'] ?? json['id'] ?? '-'}',
      title: '${json['jenis_penugasan'] ?? json['jenis'] ?? 'Penugasan'}',
      destination: '${json['lokasi_tujuan'] ?? json['tujuan'] ?? '-'}',
      dateRange:
          '${json['tanggal_mulai'] ?? ''} - ${json['tanggal_selesai'] ?? ''}',
      status: '${json['status'] ?? 'Diproses'}',
    );
  }
}

@immutable
class VoucherItem {
  const VoucherItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.location,
    required this.status,
  });

  final String id;
  final String name;
  final int quantity;
  final String location;
  final String status;

  factory VoucherItem.fromJson(Map<String, dynamic> json) {
    return VoucherItem(
      id: '${json['voucher_id'] ?? json['id_jenis_voucher'] ?? json['id'] ?? '-'}',
      name: '${json['jenis_voucher'] ?? json['nama'] ?? 'Voucher'}',
      quantity:
          int.tryParse('${json['jumlah'] ?? json['totalvoucher'] ?? 0}') ?? 0,
      location: '${json['lokasi'] ?? json['nama_unit'] ?? '-'}',
      status: '${json['status'] ?? 'Tersedia'}',
    );
  }
}

@immutable
class EmployeeProfile {
  const EmployeeProfile({
    required this.name,
    required this.employeeId,
    required this.email,
    required this.unit,
    this.role = 'Pegawai',
  });

  final String name;
  final String employeeId;
  final String email;
  final String unit;
  final String role;

  factory EmployeeProfile.fromJson(Map<String, dynamic> json) {
    return EmployeeProfile(
      name: '${json['nama_pegawai'] ?? json['nama'] ?? 'Pegawai'}',
      employeeId: '${json['id_pegawai'] ?? json['nip'] ?? '-'}',
      email: '${json['email_pegawai'] ?? json['email'] ?? '-'}',
      unit: '${json['nama_unit'] ?? json['nama_subunit'] ?? '-'}',
      role: '${json['jabatan'] ?? json['role'] ?? 'Pegawai'}',
    );
  }
}

/// Mengurai respons yang mungkin berupa object langsung atau list bernama.
List<Map<String, dynamic>> jsonRows(dynamic value) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
  if (value is Map) {
    final map = Map<String, dynamic>.from(value);
    for (final key in ['data', 'result', 'rows', 'items', 'list']) {
      final nested = map[key];
      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return [map];
  }
  return const [];
}

Map<String, dynamic> jsonObject(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  final rows = jsonRows(value);
  return rows.isEmpty ? <String, dynamic>{} : rows.first;
}
