import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/validators.dart';

/// The email field, validated before sending.
class LoginEmailField extends StatelessWidget {
  /// Creates the field; [fieldKey] goes on the [TextFormField].
  const LoginEmailField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.enabled,
  });

  /// Key of the inner text field, for tests.
  final Key? fieldKey;

  /// Holds the typed email.
  final TextEditingController controller;

  /// False while a login request runs.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      style: AppTextStyles.field,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      decoration: AppInputs.underline(
        hint: 'Enter your email',
        icon: Icons.mail_outline,
      ),
      validator: Validators.email,
    );
  }
}

/// The password field with its show/hide toggle. Whether the text is
/// hidden is view state only, so it lives here.
class LoginPasswordField extends StatefulWidget {
  /// Creates the field; [fieldKey] goes on the [TextFormField].
  const LoginPasswordField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });

  /// Key of the inner text field, for tests.
  final Key? fieldKey;

  /// Holds the typed password.
  final TextEditingController controller;

  /// False while a login request runs.
  final bool enabled;

  /// Called when the keyboard's done key is pressed.
  final VoidCallback onSubmitted;

  @override
  State<LoginPasswordField> createState() => _LoginPasswordFieldState();
}

class _LoginPasswordFieldState extends State<LoginPasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      enabled: widget.enabled,
      style: AppTextStyles.field,
      obscureText: _obscure,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [AutofillHints.password],
      decoration: AppInputs.underline(
        hint: 'Enter your password',
        icon: Icons.lock,
        suffix: IconButton(
          tooltip: _obscure ? 'Show password' : 'Hide password',
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: AppColors.muted,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      validator: Validators.password,
      onFieldSubmitted: (_) => widget.onSubmitted(),
    );
  }
}

/// The Remember Me checkbox and label; the whole row is tappable.
/// [onChanged] null disables it.
class RememberMeRow extends StatelessWidget {
  /// Creates the row; [checkboxKey] goes on the [Checkbox].
  const RememberMeRow({
    super.key,
    this.checkboxKey,
    required this.value,
    required this.onChanged,
  });

  /// Key of the checkbox, for tests.
  final Key? checkboxKey;

  /// Whether Remember Me is ticked.
  final bool value;

  /// Called with the new value; null disables the row.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged(!value),
      child: Row(
        children: [
          Checkbox(
            key: checkboxKey,
            value: value,
            onChanged: onChanged == null ? null : (v) => onChanged(v ?? false),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            side: const BorderSide(color: AppColors.muted),
            activeColor: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'Remember Me',
            style: AppTextStyles.field.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
