import 'package:flutter_test/flutter_test.dart';

/// [value] built at run time, so that const canonicalisation cannot make two
/// values identical.
double n(double value) => double.parse('$value');

/// [a] and [same], built apart, are equal and hash alike, and each of
/// [others] and [unprinted] differs from [a]. Where [prints], [a] prints as
/// [same], not as `Instance of`, and otherwise than each of [others];
/// [unprinted] differ only in what the value does not print.
void expectEqualValues(
  Object a,
  Object same,
  List<Object> others, {
  List<Object> unprinted = const [],
  bool prints = true,
}) {
  expect(identical(a, same), isFalse, reason: '$a is built anew');
  expect(a, same);
  expect(a.hashCode, same.hashCode, reason: '$a');
  for (final other in [...others, ...unprinted]) {
    expect(a, isNot(other), reason: '$a against $other');
  }
  if (!prints) return;
  expect('$a', '$same');
  expect('$a', isNot(startsWith('Instance of')));
  for (final other in others) {
    expect('$a', isNot('$other'), reason: '$other prints as $a');
  }
}

/// [expectEqualValues] of [make] built twice.
void expectValue(
  Object Function() make,
  List<Object> others, {
  List<Object> unprinted = const [],
  bool prints = true,
}) => expectEqualValues(
  make(),
  make(),
  others,
  unprinted: unprinted,
  prints: prints,
);

/// [expectValue] of [make] over [values], against [make] with each of
/// [values] moved in turn and against [others]: a value compares by every
/// field it has.
void expectEveryField(
  Object Function(List<double>) make,
  List<double> values, {
  List<Object> others = const [],
  bool prints = true,
}) => expectValue(() => make([...values.map(n)]), [
  for (var i = 0; i < values.length; i++)
    make([
      for (var j = 0; j < values.length; j++)
        n(values[j] + (j == i ? 0.125 : 0)),
    ]),
  ...others,
], prints: prints);

/// Each of [makes] built twice is equal and hashes alike, and differs from
/// every other.
void expectValuesApart(List<Object Function()> makes) {
  for (final (i, a) in makes.indexed) {
    for (final (j, b) in makes.indexed) {
      expect(a() == b(), i == j, reason: '${a()} and ${b()}');
      if (i == j) expect(a().hashCode, b().hashCode);
    }
  }
}
