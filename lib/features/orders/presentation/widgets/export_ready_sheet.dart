import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/export_record.dart';
import '../cubit/export_cubit.dart';

/// Shown when an export is saved: the file, whether it was backed up, and
/// Open and Share.
class ExportReadySheet extends StatefulWidget {
  /// Creates the sheet for [state].
  const ExportReadySheet({super.key, required this.state});

  /// The finished export.
  final ExportReady state;

  /// Key of the Open button, for tests.
  static const openKey = Key('export_open');

  /// Key of the Share button, for tests.
  static const shareKey = Key('export_share');

  /// Opens the sheet for the [ExportCubit]'s ready state, if there is one.
  static Future<void> show(BuildContext context) async {
    final cubit = context.read<ExportCubit>();
    final state = cubit.state;
    if (state is! ExportReady) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.card),
        ),
      ),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ExportReadySheet(state: state),
      ),
    );
  }

  /// The line about the Firestore copy.
  static String backupText(BackupOutcome backup) => switch (backup) {
    BackupOutcome.saved => 'Backed up to your account.',
    BackupOutcome.queued => "Backup will finish when you're online.",
    BackupOutcome.tooLarge => 'Too large to back up',
    BackupOutcome.failed => 'Not backed up. The file is on this phone.',
  };

  @override
  State<ExportReadySheet> createState() => _ExportReadySheetState();
}

class _ExportReadySheetState extends State<ExportReadySheet> {
  Failure? _error;

  Future<void> _run(Future<Failure?> Function() action) async {
    final failure = await action();
    if (mounted) setState(() => _error = failure);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExportCubit>();
    final file = widget.state.file;
    final error = _error;
    return Padding(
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
          const Text('Excel file ready', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppSpacing.md),
          Text(file.fileName, style: AppTextStyles.row),
          Text(
            Formatters.orderCount(file.orderCount),
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            ExportReadySheet.backupText(widget.state.backup),
            style: AppTextStyles.caption,
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(error.message, style: AppTextStyles.error),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: ExportReadySheet.openKey,
                  onPressed: () => _run(cubit.open),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open'),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                // A Builder so the share sheet can point at this button on
                // iPad.
                child: Builder(
                  builder: (buttonContext) => OutlinedButton.icon(
                    key: ExportReadySheet.shareKey,
                    onPressed: () =>
                        _run(() => cubit.share(origin: _rectOf(buttonContext))),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Share'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Rect? _rectOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
