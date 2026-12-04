/// Child-facing text for the digital blackboard (Step 4): the live board inside the tutor page
/// and the "My boards" replay screens.
abstract final class BoardStrings {
  // Live board (handed to the tutor page as `session.boardLabels`).
  static const liveEmpty = 'Your tutor will write here.';
  static const livePlaceholder = 'Write your answer here…';
  static const liveSend = 'Send';

  /// `session.boardLabels` for the tutor page.
  static const liveLabels = {
    'empty': liveEmpty,
    'placeholder': livePlaceholder,
    'send': liveSend,
  };

  // My boards.
  static const myBoards = 'My boards';
  static const myBoardsSub = 'See what your tutor wrote again';
  static const emptyTitle = 'No boards yet';
  static const emptyBody =
      'When your tutor writes on the board while you talk, it is saved here.';
  static const replay = 'Watch again';
  static const replayFailed =
      'This board could not be opened. Please try again.';
  static String steps(int n) => n == 1 ? '1 step' : '$n steps';
  static const untitled = 'Tutor board';
}
