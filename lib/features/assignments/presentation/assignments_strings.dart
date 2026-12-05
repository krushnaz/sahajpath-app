import 'package:intl/intl.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';

/// English copy for homework (assignments), child and parent screens. Like the practice
/// screens, this feature is English-only for now.
abstract final class AssignmentsStrings {
  // Child.
  static const homework = 'Homework';
  static const seeAll = 'See all';
  static const myHomework = 'My homework';
  static const myHomeworkBody = 'Work from your parent or tutor';
  static const toDo = 'To do';
  static const doneRecently = 'Done recently';
  static const emptyTitle = 'No homework right now';
  static const emptyBody =
      'When your parent or your tutor gives you homework, it will show up here.';
  static const overdue = 'Overdue';
  static String done(int? percent) =>
      percent == null ? 'Done' : 'Done · $percent%';

  static String fromLabel(Assigner by) => switch (by) {
    Assigner.parent => 'From your parent',
    Assigner.admin => 'From Sahajpath',
    Assigner.system => 'Picked for you',
  };

  // Parent.
  static String parentTitle(String childName) =>
      childName.isEmpty ? 'Homework' : 'Homework for $childName';
  static const parentEntryTitle = 'Homework';
  static String parentEntryBody(String childName) =>
      'Give $childName a practice set, quiz or test';
  static const giveHomework = 'Give homework';
  static const open = 'Given, not done yet';
  static const parentEmptyTitle = 'No homework given';
  static String parentEmptyBody(String childName) =>
      'Pick a practice set, quiz or test for $childName and set a due date.';
  static String addedBy(Assigner by) => switch (by) {
    Assigner.parent => 'Added by you',
    Assigner.admin => 'Added by Sahajpath',
    Assigner.system => 'Added automatically',
  };
  static const remove = 'Remove';
  static const removeTitle = 'Remove this homework?';
  static String removeBody(String title) =>
      '“$title” will no longer show in your child’s homework.';
  static const keep = 'Keep';
  static const removed = 'Homework removed.';
  static const pickSet = 'Choose what to give';
  static const noSets =
      'No practice sets are published for this class yet. Please check again later.';
  static const dueDate = 'Due date';
  static const noDueDate = 'No due date';
  static const pickDate = 'Pick a date';
  static const clearDate = 'Clear';
  static const note = 'Note for your child (optional)';
  static const noteHint = 'e.g. Finish before dinner';
  static const assign = 'Give homework';
  static const cancel = 'Cancel';
  static const assigned = 'Homework given.';
  static const alreadyGiven = 'This is already in your child’s homework list.';

  static String kind(AssignmentKind kind) => switch (kind) {
    AssignmentKind.homework => 'Homework',
    AssignmentKind.practice => 'Practice',
    AssignmentKind.revision => 'Revision',
    AssignmentKind.remedial => 'Extra practice',
    AssignmentKind.quiz => 'Quiz',
    AssignmentKind.chapterTest => 'Chapter test',
  };

  /// "Due today, 7:00 PM", "Due tomorrow", "Due Mon, 7 Dec", "Was due 3 Dec", "No due date".
  static String due(DateTime? dueAt, DateTime now, {bool overdue = false}) {
    if (dueAt == null) return noDueDate;
    final local = dueAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final today = DateTime(now.year, now.month, now.day);
    final days = day.difference(today).inDays;
    if (overdue || local.isBefore(now)) {
      return 'Was due ${DateFormat('d MMM').format(local)}';
    }
    if (days == 0) return 'Due today, ${DateFormat('h:mm a').format(local)}';
    if (days == 1) return 'Due tomorrow';
    return 'Due ${DateFormat('EEE, d MMM').format(local)}';
  }

  /// Due date chosen by the parent, for the picker row.
  static String dateLabel(DateTime date) =>
      DateFormat('EEE, d MMM yyyy').format(date);
}
