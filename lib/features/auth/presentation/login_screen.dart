import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../../../core/firebase/firebase_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_photo.dart';
import '../../../core/widgets/v2_components.dart';
import '../../shell/main_shell.dart';
import 'email_account_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailForm = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _login() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final uid = await FirebaseSession().signIn();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => MainShell(uid: uid)),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Chưa kết nối được. Kiểm tra mạng và thử lại.';
      });
    }
  }

  void _continueWithEmail() {
    if (_email.text.trim().isNotEmpty && !_emailForm.currentState!.validate()) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => EmailAccountScreen(
          action: EmailAction.signIn,
          email: _email.text.trim(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      backgroundColor: context.panel(AppColors.cream),
      appBar: AppBar(
        backgroundColor: context.panel(AppColors.cream),
        title: Text(
          'RELOOP CAMPUS',
          style: V2Typography.eyebrow.copyWith(color: context.palette.primary),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.panel(AppColors.mint),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KẾT NỐI SINH VIÊN',
                            style: V2Typography.eyebrow.copyWith(
                              color: context.palette.primary,
                            ),
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Vào tài khoản',
                            style: V2Typography.display.copyWith(
                              color: context.palette.onSurface,
                            ),
                          ),
                          SizedBox(height: 14),
                          Text('Kết nối với sinh viên trong trường bạn.'),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AspectRatio(
                        aspectRatio: .75,
                        child: ProductPhoto(
                          imageUrl: 'assets/v2/campus.webp',
                          borderRadius: 100,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Form(
              key: _emailForm,
              child: TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: _busy ? null : (_) => _continueWithEmail(),
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'tenban@truong.edu.vn',
                ),
                validator: EmailAccountScreen.validateEmail,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Dùng email để đăng nhập lại và giữ dữ liệu khi đổi thiết bị.',
            ),
            const SizedBox(height: 20),
            V2Button(
              label: 'Tiếp tục với email',
              icon: Icons.arrow_forward_rounded,
              color: context.palette.primary,
              foreground: context.palette.onPrimary,
              onPressed: _busy ? null : _continueWithEmail,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('hoặc'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            V2Button(
              color: AppColors.lavender,
              label: _busy ? 'Đang kết nối...' : 'Tiếp tục với tài khoản khách',
              onPressed: _busy ? null : _login,
            ),
          ],
        ),
      ),
    ),
  );
}
