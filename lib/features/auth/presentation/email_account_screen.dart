import '../../../core/theme/appearance.dart';

import 'package:flutter/material.dart';

import '../../../core/firebase/firebase_session.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/v2_components.dart';
import '../../shell/main_shell.dart';

enum EmailAction { signIn, register, reset, link }

class EmailAccountScreen extends StatefulWidget {
  const EmailAccountScreen({super.key, required this.action, this.email = ''});
  final EmailAction action;
  final String email;

  static String? validateEmail(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Nhập địa chỉ email hợp lệ.';

  @override
  State<EmailAccountScreen> createState() => _EmailAccountScreenState();
}

class _EmailAccountScreenState extends State<EmailAccountScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _title => switch (widget.action) {
    EmailAction.signIn => 'Đăng nhập bằng email',
    EmailAction.register => 'Tạo tài khoản',
    EmailAction.reset => 'Đặt lại mật khẩu',
    EmailAction.link => 'Liên kết email',
  };

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = _notice = null;
    });
    try {
      final session = FirebaseSession();
      final email = _email.text.trim();
      switch (widget.action) {
        case EmailAction.reset:
          await session.resetPassword(email);
          if (mounted) {
            setState(
              () => _notice = 'Nếu email được đăng ký, hãy kiểm tra hộp thư để đặt lại mật khẩu.',
            );
          }
        case EmailAction.link:
          await session.linkGuest(email, _password.text);
          if (mounted) Navigator.pop(context);
        case EmailAction.signIn:
        case EmailAction.register:
          final uid = widget.action == EmailAction.register
              ? await session.register(email, _password.text)
              : await session.signInWithEmail(email, _password.text);
          if (!mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => MainShell(uid: uid)),
            (_) => false,
          );
      }
    } catch (error) {
      if (!mounted) return;
      if (widget.action == EmailAction.reset &&
          FirebaseSession.errorMessage(error) ==
              'Email hoặc mật khẩu chưa đúng.') {
        setState(
          () => _notice = 'Nếu email được đăng ký, hãy kiểm tra hộp thư để đặt lại mật khẩu.',
        );
      } else {
        setState(() => _error = FirebaseSession.errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(EmailAction action) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            EmailAccountScreen(action: action, email: _email.text.trim()),
      ),
    );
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
        child: Form(
          key: _form,
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                V2Heading(title: _title, eyebrow: 'TÀI KHOẢN'),
                const SizedBox(height: 14),
                if (widget.action == EmailAction.link)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Dùng email mới để đăng nhập lại và giữ dữ liệu của tài khoản khách này.',
                    ),
                  ),
                TextFormField(
                  controller: _email,
                  enabled: !_busy,
                  validator: EmailAccountScreen.validateEmail,
                  autofillHints: const [AutofillHints.email],
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                if (widget.action != EmailAction.reset) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: _obscure,
                    autofillHints: [
                      widget.action == EmailAction.signIn
                          ? AutofillHints.password
                          : AutofillHints.newPassword,
                    ],
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Nhập mật khẩu.';
                      }
                      if (widget.action != EmailAction.signIn &&
                          value.length < 6) {
                        return 'Dùng ít nhất 6 ký tự.';
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Mật khẩu',
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_notice != null || _error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(
                      _error ?? _notice!,
                      style: TextStyle(
                        color: _error == null
                            ? context.palette.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                V2Button(
                  label: _busy ? 'Đang xử lý…' : _title,
                  color: context.palette.primary,
                  foreground: context.palette.onPrimary,
                  onPressed: _busy ? null : _submit,
                ),
                if (widget.action == EmailAction.signIn) ...[
                  TextButton(
                    onPressed: _busy ? null : () => _open(EmailAction.reset),
                    child: const Text('Quên mật khẩu?'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _open(EmailAction.register),
                    child: const Text('Tạo tài khoản mới'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
