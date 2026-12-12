import 'package:flutter/material.dart';

import 'app_state.dart';
import 'core/theme.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'widgets/widgets.dart';

void main() {
  runApp(RsLOneApp(state: AppState()));
}

class RsLOneApp extends StatefulWidget {
  const RsLOneApp({super.key, required this.state});

  final AppState state;

  @override
  State<RsLOneApp> createState() => _RsLOneAppState();
}

class _RsLOneAppState extends State<RsLOneApp> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        return MaterialApp(
          title: 'RSL One',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: switch (widget.state.status) {
            SessionStatus.loading => const _Splash(),
            SessionStatus.signedOut => LoginPage(state: widget.state),
            SessionStatus.signedIn => HomePage(state: widget.state),
          },
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandMark(size: 72),
            SizedBox(height: 20),
            Text(
              'RSL One',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}
