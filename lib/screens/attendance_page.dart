import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../services/face_service.dart';
import '../services/location_service.dart';

enum _AttendanceKind {
  reguler('Absensi Reguler', 'absensi/check-in', false),
  ekstra('Absen Ekstra', 'absensi/ekstra', true),
  asisten('Absen Asisten', 'absensi/check-in', false),
  cito('Absen Cito', 'absensi/check-in', false);

  const _AttendanceKind(this.label, this.endpoint, this.extra);
  final String label;
  final String endpoint;
  final bool extra;
}

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key, required this.state});

  final AppState state;

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  _AttendanceKind _kind = _AttendanceKind.reguler;
  final _location = LocationService();
  final _face = FaceService();
  GeoPoint? _position;
  String? _locationError;
  bool _loadingLocation = false;
  bool _busy = false;
  String _step = '';

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void dispose() {
    _face.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _loadingLocation = true;
      _locationError = null;
    });
    try {
      final pos = await _location.currentPosition();
      if (!mounted) return;
      setState(() => _position = pos);
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() => _locationError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _locationError = 'Gagal membaca lokasi: $e');
    } finally {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  /// Mode demo melewati kamera dan model wajah, dengan penanda jelas.
  Future<void> _submitDemo() async {
    setState(() {
      _busy = true;
      _step = 'Mengirim data absensi (Mode Demo)...';
    });
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _busy = false);
    _showResult(
      true,
      '${_kind.label} tercatat dalam Mode Demo. Tidak ada data yang dikirim ke server.',
    );
  }

  Future<void> _startFaceFlow() async {
    if (_locationError != null || _position == null) {
      _showResult(
        false,
        'Lokasi belum valid. Perbaiki izin/lokasi sebelum mengambil absensi.',
      );
      return;
    }

    final photo = await Navigator.of(context).push<XFile>(
      MaterialPageRoute<XFile>(builder: (_) => const FaceCapturePage()),
    );
    if (photo == null || !mounted) return;

    setState(() {
      _busy = true;
      _step = 'Memeriksa wajah...';
    });

    try {
      final check = await _face.analyze(File(photo.path));
      if (!check.isValid) {
        if (!mounted) return;
        setState(() => _busy = false);
        _showResult(
          false,
          check.problem ?? 'Verifikasi wajah belum memenuhi syarat.',
        );
        return;
      }

      if (!mounted) return;
      setState(() => _step = 'Mengirim data absensi...');

      final now = DateTime.now();
      final payload = <String, dynamic>{
        'jenis_absensi': _kind.label,
        'tipe_absensi': _kind.name,
        'lat': _position!.latitude,
        'lng': _position!.longitude,
        'akurasi': _position!.accuracy,
        'waktu': now.toIso8601String(),
      };

      final result = await widget.state.repo.checkIn(
        payload,
        extra: _kind.extra,
      );
      if (!mounted) return;
      final ok = '${result['status'] ?? 'success'}'.toLowerCase() != 'error';
      _showResult(
        ok,
        '${result['message'] ?? 'Absensi berhasil dicatat.'}\n'
        'Catatan: verifikasi liveness tingkat lanjut tidak tersedia di versi iOS ini.',
      );
    } catch (e) {
      if (!mounted) return;
      _showResult(false, 'Absensi gagal: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showResult(bool success, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          success ? Icons.check_circle : Icons.error_outline,
          color: success ? AppTheme.primary : const Color(0xFFB3261E),
          size: 40,
        ),
        title: Text(
          success ? 'Absensi Berhasil' : 'Absensi Gagal',
          textAlign: TextAlign.center,
        ),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = widget.state.isDemo;
    return Scaffold(
      appBar: AppBar(title: const Text('Absensi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const Text(
            'Jenis absensi',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _AttendanceKind.values.map((k) {
              final selected = _kind == k;
              return ChoiceChip(
                label: Text(k.label),
                selected: selected,
                onSelected: _busy ? null : (_) => setState(() => _kind = k),
                selectedColor: AppTheme.primary.withValues(alpha: 0.14),
                side: BorderSide(
                  color: selected ? AppTheme.primary : const Color(0xFFD9E1DE),
                ),
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  color: selected ? AppTheme.primary : const Color(0xFF44534F),
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _loadingLocation
                          ? Icons.gps_fixed
                          : (_locationError == null
                                ? Icons.my_location
                                : Icons.location_off),
                      color: _locationError == null
                          ? AppTheme.primary
                          : const Color(0xFFB3261E),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lokasi Anda',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (_loadingLocation)
                          const Text(
                            'Mendeteksi GPS...',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF7C8B87),
                            ),
                          )
                        else if (_locationError != null)
                          Text(
                            _locationError!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB3261E),
                            ),
                          )
                        else if (_position != null)
                          Text(
                            '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}'
                            '${_position!.accuracy != null ? ' • ±${_position!.accuracy!.toStringAsFixed(0)} m' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF475652),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _loadingLocation ? null : _locate,
                    child: const Text('Perbarui'),
                  ),
                ],
              ),
            ),
          ),
          if (demo) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Mode Demo: absensi di bawah tidak memakai kamera, model wajah, atau server.',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A5A12)),
              ),
            ),
          ],
          const SizedBox(height: 18),
          const Text(
            'Verifikasi',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: Color(0xFF7C8B87),
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Versi iOS memakai deteksi wajah dasar (satu wajah, mata terbuka). '
                          'Anti-spoofing Facenox tidak dijalankan di perangkat ini.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6C7C78),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : (demo ? _submitDemo : _startFaceFlow),
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.face_retouching_natural),
                    label: Text(
                      _busy
                          ? (_step.isEmpty ? 'Memproses...' : _step)
                          : (demo
                                ? 'Catat Absensi (Mode Demo)'
                                : 'Ambil Foto & Absensi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Dengan menekan tombol di atas, Anda menyetujui pengambilan foto wajah dan lokasi '
            'untuk keperluan pencatatan kehadiran.',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF93A29E),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Halaman kamera depan untuk mengambil foto wajah.
class FaceCapturePage extends StatefulWidget {
  const FaceCapturePage({super.key});

  @override
  State<FaceCapturePage> createState() => _FaceCapturePageState();
}

class _FaceCapturePageState extends State<FaceCapturePage> {
  CameraController? _controller;
  Future<void>? _init;
  String? _error;
  bool _taking = false;

  @override
  void initState() {
    super.initState();
    _init = _setup();
  }

  Future<void> _setup() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('Kamera tidak tersedia.');
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (e) {
      if (mounted) setState(() => _error = 'Kamera tidak dapat dibuka: $e');
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _taking) return;
    setState(() => _taking = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(file);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _taking = false;
        _error = 'Gagal mengambil foto: $e';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Ambil Foto Wajah'),
      ),
      body: FutureBuilder<void>(
        future: _init,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          if (_error != null || _controller == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error ?? 'Kamera tidak tersedia.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(_controller!),
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        width: 220,
                        height: 280,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(140),
                          border: Border.all(color: Colors.white70, width: 2),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 14,
                      child: Text(
                        'Hadapkan wajah lurus ke kamera\nPastikan pencahayaan cukup',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 34),
                child: FilledButton.icon(
                  onPressed: _taking ? null : _capture,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(_taking ? 'Memproses...' : 'Ambil Foto'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
