import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../cubit/forgot_password_cubit.dart';

/// The Forgot password card: email field and Submit. After a submission it
/// always shows the same neutral message.
class ForgotPasswordPage extends StatefulWidget {
  /// Creates the page. Needs a [ForgotPasswordCubit] above it.
  const ForgotPasswordPage({super.key});

  /// Key of the email field.
  static const emailKey = Key('forgot_email');

  /// Key of the Submit button.
  static const submitKey = Key('forgot_submit');

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<ForgotPasswordCubit>().submit(_email.text);
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.ink,
        leading: BackButton(onPressed: _backToLogin),
      ),
      body: SafeArea(
        child: BlocBuilder<ForgotPasswordCubit, ForgotPasswordState>(
          builder: (context, state) {
            final busy = state is ForgotPasswordLoading;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxxl,
                vertical: AppSpacing.xl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSizes.authFormWidth,
                  ),
                  child: switch (state) {
                    ForgotPasswordSent() => _SentView(onDone: _backToLogin),
                    ForgotPasswordInitial() ||
                    ForgotPasswordLoading() ||
                    ForgotPasswordFailure() => _ResetForm(
                      formKey: _formKey,
                      email: _email,
                      busy: busy,
                      failure: switch (state) {
                        ForgotPasswordFailure(:final failure) => failure,
                        _ => null,
                      },
                      onSubmit: _submit,
                    ),
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The email field and Submit, with the failure under the field.
class _ResetForm extends StatelessWidget {
  const _ResetForm({
    required this.formKey,
    required this.email,
    required this.busy,
    required this.failure,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController email;
  final bool busy;
  final Failure? failure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Forgot password?', style: AppTextStyles.cardTitle),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            "Enter your email and we'll send you instructions to reset "
            'your password',
            style: AppTextStyles.small,
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('Email', style: AppTextStyles.small),
          SizedBox(
            width: AppSizes.forgotFieldWidth,
            child: TextFormField(
              key: ForgotPasswordPage.emailKey,
              controller: email,
              enabled: !busy,
              style: AppTextStyles.field,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              decoration: AppInputs.underline(hint: 'name@example.com'),
              validator: Validators.email,
              onFieldSubmitted: (_) => onSubmit(),
            ),
          ),
          if (failure case final failure?) ...[
            const SizedBox(height: AppSpacing.md),
            Text(failure.message, style: AppTextStyles.error),
          ],
          const SizedBox(height: AppSpacing.xl),
          GradientButton(
            key: ForgotPasswordPage.submitKey,
            label: 'Submit',
            loading: busy,
            onPressed: onSubmit,
          ),
        ],
      ),
    );
  }
}

class _SentView extends StatelessWidget {
  const _SentView({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Check your email', style: AppTextStyles.cardTitle),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            ForgotPasswordCubit.sentMessage,
            style: AppTextStyles.small,
          ),
          const SizedBox(height: AppSpacing.xl),
          GradientButton(label: 'Back to login', onPressed: onDone),
        ],
      ),
    );
  }
}
