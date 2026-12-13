import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/status_colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../domain/remark.dart';

/// One remark as label, colon, value rows. A table with fixed label and
/// colon columns, so every colon and value lines up; in the Figma frame
/// they drift from row to row.
class RemarkCard extends StatelessWidget {
  /// Creates the card.
  const RemarkCard({super.key, required this.remark});

  /// The remark shown.
  final Remark remark;

  @override
  Widget build(BuildContext context) {
    final createdAt = remark.createdAt;
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(AppSizes.remarkLabelWidth),
        1: FixedColumnWidth(AppSizes.remarkColonWidth),
        2: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        _row('Remarked By', Text(remark.authorName, style: _value)),
        _row('Remark', Text(remark.text, style: _value)),
        _row('Tags', _Tags(remark.tags)),
        _row(
          'Remark Date',
          Text(
            createdAt == null
                ? 'Sending…'
                : Formatters.colomboDateTime(createdAt),
            style: _value,
          ),
        ),
        _row('Read By', Text('${remark.readByCount}', style: _value)),
      ],
    );
  }

  static const _value = AppTextStyles.detailLine;

  static TableRow _row(String label, Widget value) => TableRow(
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.remarkRowGap),
        child: Text(label, style: _value),
      ),
      const Text(':', style: _value),
      Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.remarkRowGap),
        child: value,
      ),
    ],
  );
}

class _Tags extends StatelessWidget {
  const _Tags(this.tags);

  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: StatusChip(label: 'No Specified Tags', tone: StatusTone.danger),
      );
    }
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final tag in tags)
          StatusChip(label: RemarkTag.labelFor(tag), tone: StatusTone.info),
      ],
    );
  }
}
