import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/domain/repositories/learn_repository.dart';

/// Demo curriculum (Class 6 · CBSE · English medium) matching the approved design.
///
/// DEMO DATA ONLY: chapter and lesson names are placeholders for UI review. In production
/// they come from the Master Admin curriculum for the child's board and class.
///
/// Set [offline] to simulate no internet: [overview], [subject], [chapter] and [search]
/// throw a network [Failure]; [downloads] still works.
class MockLearnRepository implements LearnRepository {
  MockLearnRepository({this.offline = false});

  bool offline;

  static const _latency = Duration(milliseconds: 250);

  static const _subjects = [
    LearnSubject(
      id: 'maths',
      name: 'Maths',
      kind: SubjectKind.maths,
      currentChapter: 5,
      totalChapters: 14,
    ),
    LearnSubject(
      id: 'science',
      name: 'Science',
      kind: SubjectKind.science,
      currentChapter: 4,
      totalChapters: 12,
    ),
    LearnSubject(
      id: 'english',
      name: 'English',
      kind: SubjectKind.english,
      currentChapter: 6,
      totalChapters: 10,
    ),
    LearnSubject(
      id: 'hindi',
      name: 'Hindi',
      kind: SubjectKind.hindi,
      currentChapter: 3,
      totalChapters: 12,
    ),
    LearnSubject(
      id: 'social-science',
      name: 'Social Science',
      kind: SubjectKind.socialScience,
      currentChapter: 2,
      totalChapters: 16,
    ),
    LearnSubject(
      id: 'computer',
      name: 'Computer',
      kind: SubjectKind.computer,
      currentChapter: 4,
      totalChapters: 8,
    ),
  ];

  static const _shadows = LessonSummary(
    id: 'sci-4-1',
    title: 'Shadows and how they form',
    duration: '9:05',
    status: ProgressStatus.done,
    subjectName: 'Science',
    chapterNumber: 4,
    minutes: 9,
    doubtsAsked: 1,
    watchedLabel: 'Watched yesterday',
    downloadSizeMb: 41,
    watchedFraction: 1,
  );
  static const _reflection = LessonSummary(
    id: 'sci-4-2',
    title: 'Laws of reflection',
    duration: '11:30',
    status: ProgressStatus.inProgress,
    subjectName: 'Science',
    chapterNumber: 4,
    resumeAt: '4:12',
    minutes: 12,
    downloadSizeMb: 48,
    watchedFraction: 0.37,
  );
  static const _mirrors = LessonSummary(
    id: 'sci-4-3',
    title: 'Plane mirrors',
    duration: '9:00',
    status: ProgressStatus.notStarted,
    subjectName: 'Science',
    chapterNumber: 4,
    minutes: 9,
    downloadSizeMb: 39,
  );

  static const _scienceChapters = [
    ('Food: where does it come from?', 4, 32),
    ('Components of food', 5, 40),
    ('Fibre to fabric', 4, 30),
    ('Light, shadows & reflection', 6, 48),
    ('Electricity and circuits', 5, 42),
    ('Fun with magnets', 4, 35),
    ('Water', 4, 30),
    ('Air around us', 4, 28),
    ('Garbage in, garbage out', 3, 25),
    ('Getting to know plants', 5, 40),
    ('Body movements', 5, 38),
    ('Living things and their surroundings', 5, 40),
  ];

  Future<void> _wait() async {
    await Future<void>.delayed(_latency);
    if (offline) throw const Failure.network();
  }

  LearnSubject _subject(String id) => _subjects.firstWhere(
    (s) => s.id == id,
    orElse: () => throw const Failure(
      code: 'NOT_FOUND',
      message: 'This subject is not available.',
      statusCode: 404,
    ),
  );

  @override
  Future<LearnOverview> overview(String studentId) async {
    await _wait();
    return const LearnOverview(
      grade: 6,
      board: 'CBSE',
      medium: 'English',
      subjects: _subjects,
      recentlyWatched: [_shadows],
    );
  }

  @override
  Future<SubjectChapters> subject(String studentId, String subjectId) async {
    await _wait();
    final subject = _subject(subjectId);
    final titles = subjectId == 'science'
        ? _scienceChapters
        : [
            for (var i = 1; i <= subject.totalChapters; i++)
              ('Chapter $i', 4, 30),
          ];
    final current = subject.currentChapter;
    return SubjectChapters(
      subject: subject,
      grade: 6,
      board: 'CBSE',
      chapters: [
        for (var i = 0; i < titles.length; i++)
          ChapterSummary(
            id: '${subject.id}-ch${i + 1}',
            number: i + 1,
            title: titles[i].$1,
            lessonCount: titles[i].$2,
            minutes: titles[i].$3,
            status: i + 1 < current
                ? ProgressStatus.done
                : i + 1 == current
                ? ProgressStatus.inProgress
                : ProgressStatus.notStarted,
            progress: i + 1 < current ? 1 : (i + 1 == current ? 0.7 : 0),
          ),
      ],
    );
  }

  @override
  Future<ChapterDetail> chapter(
    String studentId,
    String subjectId,
    String chapterId,
  ) async {
    final chapters = await subject(studentId, subjectId);
    final summary = chapters.chapters.firstWhere(
      (c) => c.id == chapterId,
      orElse: () => throw const Failure(
        code: 'NOT_FOUND',
        message: 'This chapter is not available.',
        statusCode: 404,
      ),
    );
    final lessons = chapterId == 'science-ch4'
        ? const [
            LessonSummary(
              id: 'sci-4-0',
              title: 'What is light?',
              duration: '8:20',
              status: ProgressStatus.done,
              minutes: 8,
              watchedFraction: 1,
            ),
            _shadows,
            _reflection,
            _mirrors,
            LessonSummary(
              id: 'sci-4-4',
              title: 'Curved mirrors',
              duration: '7:45',
              status: ProgressStatus.notStarted,
              minutes: 8,
            ),
            LessonSummary(
              id: 'sci-4-5',
              title: 'Light and colours',
              duration: '6:30',
              status: ProgressStatus.notStarted,
              minutes: 7,
            ),
          ]
        : [
            for (var i = 1; i <= summary.lessonCount; i++)
              LessonSummary(
                id: '$chapterId-l$i',
                title: 'Lesson $i',
                duration: '8:00',
                status: summary.status == ProgressStatus.done
                    ? ProgressStatus.done
                    : ProgressStatus.notStarted,
                minutes: 8,
                watchedFraction: summary.status == ProgressStatus.done ? 1 : 0,
              ),
          ];
    return ChapterDetail(
      id: summary.id,
      subjectId: subjectId,
      subjectName: chapters.subject.name,
      number: summary.number,
      title: summary.title,
      minutes: summary.minutes,
      progress: summary.progress,
      lessons: lessons,
      practice: ChapterPractice(
        testId: '$chapterId-practice',
        questionCount: 10,
        unlocksAfterLesson: 4,
        locked: summary.status != ProgressStatus.done,
      ),
    );
  }

  static const _searchIndex = [
    (_reflection, ['reflection', 'mirror', 'light', 'angle']),
    (_mirrors, ['reflection', 'mirror', 'image', 'light']),
    (_shadows, ['shadow', 'light', 'opaque']),
  ];
  static const _concepts = [
    ConceptHit(
      name: 'Laws of reflection',
      subjectId: 'science',
      level: ConceptLevel.improving,
    ),
    ConceptHit(
      name: 'Lateral inversion',
      subjectId: 'science',
      level: ConceptLevel.needsSupport,
    ),
    ConceptHit(
      name: 'How shadows form',
      subjectId: 'science',
      level: ConceptLevel.mastered,
    ),
  ];
  static const _conceptKeywords = [
    ['reflection', 'mirror', 'angle'],
    ['reflection', 'mirror', 'image', 'inversion'],
    ['shadow', 'light'],
  ];

  @override
  Future<SearchResults> search(String studentId, String query) async {
    await _wait();
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const SearchResults();
    bool hit(String title, List<String> keywords) =>
        title.toLowerCase().contains(q) || keywords.any((k) => k.startsWith(q));
    return SearchResults(
      lessons: [
        for (final (lesson, keywords) in _searchIndex)
          if (hit(lesson.title, keywords)) lesson,
      ],
      concepts: [
        for (var i = 0; i < _concepts.length; i++)
          if (hit(_concepts[i].name, _conceptKeywords[i])) _concepts[i],
      ],
      doubts: [
        if ('why are both angles always equal reflection'.contains(q))
          const DoubtHit(
            question: 'Why are both angles always equal?',
            meta: 'Science · in video at 04:12',
          ),
      ],
    );
  }

  @override
  Future<List<LessonSummary>> downloads(String studentId) async {
    await Future<void>.delayed(_latency);
    return const [_reflection, _mirrors, _shadows];
  }
}
