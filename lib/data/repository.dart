import 'api_client.dart';
import 'models.dart';

/// Kontrak data yang dipakai lapisan UI.
abstract class AppRepository {
  bool get isDemo;
  String? get token;
  Future<EmployeeProfile> login(String name, String password, {String? otp});
  bool get requiresMfa;
  String? get pendingChallenge;
  Future<EmployeeProfile?> restoreSession();
  Future<void> logout();
  Future<Map<String, dynamic>> todayAttendance();
  Future<List<AttendanceRecord>> attendanceHistory({
    String? month,
    int limit = 100,
  });
  Future<Map<String, dynamic>> checkIn(
    Map<String, dynamic> payload, {
    bool extra = false,
  });
  Future<List<WorkShift>> schedule({required String period});
  Future<List<WorkShift>> scheduleRequests();
  Future<Map<String, dynamic>> submitScheduleRequest(
    Map<String, dynamic> payload,
  );
  Future<List<DutyAssignment>> dutyAssignments();
  Future<List<VoucherItem>> vouchers();
  Future<List<VoucherItem>> voucherHistory();
  Future<Map<String, dynamic>> claimVoucher(String id);

  // --- V1.3: fitur baru ditemukan pada APK terbaru ---
  Future<Map<String, dynamic>> hcgaAccess();
  Future<List<Map<String, dynamic>>> masterShifts();
  Future<List<Map<String, dynamic>>> masterOnsite();
  Future<Map<String, dynamic>> submitScheduleChange(
    Map<String, dynamic> payload,
  );
  Future<List<Map<String, dynamic>>> scheduleChangeHistory();
  Future<List<Map<String, dynamic>>> scheduleChangeApprovals();
  Future<Map<String, dynamic>> decideScheduleChange(
    String id, {
    required bool approve,
    String? note,
  });
  Future<List<Map<String, dynamic>>> assignableEmployees();
}

/// Repositori produksi: seluruh data berasal dari backend RSL One.
class ProductionRepository implements AppRepository {
  ProductionRepository(this._api);

  final ApiClient _api;
  EmployeeProfile? _profile;
  String? _pendingChallenge;

  @override
  bool get isDemo => false;

  @override
  String? get token => _api.token;

  @override
  bool get requiresMfa => _pendingChallenge != null;

  @override
  String? get pendingChallenge => _pendingChallenge;

  @override
  Future<EmployeeProfile> login(
    String name,
    String password, {
    String? otp,
  }) async {
    Map<String, dynamic> result;
    if (otp != null && _pendingChallenge != null) {
      result = await _api.verifyMfa(_pendingChallenge!, otp);
      _pendingChallenge = null;
    } else {
      result = await _api.login(name, password);
    }

    final needsMfa =
        '${result['requires_mfa'] ?? result['mfa_required'] ?? ''}' == 'true';
    final challenge = '${result['challenge_token'] ?? ''}';
    if (needsMfa && challenge.isNotEmpty && challenge != 'null') {
      _pendingChallenge = challenge;
      throw ApiException(
        'Verifikasi MFA diperlukan. Masukkan kode OTP.',
        statusCode: 401,
      );
    }

    final token = '${result['token'] ?? result['access_token'] ?? ''}';
    if (token.isEmpty || token == 'null') {
      throw ApiException(
        'Token autentikasi tidak ditemukan pada respons server.',
      );
    }

    _profile = await _api.profile();
    return _profile!;
  }

  @override
  Future<EmployeeProfile?> restoreSession() async {
    // Sesi dipulihkan oleh lapisan aplikasi; repositori hanya memuat profil.
    try {
      _profile = await _api.profile();
      return _profile;
    } on ApiException {
      return null;
    }
  }

  @override
  Future<void> logout() async {
    _profile = null;
    _pendingChallenge = null;
    _api.clearAuth();
  }

  @override
  Future<Map<String, dynamic>> todayAttendance() => _api.todayAttendance();

  @override
  Future<List<AttendanceRecord>> attendanceHistory({
    String? month,
    int limit = 100,
  }) => _api.attendanceHistory(month: month, limit: limit);

  @override
  Future<Map<String, dynamic>> checkIn(
    Map<String, dynamic> payload, {
    bool extra = false,
  }) => extra ? _api.checkInExtra(payload) : _api.checkIn(payload);

  @override
  Future<List<WorkShift>> schedule({required String period}) =>
      _api.schedule(period: period);

  @override
  Future<List<WorkShift>> scheduleRequests() => _api.myScheduleRequests();

  @override
  Future<Map<String, dynamic>> submitScheduleRequest(
    Map<String, dynamic> payload,
  ) => _api.submitScheduleRequest(payload);

  @override
  Future<List<DutyAssignment>> dutyAssignments() => _api.dutyAssignments();

  @override
  Future<List<VoucherItem>> vouchers() => _api.vouchers();

  @override
  Future<List<VoucherItem>> voucherHistory() => _api.voucherHistory();

  @override
  Future<Map<String, dynamic>> claimVoucher(String id) => _api.claimVoucher(id);

  @override
  Future<Map<String, dynamic>> hcgaAccess() => _api.hcgaAccess();

  @override
  Future<List<Map<String, dynamic>>> masterShifts() => _api.masterShifts();

  @override
  Future<List<Map<String, dynamic>>> masterOnsite() => _api.masterOnsite();

  @override
  Future<Map<String, dynamic>> submitScheduleChange(
    Map<String, dynamic> payload,
  ) => _api.submitScheduleChange(payload);

  @override
  Future<List<Map<String, dynamic>>> scheduleChangeHistory() =>
      _api.scheduleChangeHistory();

  @override
  Future<List<Map<String, dynamic>>> scheduleChangeApprovals() =>
      _api.scheduleChangeApprovals();

  @override
  Future<Map<String, dynamic>> decideScheduleChange(
    String id, {
    required bool approve,
    String? note,
  }) => _api.decideScheduleChange(id, approve: approve, note: note);

  @override
  Future<List<Map<String, dynamic>>> assignableEmployees() =>
      _api.assignableEmployees();
}

/// Mode demo: data contoh lokal, tidak ada permintaan jaringan sama sekali.
class DemoRepository implements AppRepository {
  DemoRepository();

  static final _profile = EmployeeProfile(
    name: 'Pegawai Demo',
    employeeId: 'DEMO-001',
    email: 'demo@rslone.local',
    unit: 'Unit Demo',
    role: 'Pegawai (Mode Demo)',
  );

  @override
  bool get isDemo => true;

  @override
  String? get token => null;

  @override
  bool get requiresMfa => false;

  @override
  String? get pendingChallenge => null;

  @override
  Future<EmployeeProfile> login(
    String name,
    String password, {
    String? otp,
  }) async {
    if (name.trim().isEmpty || password.isEmpty) {
      throw ApiException('Nama pengguna dan password wajib diisi.');
    }
    return _profile;
  }

  @override
  Future<EmployeeProfile?> restoreSession() async => _profile;

  @override
  Future<void> logout() async {}

  @override
  Future<Map<String, dynamic>> todayAttendance() async => {
    'status_hari': 'HADIR',
    'nama_shift': 'Pagi (Demo)',
    'jam_masuk': '07:58',
    'jam_pulang': '--:--',
  };

  @override
  Future<List<AttendanceRecord>> attendanceHistory({
    String? month,
    int limit = 100,
  }) async {
    final now = DateTime.now();
    return List.generate(
      6,
      (i) => AttendanceRecord(
        date: now.subtract(Duration(days: i)),
        type: i == 2 ? 'Absen Ekstra' : 'Absensi Reguler',
        time: '07:${(55 + i).toString().padLeft(2, '0')}',
        status: i == 4 ? 'Terlambat' : 'Tepat Waktu',
        location: 'Area Demo, Jakarta',
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> checkIn(
    Map<String, dynamic> payload, {
    bool extra = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return {
      'status': 'success',
      'message': extra
          ? 'Absen ekstra berhasil dicatat (Mode Demo).'
          : 'Absensi berhasil dicatat (Mode Demo).',
    };
  }

  @override
  Future<List<WorkShift>> schedule({required String period}) async {
    final now = DateTime.now();
    return List.generate(
      7,
      (i) => WorkShift(
        date: now.add(Duration(days: i)),
        shift: i % 3 == 0 ? 'Libur' : 'Shift Pagi',
        start: i % 3 == 0 ? '--:--' : '07:00',
        end: i % 3 == 0 ? '--:--' : '14:00',
        status: i % 3 == 0 ? 'LIBUR' : 'Terjadwal',
      ),
    );
  }

  @override
  Future<List<WorkShift>> scheduleRequests() async => const [];

  @override
  Future<Map<String, dynamic>> submitScheduleRequest(
    Map<String, dynamic> payload,
  ) async => {
    'status': 'success',
    'message': 'Pengajuan jadwal terkirim (Mode Demo).',
  };

  @override
  Future<List<DutyAssignment>> dutyAssignments() async => const [
    DutyAssignment(
      id: 'DM-01',
      title: 'Dinas Dalam Kota',
      destination: 'Kantor Pusat (Demo)',
      dateRange: 'Hari ini',
      status: 'Aktif',
    ),
  ];

  @override
  Future<List<VoucherItem>> vouchers() async => const [
    VoucherItem(
      id: 'V-01',
      name: 'Voucher Makan',
      quantity: 2,
      location: 'Kantin Demo',
      status: 'Tersedia',
    ),
  ];

  @override
  Future<List<VoucherItem>> voucherHistory() async => const [];

  @override
  Future<Map<String, dynamic>> claimVoucher(String id) async => {
    'status': 'success',
    'message': 'Voucher berhasil diklaim (Mode Demo).',
  };

  @override
  Future<Map<String, dynamic>> hcgaAccess() async => {
    'status': 'success',
    'message': 'Akses aplikasi Homecare (HCGA) terverifikasi (Mode Demo).',
  };

  @override
  Future<List<Map<String, dynamic>>> masterShifts() async => const [
    {'kode_shift': 'PG', 'nama_shift': 'Pagi'},
    {'kode_shift': 'SG', 'nama_shift': 'Sore'},
    {'kode_shift': 'MG', 'nama_shift': 'Malam'},
  ];

  @override
  Future<List<Map<String, dynamic>>> masterOnsite() async => const [
    {'kode': 'ONSITE', 'nama': 'Onsite'},
    {'kode': 'WFO', 'nama': 'Work From Office'},
  ];

  @override
  Future<Map<String, dynamic>> submitScheduleChange(
    Map<String, dynamic> payload,
  ) async => {
    'status': 'success',
    'message': 'Perubahan jadwal terkirim (Mode Demo).',
  };

  @override
  Future<List<Map<String, dynamic>>> scheduleChangeHistory() async => const [];

  @override
  Future<List<Map<String, dynamic>>> scheduleChangeApprovals() async =>
      const [];

  @override
  Future<Map<String, dynamic>> decideScheduleChange(
    String id, {
    required bool approve,
    String? note,
  }) async => {
    'status': 'success',
    'message': approve
        ? 'Perubahan jadwal disetujui (Mode Demo).'
        : 'Perubahan jadwal ditolak (Mode Demo).',
  };

  @override
  Future<List<Map<String, dynamic>>> assignableEmployees() async => const [
    {'id_pegawai': 'P-01', 'nama_pegawai': 'Pegawai Demo 1'},
    {'id_pegawai': 'P-02', 'nama_pegawai': 'Pegawai Demo 2'},
  ];
}
