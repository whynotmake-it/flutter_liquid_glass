import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/api_listing.dart';

/// Members of exported classes that may name `Spring`, each with its reason.
const _allowed = {
  // The app's own springs for a menu, over the measured law the menu keeps
  // in its tuning.
  'GlassMenuMotionStyle.GlassMenuMotionStyle',
  'GlassMenuMotionStyle.close',
  'GlassMenuMotionStyle.copyWith',
  'GlassMenuMotionStyle.highlight',
  'GlassMenuMotionStyle.open',
  'GlassMenuMotionStyle.submenu',
  // The app's own springs for a sheet, over the measured law the sheet
  // keeps in its tuning, and the law that takes them.
  'GlassSheetMotionStyle.GlassSheetMotionStyle',
  'GlassSheetMotionStyle.copyWith',
  'GlassSheetMotionStyle.flingSpring',
  'GlassSheetMotionStyle.spring',
  'SheetMotion.SheetMotion',
  'SheetMotion.SheetMotion.presented',
  // The app's own choice of spring for its theme change.
  'GlassScope.GlassScope',
  'GlassScope.themeSpring',
  // The spring of the app's own `withSpring` around a change of the items,
  // which the selector reads as its layout spring and hands on.
  'LensMotion.reslot',
  // The spring of the app's own `withSpring` around an island's arrival,
  // which the identity layer hands on.
  'GlassIslandMotion.materialize',
  'GlassIslandMotion.fadeIn',
  'GlassIslandMotion.fadeInFrom',
  // The spring of the app's own `withSpring` around a change of an island's
  // tint, which its container's resolve hands on.
  'GlassIslandMotion.tintTo',
  // The spring of the app's own `withSpring` around a union member's arrival
  // or leave, which its container's resolve hands on.
  'GlassIslandMotion.showContent',
  'GlassIslandMotion.leaveContent',
  // The app's own variant of the container law: the spring its islands move
  // on, and the springs of the partner's swell and push.
  'GlassContainerVariant.GlassContainerVariant',
  'GlassContainerVariant.spring',
  'GlassPartnerMotionStyle.GlassPartnerMotionStyle',
  'GlassPartnerMotionStyle.kickBack',
  'GlassPartnerMotionStyle.kickOut',
  'GlassPartnerMotionStyle.pulseHeightDown',
  'GlassPartnerMotionStyle.pulseUp',
  'GlassPartnerMotionStyle.pulseWidthDown',
};

final _spring = RegExp(r'\bSpring\b');
final _name = RegExp(r'(\w+)\s*(?:[({=]|$)');

String _memberName(String first, String owner) {
  final head = first
      .replaceAll(RegExp(r'@\w+\s+'), '')
      .replaceAll(RegExp(r'^(?:const|factory)\s+'), '')
      .trim();
  if (head.startsWith('$owner(') || head.startsWith('$owner.')) {
    return RegExp(r'^[\w.]+').firstMatch(head)!.group(0)!;
  }
  return _name.firstMatch(head)?.group(1) ?? head;
}

/// Lists `Class.member` for every member of an exported class in [listing]
/// whose signature names `Spring` and whose first line is not `@internal`,
/// leaving out the classes of [engine].
List<String> springMembers(String listing, {Set<String> engine = const {}}) => [
  for (final declaration in readApiListing(listing))
    if (declaration.name case final owner?
        when declaration.hasMembers && !engine.contains(owner))
      for (final member in declaration.members)
        if (member.any(_spring.hasMatch) &&
            !member.first.trimLeft().startsWith('@internal'))
          '$owner.${_memberName(member.first.trim(), owner)}',
];

void main() {
  test("the exported API names Spring only for the app's own settings", () {
    final listing = File('test/api/public_api.txt').readAsStringSync();
    final offenders = springMembers(
      listing,
      engine: motionNames(readApiListing(listing)),
    ).where((member) => !_allowed.contains(member)).toList();
    expect(
      offenders,
      isEmpty,
      reason:
          'A law keeps its springs in its @internal tuning class; these '
          'exported members name Spring:\n${offenders.join('\n')}',
    );
  });

  test('the parser finds a spring in a constructor and skips @internal', () {
    const listing = '''
class A extends Motion
  A({
    Spring spring = ...,
  })
  final double x
  @internal static const Spring hidden
  static const Spring shown
function f (see package:x/x.dart)
re-exported from package:x:
  Spring
''';
    expect(springMembers(listing), ['A.A', 'A.shown']);
  });
}
