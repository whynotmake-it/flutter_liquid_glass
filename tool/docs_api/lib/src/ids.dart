import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:api_listing/src/listing.dart' show exportedElements;
import 'package:api_listing/src/package.dart';

/// The packages of this workspace the site documents, lowest first.
const documentedPackages = [
  'liquid_glass_renderer',
  'apple_liquid_glass',
  'apple_liquid_glass_test',
];

/// The packages `api.flutter.dev` documents beside Flutter itself.
const _flutterSdkPackages = {
  'flutter',
  'flutter_test',
  'flutter_driver',
  'flutter_localizations',
  'flutter_web_plugins',
  'integration_test',
};

const _flutterDocs = 'https://api.flutter.dev/flutter';

const _operators = {
  '[]': 'get',
  '[]=': 'put',
  '~': 'bitwise_negate',
  '==': 'equals',
  '-': 'minus',
  'unary-': 'unary_minus',
  '+': 'plus',
  '*': 'multiply',
  '/': 'divide',
  '<': 'less',
  '>': 'greater',
  '>=': 'greater_equal',
  '<=': 'less_equal',
  '<<': 'shift_left',
  '>>': 'shift_right',
  '>>>': 'triple_shift',
  '^': 'bitwise_exclusive_or',
  '|': 'bitwise_or',
  '&': 'bitwise_and',
  '~/': 'truncate_divide',
  '%': 'modulo',
};

/// Where a link to an element goes: the id of a symbol or member the site
/// documents, or the address of its page in another package's docs.
typedef ElementLink = ({String? id, String? url});

/// A link to nothing: the element is not public, or has no page.
const ElementLink noLink = (id: null, url: null);

/// The ids of the public symbols of [documentedPackages] and of their
/// members, and the addresses of the elements other packages document.
///
/// An id is `<declaring package>/<Name>`, such as
/// `apple_liquid_glass/GlassButton`, whichever library exports it. A member
/// is `<id>#<member>`, an unnamed constructor `<id>#new`, an operator
/// `<id>#operator ==`. A named constructor is `<id>#<name>` too, or
/// `<id>#new.<name>` where the class has a member of that name.
///
/// Elements are told apart by their library and name, so the ids made from
/// one analysis session hold for the elements of another.
final class SymbolIds {
  SymbolIds._(
    this.packages,
    this.documented,
    this._public,
    this._ownersOfPrivateMixins,
  );

  /// Every package of the package config the ids were loaded with, by name.
  final Map<String, Package> packages;

  /// The names of the packages the site documents, lowest first.
  final List<String> documented;

  final Map<String, String> _public;
  final Map<String, String> _ownersOfPrivateMixins;

  /// Reads what the public libraries of [documented] export.
  ///
  /// [session] must be able to resolve every one of [documented], as the
  /// session of a package that depends on them all can, and [packages] is
  /// that package's config (see [packageConfig]).
  static Future<SymbolIds> load(
    AnalysisSession session,
    Map<String, Package> packages, {
    List<String> documented = documentedPackages,
  }) async {
    final public = <String, String>{};
    final keys = <String, String>{};
    final owners = <String, String>{};
    for (final package in documented) {
      for (final path in publicLibraries(packages[package]!.lib)) {
        final uri = 'package:$package/$path';
        final result = await session.getLibraryByUri(uri);
        if (result is! LibraryElementResult) {
          throw StateError('Cannot resolve $uri: $result');
        }
        for (final element in exportedElements(result.element)) {
          final declaring = _packageOf(element);
          if (!documented.contains(declaring)) continue;
          final key = _key(element);
          final id = '$declaring/${element.name}';
          if (keys[id] case final other? when other != key) {
            throw StateError('$id names both $other and $key');
          }
          keys[id] = key;
          public[key] = id;
          if (element is! InterfaceElement) continue;
          for (final mixin in element.mixins) {
            if (mixin.element.isPrivate) owners[_key(mixin.element)] = id;
          }
        }
      }
    }
    return SymbolIds._(packages, documented, public, owners);
  }

  /// The ids of every public symbol, sorted.
  List<String> get symbols {
    final ids = _public.values.toList();
    ids.sort();
    return ids;
  }

  /// Whether a package the site documents declares [element], public or not.
  bool isDocumented(Element element) =>
      documented.contains(_packageOf(element));

  /// The id of [element], a public symbol or a public member of one; null for
  /// any other element.
  ///
  /// A member a private mixin adds to a class (`with _$Name`, as generated
  /// code does) has the id of the class's own member.
  String? idOf(Element element) {
    final target = _target(element);
    if (target == null) return null;
    final enclosing = target.enclosingElement;
    if (enclosing is! InstanceElement) return _public[_key(target)];
    final owner = _public[_key(enclosing)];
    final id = owner ?? _ownersOfPrivateMixins[_key(enclosing)];
    if (id == null || !target.isPublic) return null;
    return '$id#${_anchor(target)}';
  }

  /// The address of the page of [element] in the docs of the Dart or Flutter
  /// SDK or of a package on pub.dev; null for an element that is not public
  /// or that this site documents itself.
  String? urlOf(Element element) {
    final target = _target(element);
    if (target == null || idOf(target) != null) return null;
    final enclosing = target.enclosingElement;
    if (enclosing is! InstanceElement) return _page(target);
    if (!target.isPublic) return null;
    final page = _page(enclosing);
    if (page == null) return null;
    if (target case FieldElement(isEnumConstant: true)) {
      return '$page#${target.name}';
    }
    final folder = page.replaceFirst(
      RegExp(r'(-class|-mixin|-extension-type)?\.html$'),
      '',
    );
    return '$folder/${_memberFile(target, enclosing.name!)}.html';
  }

  /// The [idOf] or else the [urlOf] an element.
  ElementLink linkOf(Element element) {
    final id = idOf(element);
    return id != null ? (id: id, url: null) : (id: null, url: urlOf(element));
  }

  String? _page(Element element) {
    final directory = _directory(element);
    if (directory == null) return null;
    final name = element.name!;
    final file = switch (element) {
      ClassElement() => '$name-class',
      MixinElement() => '$name-mixin',
      ExtensionTypeElement() => '$name-extension-type',
      TopLevelVariableElement(isConst: true) => '$name-constant',
      _ => name,
    };
    return '$directory/$file.html';
  }

  String? _directory(Element element) {
    if (!element.isPublic || element.name == null) return null;
    final uri = element.library?.uri;
    if (uri == null) return null;
    if (uri.isScheme('dart')) {
      return uri.path.startsWith('_') ? null : '$_flutterDocs/dart-${uri.path}';
    }
    if (!uri.isScheme('package')) return null;
    final [package, ...path] = uri.pathSegments;
    if (package == 'flutter') {
      final library = path.first == 'src' ? path[1] : path.first;
      return '$_flutterDocs/${library.replaceFirst('.dart', '')}';
    }
    if (_flutterSdkPackages.contains(package)) {
      return '$_flutterDocs/$package';
    }
    final lib = packages[package]?.lib;
    if (lib == null || documented.contains(package)) return null;
    final libraries = publicLibraries(lib);
    final library = [
      if (path.length > 2) path[1],
      path.last.replaceFirst('.dart', ''),
      package,
    ].where((name) => libraries.contains('$name.dart')).firstOrNull;
    return library == null
        ? null
        : 'https://pub.dev/documentation/$package/latest/$library';
  }
}

String _anchor(Element member) {
  final name = memberName(member);
  if (member is! ConstructorElement || name == 'new') return name;
  final type = member.enclosingElement;
  final isTaken =
      type.getGetter(name) != null ||
      type.getSetter(name) != null ||
      type.getMethod(name) != null;
  return isTaken ? 'new.$name' : name;
}

/// The name a member shows: `new` for an unnamed constructor, `operator ==`
/// for an operator, and a setter's without its `=`.
String memberName(Element member) => switch (member) {
  ConstructorElement(:final name) => name ?? 'new',
  MethodElement(isOperator: true) => 'operator ${member.lookupName}',
  _ => member.name!,
};

String _memberFile(Element member, String type) => switch (member) {
  ConstructorElement(name: null || 'new') => type,
  ConstructorElement(:final name) => '$type.$name',
  MethodElement(isOperator: true, :final lookupName) =>
    'operator_${_operators[lookupName] ?? lookupName}',
  FieldElement(isConst: true) => '${member.name}-constant',
  _ => member.name!,
};

/// The declaration a link to [element] is about: the field behind its getter
/// or its initializing parameter, the declared member behind a substituted
/// one.
Element? _target(Element element) => switch (element.baseElement) {
  FieldFormalParameterElement(:final field) => field?.baseElement,
  FormalParameterElement() || TypeParameterElement() => null,
  LocalVariableElement() || LocalFunctionElement() => null,
  PropertyAccessorElement(:final variable) => variable.baseElement,
  final base => base,
};

String _key(Element element) => '${element.library?.uri}::${element.name}';

String? _packageOf(Element element) {
  final uri = element.library?.uri;
  return uri != null && uri.isScheme('package') ? uri.pathSegments.first : null;
}
