import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../bloc/auth_bloc.dart';

/// Interim login form wired to [AuthBloc]. It is replaced by the Figma
/// Login 12 screen; field keys stay the same for tests.
class LoginPage extends StatefulWidget {
  /// Creates the login page.
  const LoginPage({super.key});

  /// Key of the email field.
  static const emailKey = Key('login_email');

  /// Key of the password field.
  static const passwordKey = Key('login_password');

  /// Key of the submit button.
  static const submitKey = Key('login_submit');

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _rememberMe = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      LoginRequested(
        email: _email.text,
        password: _password.text,
        rememberMe: _rememberMe,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final busy = state is AuthInProgress;
            final error = switch (state) {
              Unauthenticated(:final failure?) => failure.message,
              _ => null,
            };
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const SizedBox(height: AppSpacing.xxl),
                  Text('Login', style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.xl),
                  TextFormField(
                    key: LoginPage.emailKey,
                    controller: _email,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(hintText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Enter a valid email.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    key: LoginPage.passwordKey,
                    controller: _password,
                    enabled: !busy,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(hintText: 'Password'),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Enter your password.'
                        : null,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Remember me'),
                    value: _rememberMe,
                    onChanged: busy
                        ? null
                        : (v) => setState(() => _rememberMe = v ?? false),
                  ),
                  if (error != null) ...[
                    Text(
                      error,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  FilledButton(
                    key: LoginPage.submitKey,
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Sign in'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.go(AppRoutes.forgotPassword),
                    child: const Text('Forgot password?'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
