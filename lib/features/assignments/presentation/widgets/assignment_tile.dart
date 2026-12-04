import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';

IconData assignmentIcon(AssignmentKind kind) => switch (kind) {
  AssignmentKind.quiz => Icons.quiz_rounded,
  AssignmentKind.chapterTest => Icons.assignment_rounded,
  AssignmentKind.revision => Icons.replay_rounded,
  AssignmentKind.remedial => Icons.bolt_rounded,
  _ => Icons.edit_note_rounded,
};

/// One homework row: kind icon, title, subject · who gave it, due date (red when overdue) or
/// the score when done. [trailing] replaces the arrow (the parent's remove button).
class AssignmentTile extends StatelessWidget {
  const AssignmentTile({
    super.key,
    required this.assignment,
    required this.now,
    this.onTap,
    this.trailing,
    this.parentView = false,
  });

  final Assignment assignment;
  final DateTime now;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Parent wording ("Added by you") instead of the child's ("From your parent").
  final bool parentView;

  @override
  Widget build(BuildContext context) {
    final a = assignment;
    final done = a.status == AssignmentStatus.completed;
    final overdue = a.isOpen && a.overdue;
    final meta = [
      ?a.subjectName,
      parentView
          ? AssignmentsStrings.addedBy(a.assignedBy)
          : AssignmentsStrings.fromLabel(a.assignedBy),
    ].join(' · ');
    final status = done
        ? AssignmentsStrings.done(a.percent)
        : AssignmentsStrings.due(a.dueAt, now, overdue: a.overdue);
    return AppCard(
      onTap: onTap,
      color: overdue ? AppColors.dangerTint : AppColors.surface,
      borderColor: overdue ? null : AppColors.border,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          IconTileBox(
            icon: done ? Icons.check_circle_rounded : assignmentIcon(a.kind),
            color: done
                ? AppColors.success
                : overdue
                ? AppColors.danger
                : AppColors.primary,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title.isEmpty ? AssignmentsStrings.kind(a.kind) : a.title,
                  style: AppText.labelSmall.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  '${AssignmentsStrings.kind(a.kind)} · $meta',
                  style: AppText.caption.copyWith(fontSize: 12),
                ),
                if (a.reason.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    a.reason,
                    style: AppText.caption.copyWith(
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (overdue) ...[
                      const InfoPill(
                        label: AssignmentsStrings.overdue,
                        background: AppColors.danger,
                        foreground: Colors.white,
                      ),
                      Gap.xs,
                    ],
                    Flexible(
                      child: Text(
                        status,
                        style: AppText.caption.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: done
                              ? AppColors.success
                              : overdue
                              ? AppColors.danger
                              : AppColors.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}

/// Small tinted square with an icon.
class IconTileBox extends StatelessWidget {
  const IconTileBox({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}
