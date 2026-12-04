import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_sheet.dart';

LiveTutorSession _session({
  List<int> pages = const [],
  List<String> titles = const [],
}) => LiveTutorSession(
  id: 's1',
  clientUrl: Uri.parse('https://api.example/tutor/live-client'),
  maxDuration: const Duration(minutes: 5),
  voiceLeftToday: const Duration(minutes: 5),
  hasAvatar: false,
  sourcePages: pages,
  sourceTitles: titles,
  raw: const {},
);

void main() {
  group('tutor source label (DEC-024)', () {
    test('names the approved chapter notes the tutor teaches from', () {
      expect(
        LiveTutorStrings.source(
          _session(
            titles: [
              'Topic: Reflection',
              'Concept: Plane mirror',
              'Chapter: Light',
            ],
          ),
        ),
        'From this chapter · Reflection, Plane mirror',
      );
    });

    test('falls back to textbook pages from an older server', () {
      expect(
        LiveTutorStrings.source(_session(pages: [56, 58])),
        'Using your textbook · pages 56, 58',
      );
    });

    test('shows nothing without a source', () {
      expect(LiveTutorStrings.source(_session()), isNull);
      expect(LiveTutorStrings.source(null), isNull);
    });
  });
}
