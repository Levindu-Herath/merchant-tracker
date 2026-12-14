import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../domain/remark.dart';
import '../cubit/remarks_cubit.dart';

/// The Add remark bottom sheet: text with a counter, optional tags and
/// Save. Errors show in a snackbar on the sheet; on success it closes and
/// [onSaved] reports it.
class AddRemarkSheet extends StatefulWidget {
  /// Creates the sheet. Expects a [RemarksCubit] above it.
  const AddRemarkSheet({super.key, required this.onSaved});

  /// Called with the message to show once the remark is saved.
  final ValueChanged<String> onSaved;

  /// Key of the text field, for tests.
  static const textKey = Key('add_remark_text');

  /// Key of the Save button, for tests.
  static const saveKey = Key('add_remark_save');

  /// Opens the sheet over [context], sharing its [RemarksCubit]. The
  /// success message shows on [context]'s scaffold.
  static Future<void> show(BuildContext context) {
    final cubit = context.read<RemarksCubit>()..resetSubmission();
    final messenger = ScaffoldMessenger.of(context);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AddRemarkSheet(
          onSaved: (message) =>
              messenger.showSnackBar(SnackBar(content: Text(message))),
        ),
      ),
    );
  }

  @override
  State<AddRemarkSheet> createState() => _AddRemarkSheetState();
}

class _AddRemarkSheetState extends State<AddRemarkSheet> {
  final _text = TextEditingController();
  final _tags = <RemarkTag>{};

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    context.read<RemarksCubit>().addRemark(_text.text, tags: _tags);
  }

  void _onSubmission(BuildContext context, RemarksState state) {
    switch (state.submission) {
      case RemarkSaved(:final write):
        Navigator.of(context).pop();
        widget.onSaved(switch (write) {
          RemarkWrite.saved => 'Remark added.',
          RemarkWrite.queued =>
            "Remark saved. It will send when you're online.",
        });
      case RemarkSaveFailed(:final failure):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(failure.message)));
      case RemarkIdle() || RemarkSaving() || RemarkInvalid():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Its own messenger and scaffold, so error snackbars show above the
    // sheet instead of behind it.
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () {},
              child: BlocConsumer<RemarksCubit, RemarksState>(
                listenWhen: (a, b) => a.submission != b.submission,
                listener: _onSubmission,
                buildWhen: (a, b) => a.submission != b.submission,
                builder: (context, state) => _RemarkForm(
                  submission: state.submission,
                  text: _text,
                  tags: _tags,
                  onToggleTag: (tag, on) =>
                      setState(() => on ? _tags.add(tag) : _tags.remove(tag)),
                  onSave: _save,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet's text field, tags and Save button for [submission].
class _RemarkForm extends StatelessWidget {
  const _RemarkForm({
    required this.submission,
    required this.text,
    required this.tags,
    required this.onToggleTag,
    required this.onSave,
  });

  final RemarkSubmission submission;
  final TextEditingController text;
  final Set<RemarkTag> tags;
  final void Function(RemarkTag tag, bool on) onToggleTag;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final submission = this.submission;
    final saving = submission is RemarkSaving;
    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.card),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Add remark', style: AppTextStyles.sectionTitle),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              key: AddRemarkSheet.textKey,
              controller: text,
              enabled: !saving,
              autofocus: true,
              minLines: 3,
              maxLines: 6,
              maxLength: RemarkText.maxLength,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.body,
              onChanged: (_) => context.read<RemarksCubit>().resetSubmission(),
              decoration: InputDecoration(
                hintText: 'What should the team know?',
                errorText: submission is RemarkInvalid
                    ? submission.message
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Tags (optional)', style: AppTextStyles.caption),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in RemarkTag.values)
                  FilterChip(
                    label: Text(tag.label),
                    selected: tags.contains(tag),
                    onSelected: saving ? null : (on) => onToggleTag(tag, on),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: AppSizes.buttonHeight,
              child: FilledButton(
                key: AddRemarkSheet.saveKey,
                // Ignores taps while saving.
                onPressed: saving ? null : onSave,
                child: saving
                    ? const SizedBox.square(
                        dimension: AppSizes.buttonSpinner,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
