import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/assets.dart';
import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/login_fields.dart';

/// Login 12: email and password, Remember Me, gradient Log In button and
/// the delivery illustration. Validates before sending [LoginRequested].
class LoginPage extends StatefulWidget {
  /// Creates the login page.
  const LoginPage({super.key});

  /// Key of the email field.
  static const emailKey = Key('login_email');

  /// Key of the password field.
  static const passwordKey = Key('login_password');

  /// Key of the Remember Me checkbox.
  static const rememberKey = Key('login_remember');

  /// Key of the Log In button.
  static const submitKey = Key('login_submit');

  /// Key of the "Forgot password?" link.
  static const forgotKey = Key('login_forgot');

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
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      LoginRequested(
        email: _email.text.trim(),
        password: _password.text,
        rememberMe: _rememberMe,
      ),
    );
  }

  void _openForgotPassword() => context.push(AppRoutes.forgotPassword);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final busy = state is AuthInProgress;
            final failure = switch (state) {
              Unauthenticated(:final failure) => failure,
              _ => null,
            };
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xxl,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.authFormWidth,
                  ),
                  child: AutofillGroup(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AppLogo(),
                          const SizedBox(height: AppSpacing.xxxl),
                          LoginEmailField(
                            fieldKey: LoginPage.emailKey,
                            controller: _email,
                            enabled: !busy,
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          LoginPasswordField(
                            fieldKey: LoginPage.passwordKey,
                            controller: _password,
                            enabled: !busy,
                            onSubmitted: _submit,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          RememberMeRow(
                            checkboxKey: LoginPage.rememberKey,
                            value: _rememberMe,
                            onChanged: busy
                                ? null
                                : (v) => setState(() => _rememberMe = v),
                          ),
                          if (failure != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _FormError(
                              failure: failure,
                              onResetPassword: _openForgotPassword,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          GradientButton(
                            key: LoginPage.submitKey,
                            label: 'Log In',
                            loading: busy,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Center(
                            child: TextButton(
                              key: LoginPage.forgotKey,
                              onPressed: busy ? null : _openForgotPassword,
                              child: const Text(
                                'Forgot password?',
                                style: AppTextStyles.link,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Center(
                            child: Image.asset(
                              AppAssets.deliveryIllustration,
                              width: AppSizes.loginIllustration.width,
                              height: AppSizes.loginIllustration.height,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Error shown under the form. "Too many attempts" adds a link to reset
/// the password.
class _FormError extends StatelessWidget {
  const _FormError({required this.failure, required this.onResetPassword});

  final Failure failure;
  final VoidCallback onResetPassword;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                failure.icon,
                size: AppSizes.inlineIcon,
                color: AppColors.error,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(failure.message, style: AppTextStyles.error),
              ),
            ],
          ),
          if (failure is TooManyAttemptsFailure)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onResetPassword,
                child: const Text('Reset password', style: AppTextStyles.link),
              ),
            ),
        ],
      ),
    );
  }
}
