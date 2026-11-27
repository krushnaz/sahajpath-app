import 'package:equatable/equatable.dart';

/// Everything child setup offers, managed by Master Admin (`GET /setup-options`):
/// boards → classes → subjects come from Curriculum; languages and interests from
/// App setup options. The app never hard-codes these lists in real mode.
class SetupOptions extends Equatable {
  const SetupOptions({
    required this.boards,
    required this.languages,
    required this.interests,
  });

  final List<SetupBoard> boards;
  final List<SetupLanguage> languages;
  final List<SetupInterest> interests;

  /// Every class number offered by at least one board, ascending.
  List<int> get gradeNumbers {
    final numbers = {
      for (final board in boards)
        for (final grade in board.grades) grade.number,
    }.toList()..sort();
    return numbers;
  }

  /// Classes offered by [board] (none when the board is unknown), ascending.
  List<SetupGrade> gradesFor(String? board) {
    for (final b in boards) {
      if (b.code == board) {
        return [...b.grades]..sort((a, c) => a.number.compareTo(c.number));
      }
    }
    return const [];
  }

  /// Boards that teach class [grade] (all boards when [grade] is null).
  List<SetupBoard> boardsFor(int? grade) => grade == null
      ? boards
      : boards.where((b) => b.grades.any((g) => g.number == grade)).toList();

  /// Subjects of [board] for class [grade]; empty when either is unknown.
  List<SetupSubject> subjectsFor(String? board, int? grade) {
    for (final b in boards) {
      if (b.code != board) continue;
      for (final g in b.grades) {
        if (g.number == grade) return g.subjects;
      }
    }
    return const [];
  }

  String boardName(String code) {
    for (final b in boards) {
      if (b.code == code) return b.name;
    }
    return code;
  }

  String languageName(String code) {
    for (final l in languages) {
      if (l.code == code) return l.name;
    }
    return code;
  }

  String? interestEmoji(String label) {
    for (final i in interests) {
      if (i.label == label) return i.emoji;
    }
    return null;
  }

  String subjectName(String id) {
    for (final b in boards) {
      for (final g in b.grades) {
        for (final s in g.subjects) {
          if (s.id == id) return s.name;
        }
      }
    }
    return id;
  }

  @override
  List<Object?> get props => [boards, languages, interests];
}

class SetupBoard extends Equatable {
  const SetupBoard({
    required this.code,
    required this.name,
    required this.grades,
  });

  /// Stored on the child profile.
  final String code;
  final String name;
  final List<SetupGrade> grades;

  @override
  List<Object?> get props => [code, name, grades];
}

class SetupGrade extends Equatable {
  const SetupGrade({
    required this.number,
    required this.name,
    required this.subjects,
  });

  final int number;
  final String name;
  final List<SetupSubject> subjects;

  @override
  List<Object?> get props => [number, name, subjects];
}

class SetupSubject extends Equatable {
  const SetupSubject({required this.id, required this.name, this.code});

  final String id;
  final String name;
  final String? code;

  @override
  List<Object?> get props => [id, name, code];
}

class SetupLanguage extends Equatable {
  const SetupLanguage({
    required this.code,
    required this.name,
    this.nativeName,
  });

  /// Stored on the child profile as the medium (`en`, `hi`, `mr`, ...).
  final String code;
  final String name;
  final String? nativeName;

  /// "हिन्दी Hindi" when a native name differs, else "English".
  String get label =>
      nativeName != null && nativeName != name ? '$nativeName $name' : name;

  @override
  List<Object?> get props => [code, name, nativeName];
}

class SetupInterest extends Equatable {
  const SetupInterest({required this.label, this.emoji});

  /// Stored on the child profile.
  final String label;
  final String? emoji;

  @override
  List<Object?> get props => [label, emoji];
}
