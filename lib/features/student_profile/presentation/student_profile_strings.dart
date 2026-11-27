/// English copy for editing a child profile.
abstract final class StudentProfileStrings {
  static const editTitle = 'Edit profile';
  static String editSubtitle(String name) => 'Changes apply to $name’s tutor';
  static const nameLabel = 'Name';
  static const nameHint = 'First name';
  static const nameInvalid = 'Enter a name between 2 and 40 letters.';
  static const schoolLabel = 'School (optional)';
  static const schoolHint = 'School name';
  static const boardLabel = 'Board';
  static const classLabel = 'Class';
  static const pickBoardFirst = 'Choose a board to see its classes.';
  static const pickClass = 'Choose a class for this board.';
  static const noClasses = 'No classes are set up for this board yet.';
  static String classChip(int grade) => 'Class $grade';
  static const mediumLabel = 'Medium of study';
  static const interestsLabel = 'Interests';
  static const interestsHelp = 'Your tutor uses these in examples.';
  static const boardChangeNote =
      'Changing the board or class changes the textbooks and lessons your tutor uses.';
  static const dailyGoalLabel = 'Daily study goal';
  static const dailyGoalHelp =
      'Minutes a day the tutor plans for (5 to 240). Default is 30 minutes.';
  static const goalDefault = 'Default';
  static const goalChoices = [15, 30, 45, 60, 90, 120, 180, 240];
  static String goalMinutes(int minutes) =>
      minutes < 60 || minutes % 60 != 0 ? '$minutes min' : '${minutes ~/ 60} h';
  static const save = 'Save changes';
  static const saved = 'Profile updated.';
}
