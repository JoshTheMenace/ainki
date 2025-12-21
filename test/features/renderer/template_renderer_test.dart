import 'package:flutter_test/flutter_test.dart';
import 'package:ainki/features/renderer/template_renderer.dart';
import 'package:ainki/features/deck/domain/entities/entities.dart';

void main() {
  group('TemplateRenderer', () {
    late TemplateRenderer renderer;

    setUp(() {
      renderer = TemplateRenderer();
    });

    group('Basic card rendering', () {
      test('renders simple field substitution', () {
        final noteType = NoteType(
          id: 1,
          name: 'Basic',
          fields: [
            const FieldDefinition(name: 'Front', ordinal: 0),
            const FieldDefinition(name: 'Back', ordinal: 1),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}}',
              answerFormat: '{{FrontSide}}<hr>{{Back}}',
            ),
          ],
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Question text', 'Back': 'Answer text'},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.questionHtml, 'Question text');
        expect(result.answerHtml, 'Question text<hr>Answer text');
      });

      test('renders multiple fields', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [
            const FieldDefinition(name: 'Word', ordinal: 0),
            const FieldDefinition(name: 'Reading', ordinal: 1),
            const FieldDefinition(name: 'Meaning', ordinal: 2),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '<div>{{Word}}</div>',
              answerFormat: '{{FrontSide}}<div>{{Reading}}</div><div>{{Meaning}}</div>',
            ),
          ],
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {
            'Word': '食べる',
            'Reading': 'たべる',
            'Meaning': 'to eat',
          },
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.questionHtml, '<div>食べる</div>');
        expect(result.answerHtml.contains('たべる'), true);
        expect(result.answerHtml.contains('to eat'), true);
      });

      test('handles missing fields gracefully', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [
            const FieldDefinition(name: 'Front', ordinal: 0),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}} {{MissingField}}',
              answerFormat: '{{Back}}',
            ),
          ],
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Hello'},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.questionHtml, 'Hello ');
      });
    });

    group('Conditional rendering', () {
      test('shows content when field is non-empty', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [
            const FieldDefinition(name: 'Front', ordinal: 0),
            const FieldDefinition(name: 'Extra', ordinal: 1),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}}{{#Extra}}<br>{{Extra}}{{/Extra}}',
              answerFormat: '',
            ),
          ],
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Hello', 'Extra': 'World'},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.questionHtml, 'Hello<br>World');
      });

      test('hides content when field is empty', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [
            const FieldDefinition(name: 'Front', ordinal: 0),
            const FieldDefinition(name: 'Extra', ordinal: 1),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}}{{#Extra}}<br>{{Extra}}{{/Extra}}',
              answerFormat: '',
            ),
          ],
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Hello', 'Extra': ''},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.questionHtml, 'Hello');
      });

      test('handles negative conditionals', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [
            const FieldDefinition(name: 'Front', ordinal: 0),
            const FieldDefinition(name: 'Extra', ordinal: 1),
          ],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}}{{^Extra}}(no extra){{/Extra}}',
              answerFormat: '',
            ),
          ],
        );

        // With empty Extra
        final note1 = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Hello', 'Extra': ''},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result1 = renderer.render(
          note: note1,
          noteType: noteType,
          templateOrdinal: 0,
        );
        expect(result1.questionHtml, 'Hello(no extra)');

        // With non-empty Extra
        final note2 = Note(
          id: 1,
          guid: 'test-guid-2',
          noteTypeId: 1,
          fields: {'Front': 'Hello', 'Extra': 'World'},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result2 = renderer.render(
          note: note2,
          noteType: noteType,
          templateOrdinal: 0,
        );
        expect(result2.questionHtml, 'Hello');
      });
    });

    group('CSS handling', () {
      test('includes CSS from note type', () {
        final noteType = NoteType(
          id: 1,
          name: 'Test',
          fields: [const FieldDefinition(name: 'Front', ordinal: 0)],
          templates: [
            const CardTemplate(
              name: 'Card 1',
              ordinal: 0,
              questionFormat: '{{Front}}',
              answerFormat: '',
            ),
          ],
          css: '.card { background: blue; }',
        );

        final note = Note(
          id: 1,
          guid: 'test-guid',
          noteTypeId: 1,
          fields: {'Front': 'Hello'},
          createdAt: 0,
          modifiedAt: 0,
        );

        final result = renderer.render(
          note: note,
          noteType: noteType,
          templateOrdinal: 0,
        );

        expect(result.css, '.card { background: blue; }');
      });
    });
  });

  group('ClozeProcessor', () {
    late ClozeProcessor processor;

    setUp(() {
      processor = ClozeProcessor();
    });

    group('Question processing', () {
      test('hides active cloze with blank', () {
        final result = processor.processQuestion(
          'The {{c1::capital}} of France is Paris.',
          1,
        );
        expect(result, contains('[...]'));
        expect(result, isNot(contains('capital')));
      });

      test('shows hint if provided', () {
        final result = processor.processQuestion(
          'The {{c1::capital::city type}} of France is Paris.',
          1,
        );
        expect(result, contains('[city type]'));
      });

      test('shows other clozes as text', () {
        final result = processor.processQuestion(
          '{{c1::Paris}} is the {{c2::capital}} of France.',
          1,
        );
        expect(result, contains('[...]'));
        expect(result, contains('capital'));
      });
    });

    group('Answer processing', () {
      test('highlights active cloze answer', () {
        final result = processor.processAnswer(
          'The {{c1::capital}} of France is Paris.',
          1,
        );
        expect(result, contains('cloze-answer'));
        expect(result, contains('capital'));
      });

      test('shows other clozes as plain text', () {
        final result = processor.processAnswer(
          '{{c1::Paris}} is the {{c2::capital}} of France.',
          1,
        );
        expect(result, contains('Paris'));
        expect(result, contains('capital'));
      });
    });

    group('Cloze counting', () {
      test('counts unique clozes', () {
        expect(
          processor.countClozes('{{c1::a}} and {{c2::b}}'),
          2,
        );
        expect(
          processor.countClozes('{{c1::a}} and {{c1::b}}'),
          1,
        );
        expect(
          processor.countClozes('no clozes here'),
          0,
        );
      });

      test('gets cloze ordinals', () {
        final ordinals = processor.getClozeOrdinals(
          '{{c1::a}} {{c3::b}} {{c1::c}}',
        );
        expect(ordinals, {1, 3});
      });
    });
  });

  group('MediaResolver', () {
    test('resolves sound references', () {
      final resolver = MediaResolver((filename) => '/path/to/$filename');
      final result = resolver.resolve('Word: test [sound:audio.mp3]');

      expect(result, contains('<audio'));
      expect(result, contains('/path/to/audio.mp3'));
    });

    test('resolves image sources', () {
      final resolver = MediaResolver((filename) => '/path/to/$filename');
      final result = resolver.resolve('<img src="image.jpg">');

      expect(result, contains('file:///path/to/image.jpg'));
    });

    test('preserves full URLs', () {
      final resolver = MediaResolver((filename) => '/path/to/$filename');
      final result = resolver.resolve('<img src="https://example.com/image.jpg">');

      expect(result, contains('https://example.com/image.jpg'));
    });
  });
}
