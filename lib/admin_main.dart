import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/safety/presentation/moderation_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      projectId: 'reloop-campus-23it042',
      appId: '1:1026259352654:web:15a12d22f078edc802d71f',
      apiKey: 'AIzaSyBAoMRXfD5dv-PhvqBPepOXfArg_rwJYl8',
      authDomain: 'reloop-campus-23it042.firebaseapp.com',
      messagingSenderId: '1026259352654',
    ),
  );
  final auth = FirebaseAuth.instance;
  await auth.setPersistence(Persistence.SESSION);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ReLoop · Quản trị',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: StreamBuilder(
        stream: auth.authStateChanges(),
        builder: (context, s) {
          final user = s.data;
          if (s.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          return user == null
              ? const _Login()
              : AdminDashboard(
                  key: ValueKey(user.uid),
                  uid: user.uid,
                  logout: auth.signOut,
                );
        },
      ),
    ),
  );
}

class _Login extends StatefulWidget {
  const _Login();
  @override
  State<_Login> createState() => _LoginState();
}

class _LoginState extends State<_Login> {
  String email = '', password = '';
  bool busy = false, failed = false;
  Future<void> submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Quản trị ReLoop',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 22),
              TextField(
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                onChanged: (v) => email = v,
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: const InputDecoration(labelText: 'Mật khẩu'),
                obscureText: true,
                onChanged: (v) => password = v,
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 16),
              if (failed)
                const Text(
                  'Không đăng nhập được. Kiểm tra tài khoản và kết nối.',
                ),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(busy ? 'Đang đăng nhập…' : 'Đăng nhập'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
