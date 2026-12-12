import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import 'models.dart';

/// Galat API yang dapat ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Klien HTTP untuk backend RSL One.
///
/// Catatan: skema request/response sebagian berasal dari string aplikasi
/// Android asli; ketidakpastian ditangani dengan validasi dan pesan galat
/// yang jelas, bukan dengan menebak diam-diam.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _token;

  String? get token => _token;

  void setToken(String? token) => _token = token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    // Header kredensial yang dipakai aplikasi asli untuk endpoint token.
    ...?_basicAuth,
  };

  Map<String, String>? _basicAuth;

  void setBasicCredentials(String name, String password) {
    _basicAuth = {
      AppConfig.headerName: name,
      AppConfig.headerPassword: password,
    };
  }

  void clearAuth() {
    _token = null;
    _basicAuth = null;
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.baseUrl}$path').replace(queryParameters: query);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);

    final http.StreamedResponse streamed;
    try {
      streamed = await _client.send(request).timeout(timeout);
    } on Exception catch (e) {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda. ($e)',
      );
    }

    final responseBody = await streamed.stream.bytesToString();
    dynamic decoded;
    if (responseBody.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(responseBody);
      } on FormatException {
        decoded = responseBody;
      }
    }

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      final message = decoded is Map
          ? '${decoded['message'] ?? decoded['error'] ?? decoded['pesan'] ?? ''}'
          : '';
      throw ApiException(
        message.isNotEmpty
            ? message
            : 'Permintaan gagal (HTTP ${streamed.statusCode}).',
        statusCode: streamed.statusCode,
      );
    }
    return decoded;
  }

  Future<Map<String, dynamic>> login(String name, String password) async {
    setBasicCredentials(name, password);
    final data = await _send('POST', '/userhc/token');
    final map = jsonObject(data);
    final token = '${map['token'] ?? map['access_token'] ?? map['data'] ?? ''}';
    if (token.isNotEmpty && token != 'null') {
      setToken(token);
    }
    return map;
  }

  Future<Map<String, dynamic>> verifyMfa(
    String challengeToken,
    String otp,
  ) async {
    final data = await _send(
      'POST',
      '/userhc/verify-mfa',
      body: {'challenge_token': challengeToken, 'otp': otp},
    );
    final map = jsonObject(data);
    final token = '${map['token'] ?? map['access_token'] ?? ''}';
    if (token.isNotEmpty && token != 'null') {
      setToken(token);
    }
    return map;
  }

  Future<EmployeeProfile> profile() async {
    final data = await _send('GET', '/userhc/informasi-pribadi/diri');
    return EmployeeProfile.fromJson(jsonObject(data));
  }

  Future<Map<String, dynamic>> todayAttendance() async {
    final data = await _send('GET', '/userhc/absensi/today');
    return jsonObject(data);
  }

  Future<List<AttendanceRecord>> attendanceHistory({
    String? month,
    int limit = 100,
  }) async {
    final data = await _send(
      'GET',
      '/userhc/absensi/riwayat',
      query: {'bulan': ?month, 'limit': '$limit'},
    );
    return jsonRows(data).map(AttendanceRecord.fromJson).toList();
  }

  Future<Map<String, dynamic>> checkIn(Map<String, dynamic> payload) async {
    final data = await _send('POST', '/userhc/absensi/check-in', body: payload);
    return jsonObject(data);
  }

  Future<Map<String, dynamic>> checkInExtra(
    Map<String, dynamic> payload,
  ) async {
    final data = await _send('POST', '/userhc/absensi/ekstra', body: payload);
    return jsonObject(data);
  }

  Future<Map<String, dynamic>> registerFace({
    required String employeeId,
    required List<String> samplesBase64,
    required List<double> embedding,
  }) async {
    final data = await _send(
      'POST',
      '/userhc/faceAdd',
      body: {
        'id_pegawai': employeeId,
        'foto': samplesBase64,
        'embedding': embedding,
      },
    );
    return jsonObject(data);
  }

  Future<List<WorkShift>> schedule({required String period}) async {
    final data = await _send(
      'GET',
      '/userhc/jadwal/lihat',
      query: {'periode': period},
    );
    return jsonRows(data).map(WorkShift.fromJson).toList();
  }

  Future<List<WorkShift>> myScheduleRequests() async {
    final data = await _send('GET', '/userhc/jadwal/approval/list');
    return jsonRows(data).map(WorkShift.fromJson).toList();
  }

  Future<Map<String, dynamic>> submitScheduleRequest(
    Map<String, dynamic> payload,
  ) async {
    final data = await _send('POST', '/userhc/jadwal/ajukan', body: payload);
    return jsonObject(data);
  }

  Future<Map<String, dynamic>> decideSchedule(
    String id, {
    required bool approve,
    String? note,
  }) async {
    final data = await _send(
      'POST',
      '/userhc/jadwal/approval',
      body: {
        'id_detail': id,
        'approve': approve,
        'catatan_approval': note ?? '',
      },
    );
    return jsonObject(data);
  }

  Future<List<DutyAssignment>> dutyAssignments() async {
    final data = await _send('GET', '/userhc/penugasan/aktif');
    return jsonRows(data).map(DutyAssignment.fromJson).toList();
  }

  Future<List<DutyAssignment>> dutyHistory() async {
    final data = await _send('GET', '/userhc/penugasan/dinas-luar');
    return jsonRows(data).map(DutyAssignment.fromJson).toList();
  }

  Future<List<VoucherItem>> vouchers() async {
    final data = await _send('GET', '/userhc/voucher');
    return jsonRows(data).map(VoucherItem.fromJson).toList();
  }

  Future<List<VoucherItem>> voucherHistory() async {
    final data = await _send('GET', '/userhc/voucher/riwayat');
    return jsonRows(data).map(VoucherItem.fromJson).toList();
  }

  Future<Map<String, dynamic>> claimVoucher(String voucherId) async {
    final data = await _send(
      'POST',
      '/userhc/voucher/claim',
      body: {'voucher_id': voucherId},
    );
    return jsonObject(data);
  }

  // --- Endpoint V1.3 (ditemukan pada APK com.ihcnsm.karyaone V1.3) ---

  /// Cek/kelola akses pegawai ke aplikasi Homecare IHC (HCGA).
  Future<Map<String, dynamic>> hcgaAccess() async {
    final data = await _send('GET', '/userhc/penugasan/akseshcga');
    return jsonObject(data);
  }

  /// Daftar master shift (untuk form pengajuan/ubah jadwal).
  Future<List<Map<String, dynamic>>> masterShifts() async {
    final data = await _send('GET', '/userhc/jadwal/master-shift');
    return jsonRows(data);
  }

  /// Daftar master kategori onsite (untuk form pengajuan/ubah jadwal).
  Future<List<Map<String, dynamic>>> masterOnsite() async {
    final data = await _send('GET', '/userhc/jadwal/master-onsite');
    return jsonRows(data);
  }

  /// Ajukan perubahan jadwal (draft banyak tanggal sekaligus).
  Future<Map<String, dynamic>> submitScheduleChange(
    Map<String, dynamic> payload,
  ) async {
    final data = await _send('POST', '/userhc/jadwal/ubah/ajukan', body: payload);
    return jsonObject(data);
  }

  /// Daftar pengajuan perubahan jadwal milik pegawai.
  Future<List<Map<String, dynamic>>> scheduleChangeHistory() async {
    final data = await _send('GET', '/userhc/jadwal/ubah/riwayat');
    return jsonRows(data);
  }

  /// Daftar pengajuan perubahan jadwal yang menunggu persetujuan saya.
  Future<List<Map<String, dynamic>>> scheduleChangeApprovals() async {
    final data = await _send('GET', '/userhc/jadwal/ubah/approval');
    return jsonRows(data);
  }

  /// Persetujuan/tolak satu pengajuan perubahan jadwal.
  Future<Map<String, dynamic>> decideScheduleChange(
    String id, {
    required bool approve,
    String? note,
  }) async {
    final data = await _send(
      'POST',
      '/userhc/jadwal/ubah/approval',
      body: {
        'id_detail': id,
        'approve': approve,
        'catatan_approval': note ?? '',
      },
    );
    return jsonObject(data);
  }

  /// Daftar pegawai yang bisa ditugaskan (dinas luar).
  Future<List<Map<String, dynamic>>> assignableEmployees() async {
    final data = await _send('GET', '/userhc/penugasan/pegawai');
    return jsonRows(data);
  }
}
