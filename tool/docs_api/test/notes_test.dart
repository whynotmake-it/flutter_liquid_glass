import 'package:docs_api/src/notes.dart';
import 'package:test/test.dart';

void main() {
  void reads(String doc, String as) => expect(withoutPrivateNotes(doc), as);

  test('leaves other text alone', () {
    const doc = 'A slider (see `min` and `max`).\n\nIt stands near its end.';
    reads(doc, doc);
  });

  test('drops the pages it cites', () {
    reads(
      'Measured on iOS 27 (slider passport, "Pull; far"): 14 points.',
      'Measured on iOS 27: 14 points.',
    );
    reads(
      'Measured on the iOS 27.2 simulator\n(bars passport, "Title (large),\n'
          'inline"). It fades.',
      'Measured on the iOS 27.2 simulator. It fades.',
    );
  });

  test('keeps what else the parentheses say', () {
    reads(
      'It grows (islands passport, timing; iOS 27.2: 0.2 s at (200, 300)).',
      'It grows (iOS 27.2: 0.2 s at (200, 300)).',
    );
    reads('Measured (iOS 27.2, the sheet passport).', 'Measured (iOS 27.2).');
    reads(
      'By size (as on iOS (roughly); the tab bar passport tells more).',
      'By size (as on iOS (roughly)).',
    );
  });

  test('drops a sentence about the notes', () {
    reads(
      'A number says where it comes from. The passport in\nparentheses names '
          'its page, 2.1 or later. One without says so.',
      'A number says where it comes from. One without says so.',
    );
  });

  test('says what NEAR means', () {
    reads(
      'NEAR: the dim keeps its spring.',
      'Approximate: the dim keeps its spring.',
    );
    reads(
      'Not measured. NEAR, ours: 24.',
      "Not measured. Approximate, the library's own: 24.",
    );
    reads(
      "Follows the recipe (NEAR, invisible).",
      'Follows the recipe (approximate, invisible).',
    );
  });
}
