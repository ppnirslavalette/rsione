import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../widgets/widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.state});

  final AppState state;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  bool _demo = false;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    await widget.state.login(
      name: _name.text.trim(),
      password: _password.text,
      otp: widget.state.awaitingOtp && _otp.text.trim().isNotEmpty
          ? _otp.text.trim()
          : null,
      demo: _demo,
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final awaitingOtp = widget.state.awaitingOtp;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandMark(size: 68)),
                    const SizedBox(height: 18),
                    const Text(
                      'RSL One',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Absensi & kepegawaian',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF6C7C78)),
                    ),
                    const SizedBox(height: 30),

                    if (awaitingOtp) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Server meminta verifikasi MFA. Masukkan kode OTP dari aplikasi autentikator atau pesan Anda.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _otp,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kode OTP',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Kode OTP wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Nama pengguna / Email',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nama pengguna wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Password wajib diisi.'
                            : null,
                      ),
                    ],

                    if (widget.state.error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFF3C6C6)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 17,
                              color: Color(0xFFB3261E),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.state.error!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF8C1D18),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(awaitingOtp ? 'Verifikasi OTP' : 'Masuk'),
                    ),
                    const SizedBox(height: 10),
                    if (!awaitingOtp)
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _demo = !_demo),
                        icon: Icon(
                          _demo
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 18,
                        ),
                        label: const Text(
                          'Masuk dalam Mode Demo (tanpa server)',
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: const Color(0xFF475652),
                        ),
                      ),
                    const SizedBox(height: 22),
                    const Text(
                      'Dengan masuk Anda menyetujui penggunaan lokasi dan kamera hanya untuk '
                      'keperluan absensi sesuai kebijakan perusahaan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF93A29E),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
