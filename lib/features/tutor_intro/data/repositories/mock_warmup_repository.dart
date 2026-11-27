import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/repositories/warmup_repository.dart';

/// Demo warm-up (Class 6 · CBSE) used until the assessment API exists.
class MockWarmupRepository implements WarmupRepository {
  MockWarmupRepository();

  final answers = <String, int?>{};

  static const _latency = Duration(milliseconds: 250);

  @override
  Future<List<WarmupSubject>> subjects(String studentId) async {
    await Future<void>.delayed(_latency);
    return const [
      WarmupSubject(id: 'maths', name: 'Maths', questionCount: 5, minutes: 2),
      WarmupSubject(
        id: 'science',
        name: 'Science',
        questionCount: 5,
        minutes: 2,
      ),
      WarmupSubject(
        id: 'english',
        name: 'English',
        questionCount: 4,
        minutes: 2,
      ),
    ];
  }

  @override
  Future<List<WarmupQuestion>> questions(Student child) async {
    await Future<void>.delayed(_latency);
    final childName = child.name;
    return [
      const WarmupQuestion(
        id: 'm1',
        subject: 'Maths',
        topic: 'Fractions',
        prompt: 'What is 3/4 + 1/4?',
        options: ['1/2', '1', '4/8', '3/16'],
        correctIndex: 1,
        explanation:
            '3 quarters and 1 quarter make 4 quarters, which is 1 whole.',
      ),
      const WarmupQuestion(
        id: 'm2',
        subject: 'Maths',
        topic: 'Decimals',
        prompt: 'Which is bigger: 0.5 or 0.45?',
        options: ['0.5', '0.45', 'They are equal', 'Can’t tell'],
        correctIndex: 0,
        explanation: '0.5 is the same as 0.50, and 50 hundredths is more than 45 hundredths.',
      ),
      WarmupQuestion(
        id: 'm3',
        subject: 'Maths',
        topic: 'Fractions',
        prompt:
            '$childName hit 3 fours in 12 balls. What fraction of the balls were fours?',
        options: const ['1/3', '1/4', '3/4', '1/12'],
        correctIndex: 1,
        explanation:
            '3 fours out of 12 balls = 3/12, which is the same as 1/4.',
        personalisedFor: 'cricket',
      ),
      const WarmupQuestion(
        id: 'm4',
        subject: 'Maths',
        topic: 'Percentages',
        prompt: 'What is 25% of 80?',
        options: ['20', '25', '40', '16'],
        correctIndex: 0,
        explanation: '25% is one quarter, and a quarter of 80 is 20.',
      ),
      const WarmupQuestion(
        id: 'm5',
        subject: 'Maths',
        topic: 'Decimals',
        prompt: 'Round 4.68 to one decimal place.',
        options: ['4.6', '4.7', '5.0', '4.68'],
        correctIndex: 1,
        explanation: 'The hundredths digit is 8, so 4.6 rounds up to 4.7.',
      ),
      const WarmupQuestion(
        id: 's1',
        subject: 'Science',
        topic: 'Light',
        prompt: 'Which of these gives out its own light?',
        options: ['The Moon', 'A mirror', 'The Sun', 'A wall'],
        correctIndex: 2,
        explanation: 'The Sun makes its own light. The Moon and mirrors only reflect it.',
        personalisedFor: 'space',
      ),
      const WarmupQuestion(
        id: 's2',
        subject: 'Science',
        topic: 'Light',
        prompt: 'A shadow forms when light is…',
        options: [
          'reflected',
          'blocked by an object',
          'absorbed by air',
          'bent by water',
        ],
        correctIndex: 1,
        explanation:
            'An opaque object blocks light, leaving a dark area behind it.',
      ),
      const WarmupQuestion(
        id: 's3',
        subject: 'Science',
        topic: 'Light',
        prompt: 'Which material is opaque?',
        options: ['Clear glass', 'Wood', 'Clean water', 'Air'],
        correctIndex: 1,
        explanation: 'Light cannot pass through wood, so it is opaque.',
      ),
      const WarmupQuestion(
        id: 's4',
        subject: 'Science',
        topic: 'Food',
        prompt: 'Plants make their food in their…',
        options: ['roots', 'leaves', 'flowers', 'seeds'],
        correctIndex: 1,
        explanation: 'Leaves use sunlight to make food for the plant.',
      ),
      const WarmupQuestion(
        id: 's5',
        subject: 'Science',
        topic: 'Components of food',
        prompt: 'Which part of our food gives us the most energy?',
        options: ['Carbohydrates', 'Vitamins', 'Water', 'Minerals'],
        correctIndex: 0,
        explanation:
            'Carbohydrates, like rice and roti, are our main energy food.',
      ),
      const WarmupQuestion(
        id: 'e1',
        subject: 'English',
        topic: 'Grammar',
        prompt: 'Which word is the noun? “The kite flew high.”',
        options: ['flew', 'high', 'kite', 'The'],
        correctIndex: 2,
        explanation: '“Kite” names a thing, so it is the noun.',
      ),
      const WarmupQuestion(
        id: 'e2',
        subject: 'English',
        topic: 'Grammar',
        prompt: 'What is the past tense of “run”?',
        options: ['runned', 'ran', 'running', 'runs'],
        correctIndex: 1,
        explanation: '“Run” is irregular: today I run, yesterday I ran.',
      ),
      const WarmupQuestion(
        id: 'e3',
        subject: 'English',
        topic: 'Vocabulary',
        prompt: 'Which word means the opposite of “brave”?',
        options: ['bold', 'fearless', 'timid', 'strong'],
        correctIndex: 2,
        explanation: '“Timid” means easily frightened — the opposite of brave.',
      ),
      const WarmupQuestion(
        id: 'e4',
        subject: 'English',
        topic: 'Grammar',
        prompt: 'Choose the correct sentence.',
        options: [
          'She don’t like milk.',
          'She doesn’t like milk.',
          'She not like milk.',
          'She doesn’t likes milk.',
        ],
        correctIndex: 1,
        explanation:
            'With “she”, we use “doesn’t” followed by the base verb “like”.',
      ),
    ];
  }

  @override
  Future<void> recordAnswer({
    required String studentId,
    required String questionId,
    int? chosenIndex,
  }) async {
    answers[questionId] = chosenIndex;
  }

  @override
  Future<StartingPoint> startingPoint(String studentId) async {
    await Future<void>.delayed(_latency);
    return const StartingPoint(
      subjects: [
        SubjectStartingPoint(
          subject: 'Maths',
          percent: 0.72,
          note: 'Work on: Decimals',
          level: SubjectLevel.practising,
        ),
        SubjectStartingPoint(
          subject: 'Science',
          percent: 0.48,
          note: 'Focus: Light',
          level: SubjectLevel.needsSupport,
        ),
        SubjectStartingPoint(
          subject: 'English',
          percent: 0.86,
          note: 'Strong: Grammar',
          level: SubjectLevel.improving,
        ),
      ],
      planLessons: 2,
      planPractice: 1,
      planMinutes: 45,
    );
  }
}
