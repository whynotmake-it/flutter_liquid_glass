import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What every text core and field takes, as Flutter's `TextField` names it.
const _inputSet = {
  'keyboardType',
  'textInputAction',
  'textCapitalization',
  'autofillHints',
  'inputFormatters',
  'maxLength',
  'readOnly',
  'onTap',
  'onTapOutside',
  'onEditingComplete',
  'keyboardAppearance',
  'smartDashesType',
  'smartQuotesType',
  'spellCheckConfiguration',
  'undoController',
  'scrollController',
  'selectionControls',
  'cursorWidth',
  'cursorRadius',
  'mouseCursor',
};

/// What only the text field takes: lines, dots and alignment a search has no
/// use for, the states it says of itself, and the suggestions UIKit's search
/// field keeps off.
const _textOnly = {
  'maxLines',
  'minLines',
  'expands',
  'obscureText',
  'textAlign',
  'scrollPhysics',
  'states',
  'autocorrect',
  'enableSuggestions',
};

/// What one field's look names that the other's has no slot for: the text
/// field's label, notes, side views and clear button mode and the hint its
/// core reads the placeholder by, and the search field's clear label.
const _lookOnly = {
  'labelText',
  'helperText',
  'errorText',
  'prefix',
  'suffix',
  'clearButtonMode',
  'semanticHint',
  'clearSemanticLabel',
};

/// The parameters of [type]'s unnamed constructor in the API listing.
Set<String> _parameters(List<String> api, String type) {
  final start = api.indexOf('  const $type({');
  if (start < 0) return const {};
  final name = RegExp(r'(\w+)(?: = \.\.\.)?,$');
  return {
    for (final line in api.skip(start + 1).takeWhile((l) => l != '  })'))
      if (name.firstMatch(line) case final match?) match[1]!,
  };
}

Set<String> _apart(Set<String> a, Set<String> b) =>
    a.difference(b).union(b.difference(a));

void main() {
  final api = File('test/api/public_api.txt').readAsLinesSync();
  final rawText = _parameters(api, 'RawGlassTextField');
  final rawSearch = _parameters(api, 'RawGlassSearchField');
  final text = _parameters(api, 'GlassTextField');
  final search = _parameters(api, 'GlassSearchField');
  final all = {
    'RawGlassTextField': rawText,
    'RawGlassSearchField': rawSearch,
    'GlassTextField': text,
    'GlassSearchField': search,
  };

  test('each text core and field takes the whole input set', () {
    for (final MapEntry(key: type, value: parameters) in all.entries) {
      expect(parameters, contains('controller'), reason: type);
      expect(parameters.containsAll(_inputSet), isTrue, reason: type);
    }
  });

  test('the two cores, and the two fields, take the same parameters but '
      'the named exceptions', () {
    final exceptions = {..._textOnly, ..._lookOnly};
    expect(_apart(rawText, rawSearch).difference(exceptions), isEmpty);
    expect(_apart(text, search).difference(exceptions), isEmpty);
    expect(
      exceptions.difference({
        ..._apart(rawText, rawSearch),
        ..._apart(text, search),
      }),
      isEmpty,
      reason: 'an exception no pair needs',
    );
  });

  test('each field forwards its core but the builder its look replaces, and '
      'what the text field says from its placeholder and its error', () {
    expect(rawText.difference(text), {'builder', 'semanticHint', 'states'});
    expect(rawSearch.difference(search), {'builder'});
  });
}
