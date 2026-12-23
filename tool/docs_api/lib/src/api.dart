import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/analysis/session.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:api_listing/src/listing.dart' show exportedElements;
import 'package:api_listing/src/package.dart';
import 'package:docs_api/src/api_docs.dart';
import 'package:docs_api/src/api_signatures.dart';
import 'package:docs_api/src/ids.dart';

/// The longest initializer a constant shows.
const _longestValue = 600;

/// The longest initializer a signature shows.
const _longestInitializer = 200;

final _functionLink = RegExp(r'\]\(api:([\w/]+)\)');

/// The category of the subtypes of a type, by its name.
const _byType = {
  'Widget': 'widget',
  'State': 'state',
  'GlassStyle': 'style',
  'ThemeExtension': 'theme',
  'Route': 'route',
  'RenderObject': 'render object',
  'Layer': 'layer',
  'CustomPainter': 'painter',
  'ShapeBorder': 'shape',
  'ScrollPhysics': 'scroll physics',
  'Intent': 'intent',
  'MotionAnimation': 'animation',
  'SymbolEffect': 'symbol effect',
  'Interaction': 'interaction',
  'InteractionInput': 'input',
  'InteractionEvent': 'event',
  'LiquidGlassSettings': 'settings',
  'Exception': 'error',
  'Error': 'error',
};

/// The category of the classes whose name ends in a word.
const _bySuffix = {
  'Controller': 'controller',
  'Style': 'style',
  'ThemeData': 'theme',
  'Theme': 'theme',
  'Details': 'details',
  'Metrics': 'metrics',
  'Renderer': 'renderer',
  'Event': 'event',
};

/// The public API of the documented packages, as the JSON the site reads,
/// with what its docs leave out.
final class ApiDocs {
  ApiDocs._(this.json, this.undocumented, this.problems);

  /// The `Api` of `website/src/lib/api-types.ts`.
  final Map<String, Object?> json;

  /// The ids of the public symbols, members and parameters without a doc of
  /// their own or an inherited one, by kind: `symbol`, `constructor`,
  /// `member`, `value`, `parameter`.
  final Map<String, List<String>> undocumented;

  /// The doc comments' references that link nowhere, as
  /// `<path>:<line>: <text>`.
  final List<String> problems;

  /// The number of public symbols by package and kind.
  Map<String, Map<String, int>> get counts {
    final counts = <String, Map<String, int>>{};
    if (json['symbols'] case final Map<String, Object?> symbols) {
      for (final symbol in symbols.values) {
        if (symbol case {
          'package': final String package,
          'kind': final String kind,
        }) {
          final kinds = counts[package] ??= {};
          kinds[kind] = (kinds[kind] ?? 0) + 1;
        }
      }
    }
    return counts;
  }
}

/// Reads the public API of [documented], packages under the checkout [root].
///
/// It analyzes them in the package at [from], a path under [root], which
/// must depend on them all and be resolved (`pub get`). [sdkPath] is the Dart
/// SDK to analyze against, by default the one of the Flutter checkout that
/// resolved the package.
Future<ApiDocs> readApi(
  Directory root, {
  String from = 'packages/apple_liquid_glass_test',
  List<String> documented = documentedPackages,
  String? sdkPath,
}) async {
  final (:own, :packages) = resolvedPackage(Directory('${root.path}/$from'));
  final lib = packages[own]!.lib;
  final collection = AnalysisContextCollection(
    includedPaths: [lib],
    sdkPath: sdkPath ?? dartSdk(packages),
  );
  try {
    final session = collection.contextFor(lib).currentSession;
    final ids = await SymbolIds.load(session, packages, documented: documented);
    final base = root.absolute.uri.normalizePath().toFilePath();
    return await _ApiReader(
      session,
      ids,
      base.endsWith('/') ? base.substring(0, base.length - 1) : base,
    ).run();
  } finally {
    await collection.dispose();
  }
}

final class _ApiReader {
  _ApiReader(this.session, this.ids, this.root) : signatures = Signatures(ids);

  final AnalysisSession session;
  final SymbolIds ids;
  final String root;
  final Signatures signatures;

  late final DocTexts docs;
  final _symbols = <String, Element>{};
  final _exporters = <String, List<String>>{};
  final _subtypes = <String, Set<String>>{};
  final _undocumented = <String, List<String>>{
    'symbol': [],
    'constructor': [],
    'member': [],
    'value': [],
    'parameter': [],
  };

  Future<ApiDocs> run() async {
    final libraries = <String, List<LibraryElement>>{};
    for (final package in ids.documented) {
      for (final path in publicLibraries(ids.packages[package]!.lib)) {
        final uri = 'package:$package/$path';
        final result = await session.getLibraryByUri(uri);
        if (result is! LibraryElementResult) {
          throw StateError('Cannot resolve $uri: $result');
        }
        (libraries[package] ??= []).add(result.element);
        for (final element in exportedElements(result.element)) {
          final id = ids.idOf(element);
          if (id == null) continue;
          _symbols[id] = element;
          (_exporters[id] ??= []).add(uri);
        }
      }
    }
    _symbols.forEach(_collectSubtypes);
    docs = await DocTexts.read(
      session,
      ids,
      _sources([for (final list in libraries.values) ...list]),
      root: root,
    );
    final names = _symbols.keys.toList();
    names.sort();
    final json = <String, Object?>{
      'commit': _commit(),
      'flutter': _flutterVersion(),
      'packages': [
        for (final MapEntry(key: package, value: list) in libraries.entries)
          _package(package, list),
      ],
      'symbols': {for (final id in names) id: _symbol(id, _symbols[id]!)},
    };
    return ApiDocs._(json, _undocumented, docs.problems);
  }

  /// The paths of the libraries whose comments the docs need: the public
  /// ones, those that declare a public symbol or a supertype of one, and
  /// those that hold a template.
  Set<String> _sources(List<LibraryElement> libraries) {
    final declaring = <LibraryElement>{
      ...libraries,
      for (final element in _symbols.values) ...[
        element.library!,
        if (element is InterfaceElement)
          for (final type in element.allSupertypes)
            if (ids.isDocumented(type.element)) type.element.library,
      ],
    };
    final paths = {
      for (final library in declaring) library.firstFragment.source.fullName,
    };
    for (final package in ids.documented) {
      final lib = Directory(ids.packages[package]!.lib);
      for (final file in lib.listSync(recursive: true)) {
        if (file is File &&
            file.path.endsWith('.dart') &&
            file.readAsStringSync().contains('{@template')) {
          paths.add(file.path);
        }
      }
    }
    return paths;
  }

  void _collectSubtypes(String id, Element element) {
    if (element is! InterfaceElement) return;
    void add(InterfaceElement type) {
      final supertypes = [
        ?type.supertype,
        ...type.mixins,
        ...type.interfaces,
        if (type is MixinElement) ...type.superclassConstraints,
      ];
      for (final supertype in supertypes) {
        final parent = supertype.element;
        if (ids.idOf(parent) case final parentId? when parentId != id) {
          (_subtypes[parentId] ??= {}).add(id);
        } else if (ids.isDocumented(parent)) {
          add(parent);
        }
      }
    }

    add(element);
  }

  String _commit() {
    final result = Process.runSync('git', [
      'rev-parse',
      'HEAD',
    ], workingDirectory: root);
    return result.exitCode == 0 ? '${result.stdout}'.trim() : '';
  }

  String _flutterVersion() {
    final flutter = flutterRoot(ids.packages);
    final file = File('$flutter/bin/cache/flutter.version.json');
    if (flutter == null || !file.existsSync()) return '';
    return switch (jsonDecode(file.readAsStringSync())) {
      {'frameworkVersion': final String version} => version,
      _ => '',
    };
  }

  Map<String, Object?> _package(String name, List<LibraryElement> libraries) {
    final pubspec = File(
      '${ids.packages[name]!.root}/pubspec.yaml',
    ).readAsStringSync();
    return {
      'name': name,
      'version': _pubspecValue(pubspec, 'version'),
      'description': _pubspecValue(pubspec, 'description'),
      'libraries': [
        for (final library in libraries)
          {
            'uri': '${library.uri}',
            'name': _libraryName(library.uri),
            'doc': docs.of(library) ?? '',
            'exports': [
              for (final element in exportedElements(library))
                ?ids.idOf(element),
            ],
            ..._list('reexports', [
              for (final element in exportedElements(library))
                if (ids.idOf(element) == null)
                  {'name': element.name, 'url': ?ids.urlOf(element)},
            ]),
          },
      ],
    };
  }

  String _libraryName(Uri uri) =>
      uri.pathSegments.skip(1).join('/').replaceFirst(RegExp(r'\.dart$'), '');

  Map<String, Object?> _symbol(String id, Element element) {
    final doc = _doc(element);
    if (doc.text.isEmpty) _undocumented['symbol']!.add(id);
    final exporters = _exporters[id]!;
    final initializer = docs.sourceOf(element);
    final getter = switch (element) {
      TopLevelVariableElement(isOriginGetterSetter: true, :final getter) =>
        getter,
      _ => null,
    };
    final functionType = switch (element) {
      TypeAliasElement(aliasedType: final FunctionType type) => type,
      _ => null,
    };
    return {
      'id': id,
      'name': element.name,
      'package': id.split('/').first,
      'kind': _kind(element),
      'libraries': exporters,
      'home': _home(element, exporters),
      'source': _source(element),
      'modifiers': modifiersOf(element),
      ..._annotations(element),
      if (element case TypeParameterizedElement(:final typeParameters))
        'typeParameters': ?signatures.typeParameters(typeParameters),
      if (element is InterfaceElement) ...{
        if (element.supertype case final type?
            when !type.isDartCoreObject && element is ClassElement)
          'extends': signatures.type(type),
        'superclasses': [
          for (final type in _superclasses(element)) signatures.type(type),
        ],
        ..._types('implements', element.interfaces),
        ..._types('mixins', publicMixins(element)),
        if (element is MixinElement)
          ..._types('on', element.superclassConstraints),
      } else
        'superclasses': const <Object>[],
      if (element is ExtensionElement)
        'on': [signatures.type(element.extendedType)],
      'subtypes': _sorted(_subtypes[id] ?? const {}),
      'doc': doc.text,
      'summary': firstParagraph(doc.text),
      'category': _category(element),
      'isWidget': _isA(element, 'Widget'),
      'signature': signatures.declaration(
        getter ?? element,
        defaultOf: _defaultOf,
        initializer: _shown(initializer, _longestInitializer),
      ),
      if (getter?.variable.setter case final setter?)
        'setter': signatures.declaration(setter, defaultOf: _defaultOf),
      'value': ?_shown(initializer, _longestValue),
      if (element is ExecutableElement) ...{
        'params': _params(element, id, doc.text),
        'returns': signatures.type(element.returnType),
      },
      if (functionType != null) ...{
        'params': [
          for (final parameter in functionType.formalParameters)
            _param(parameter, const [], contexts: [doc.text]),
        ],
        'returns': signatures.type(functionType.returnType),
      },
      'constructors': [
        if (element is InterfaceElement)
          for (final constructor in _constructors(element))
            _constructor(constructor),
      ],
      if (element is EnumElement)
        'values': [
          for (final value in element.constants) _enumValue(value),
        ],
      'members': [
        if (element is InstanceElement)
          for (final member in _members(element)) _member(member),
      ],
      'inherited': [if (element is InterfaceElement) ..._inherited(element)],
    };
  }

  String _home(Element element, List<String> exporters) {
    final [package, ...path] = element.library!.uri.pathSegments;
    final folders = path.first == 'src'
        ? path.sublist(1, path.length - 1)
        : [path.join('/').replaceFirst('.dart', '')];
    for (var length = folders.length; length > 0; length--) {
      final uri = 'package:$package/${folders.take(length).join('/')}.dart';
      if (exporters.contains(uri)) return uri;
    }
    return exporters.firstWhere(
      (uri) =>
          uri.startsWith('package:$package/') &&
          !uri.endsWith(
            '/$package.dart',
          ),
      orElse: () => exporters.first,
    );
  }

  Map<String, Object?> _source(Element element) {
    final fragment = element.firstFragment;
    final unit = fragment.libraryFragment!;
    final path = unit.source.fullName;
    final offset = fragment.nameOffset ?? fragment.offset;
    return {
      'path': path.startsWith('$root/')
          ? path.substring(root.length + 1)
          : path,
      'line': unit.lineInfo.getLocation(offset).lineNumber,
    };
  }

  Map<String, Object?> _annotations(Element element) {
    final metadata = element.metadata;
    return {
      ..._list('annotations', [
        if (metadata.hasImmutable) 'immutable',
        if (metadata.hasProtected) 'protected',
        if (metadata.hasMustCallSuper) 'mustCallSuper',
        if (metadata.hasNonVirtual) 'nonVirtual',
        if (metadata.hasExperimental) 'experimental',
        if (metadata.hasVisibleForTesting) 'visibleForTesting',
        if (metadata.hasVisibleForOverriding) 'visibleForOverriding',
      ]),
      if (metadata.hasDeprecated)
        'deprecated':
            metadata.annotations
                .where((annotation) => annotation.isDeprecated)
                .map(
                  (annotation) => annotation
                      .computeConstantValue()
                      ?.getField('message')
                      ?.toStringValue(),
                )
                .firstOrNull ??
            '',
    };
  }

  Map<String, Object?> _types(String key, List<InterfaceType> types) => _list(
    key,
    [
      for (final type in types)
        if (!type.isDartCoreObject) signatures.type(type),
    ],
  );

  List<InterfaceType> _superclasses(InterfaceElement element) => [
    for (
      var type = element is ClassElement ? element.supertype : null;
      type != null && !type.isDartCoreObject;
      type = type.superclass
    )
      if (type.element.isPublic) type,
  ];

  List<ConstructorElement> _constructors(InterfaceElement element) => [
    for (final constructor in element.constructors)
      if (constructor.isPublic &&
          !constructor.metadata.hasInternal &&
          (element is! EnumElement || constructor.isFactory) &&
          (_isCallable(constructor) || docs.of(constructor) != null))
        constructor,
  ];

  /// Whether an app can call [constructor], to make an object or from a
  /// subclass of its own.
  bool _isCallable(ConstructorElement constructor) =>
      switch (constructor.enclosingElement) {
        ClassElement(
          isAbstract: true,
          :final isFinal,
          :final isInterface,
          :final isSealed,
        ) =>
          constructor.isFactory ||
              !(isFinal ||
                  isInterface ||
                  isSealed ||
                  constructor.isOriginImplicitDefault),
        _ => true,
      };

  /// The public members [element] declares, or a private mixin declares for
  /// it, in source order: a getter and its setter once, as the getter.
  List<Element> _members(InstanceElement element) {
    final own = <Element>[
      for (final field in element.fields)
        if (!field.isEnumConstant &&
            (field.isOriginDeclaration ||
                field.isOriginDeclaringFormalParameter ||
                field.isOriginExtensionTypeRecoveryRepresentation))
          field,
      for (final getter in element.getters)
        if (getter.isOriginDeclaration) getter,
      for (final setter in element.setters)
        if (setter.isOriginDeclaration &&
            element.getGetter(setter.name ?? '') == null)
          setter,
      for (final method in element.methods)
        if (method.isOriginDeclaration) method,
    ].where((member) => member.isPublic && !member.metadata.hasInternal);
    final members = own.toList();
    members.sort(
      (a, b) => a.firstFragment.offset.compareTo(b.firstFragment.offset),
    );
    return [
      ...members,
      if (element is InterfaceElement)
        for (final mixin in element.mixins)
          if (mixin.element.isPrivate) ..._members(mixin.element),
    ];
  }

  Map<String, Object?> _constructor(ConstructorElement element) {
    final id = ids.idOf(element)!;
    final doc = _doc(element);
    if (doc.text.isEmpty && !element.isOriginImplicitDefault) {
      _undocumented['constructor']!.add(id);
    }
    return {
      'name': memberName(element),
      'id': id,
      'const': element.isConst,
      'factory': element.isFactory,
      'doc': doc.text,
      'summary': firstParagraph(doc.text),
      'signature': signatures.declaration(element, defaultOf: _defaultOf),
      'params': _params(element, id, doc.text),
      ..._annotations(element),
      'source': _source(
        element.isOriginDeclaration ? element : element.enclosingElement,
      ),
    };
  }

  Map<String, Object?> _enumValue(FieldElement value) {
    final id = ids.idOf(value)!;
    final doc = _doc(value);
    if (doc.text.isEmpty) _undocumented['value']!.add(id);
    return {
      'name': value.name,
      'id': id,
      'kind': 'value',
      'static': true,
      'modifiers': const <Object>[],
      ..._annotations(value),
      'signature': ['${value.name}${docs.sourceOf(value) ?? ''}'],
      'value': ?docs.sourceOf(value),
      'doc': doc.text,
      'summary': firstParagraph(doc.text),
      'source': _source(value),
    };
  }

  Map<String, Object?> _member(Element member) {
    final id = ids.idOf(member)!;
    final doc = _doc(member);
    if (doc.text.isEmpty) _undocumented['member']!.add(id);
    final value = switch (member) {
      FieldElement(isConst: true) => docs.sourceOf(member),
      _ => null,
    };
    final overridden = _overridden(member);
    final link = overridden == null ? noLink : ids.linkOf(overridden);
    return {
      'name': member is MethodElement && member.isOperator
          ? memberName(member)
          : member.name,
      'id': id,
      'kind': _memberKind(member),
      'static': modifiersOf(member).contains('static'),
      'modifiers': [
        for (final modifier in modifiersOf(member))
          if (modifier != 'static') modifier,
      ],
      ..._annotations(member),
      'signature': signatures.declaration(
        member,
        defaultOf: _defaultOf,
        initializer: _shown(value, _longestInitializer),
      ),
      if (_setter(member) case final setter? when setter != member)
        'setter': signatures.declaration(setter, defaultOf: _defaultOf),
      if (member is MethodElement || member is SetterElement)
        'params': _params(member as ExecutableElement, id, doc.text),
      ...switch (member) {
        MethodElement(:final returnType) || GetterElement(:final returnType) =>
          {'returns': signatures.type(returnType)},
        FieldElement(:final type) => {'returns': signatures.type(type)},
        _ => const {},
      },
      'value': ?_shown(value, _longestValue),
      'doc': doc.text,
      'summary': firstParagraph(doc.text),
      if (doc.inherited) 'docInherited': true,
      'overrides': ?(link.id ?? link.url),
      'source': _source(member),
    };
  }

  SetterElement? _setter(Element member) => switch (member) {
    GetterElement(:final variable) => variable.setter,
    SetterElement() => member,
    _ => null,
  };

  /// What [member] overrides in the nearest supertype that has it, or null.
  Element? _overridden(Element member) {
    final type = member.enclosingElement;
    final name = switch (member) {
      FieldElement(isStatic: false, :final getter?) => Name.forElement(getter),
      ExecutableElement(isStatic: false) => Name.forElement(member),
      _ => null,
    };
    if (type is! InterfaceElement || name == null) return null;
    final inherited = type.getInheritedMember(name)?.baseElement;
    return inherited is PropertyAccessorElement
        ? _declared(inherited)
        : inherited;
  }

  Element _declared(PropertyAccessorElement accessor) =>
      accessor.isOriginVariable ? accessor.variable : accessor;

  /// The doc of [element], or else that of what it overrides.
  ({String text, bool inherited}) _doc(Element element) {
    if (docs.of(element) case final doc? when doc.isNotEmpty) {
      return (text: doc, inherited: false);
    }
    var overridden = _overridden(element);
    while (overridden != null) {
      if (docs.of(overridden) case final doc? when doc.isNotEmpty) {
        return (text: doc, inherited: true);
      }
      overridden = _overridden(overridden);
    }
    return (text: '', inherited: false);
  }

  List<Object> _params(ExecutableElement element, String id, String doc) {
    final contexts = [
      doc,
      if (_overridden(element) case final overridden?) _doc(overridden).text,
      if (element is TopLevelFunctionElement) ..._twins(doc),
    ];
    return [
      for (final parameter in element.formalParameters)
        if (!parameter.metadata.hasInternal)
          _param(
            parameter,
            _fieldOwners(element),
            contexts: contexts,
            site: id,
          ),
    ];
  }

  /// The docs of the functions [doc] links to, as a function that makes a
  /// route names the one that shows it and tells their parameters.
  List<String> _twins(String doc) => [
    for (final match in _functionLink.allMatches(doc))
      if (_symbols[match[1]] case final TopLevelFunctionElement twin)
        docs.of(twin) ?? '',
  ];

  /// The types whose field of a parameter's name says what the parameter is:
  /// the class of a constructor, and the class a static `styleFrom` or a
  /// `copyWith` makes.
  List<InterfaceElement> _fieldOwners(ExecutableElement element) => [
    if (element.returnType case InterfaceType(:final element)
        when ids.isDocumented(element))
      element,
  ];

  Map<String, Object?> _param(
    FormalParameterElement parameter,
    List<InterfaceElement> owners, {
    required List<String> contexts,
    String? site,
  }) {
    final (:doc, :from) = _paramDoc(parameter, owners);
    final mention = doc.isEmpty
        ? contexts
              .map((context) => mentionOf(context, parameter.name ?? ''))
              .nonNulls
              .firstOrNull
        : null;
    if (site != null && doc.isEmpty && mention == null) {
      _undocumented['parameter']!.add('$site(${parameter.name})');
    }
    return {
      'name': parameter.name ?? '',
      'type': signatures.type(parameter.type),
      'required': parameter.isRequired,
      'named': parameter.isNamed,
      'default': ?_defaultOf(parameter),
      'doc': doc,
      'mention': ?mention,
      'from': ?from,
      if (_annotations(parameter)['deprecated'] case final deprecated?)
        'deprecated': deprecated,
    };
  }

  ({String doc, String? from}) _paramDoc(
    FormalParameterElement parameter,
    List<InterfaceElement> owners,
  ) {
    final target = parameter.baseElement;
    final own = docs.of(target) ?? '';
    final inner = switch (target) {
      FieldFormalParameterElement(:final field?) when field.isPublic => (
        doc: _doc(field).text,
        from: _reference(field),
      ),
      SuperFormalParameterElement(:final superConstructorParameter?) =>
        _paramDoc(superConstructorParameter, [
          if (superConstructorParameter.baseElement.enclosingElement
              case ConstructorElement(:final enclosingElement))
            enclosingElement,
        ]),
      _ => _redirected(target) ?? _fieldDoc(target.name, owners),
    };
    return (doc: own.isEmpty ? inner.doc : own, from: inner.from);
  }

  ({String doc, String? from})? _redirected(FormalParameterElement parameter) {
    final constructor = _redirection(parameter);
    if (constructor == null) return null;
    final found = _paramDoc(constructor.parameter, [
      constructor.element.enclosingElement,
    ]);
    return found.doc.isEmpty ? null : found;
  }

  /// The parameter of the constructor a factory redirects to that [parameter]
  /// becomes.
  ({ConstructorElement element, FormalParameterElement parameter})?
  _redirection(FormalParameterElement parameter) {
    if (parameter.enclosingElement case ConstructorElement(
      redirectedConstructor: ConstructorElement(
        baseElement: final target,
      ),
      :final formalParameters,
    )) {
      final index = formalParameters.indexOf(parameter);
      final parameters = target.formalParameters;
      final same = parameter.isNamed
          ? parameters.where((other) => other.name == parameter.name)
          : parameters.skip(index).take(1);
      if (same.firstOrNull case final found?) {
        return (element: target, parameter: found);
      }
    }
    return null;
  }

  ({String doc, String? from}) _fieldDoc(
    String? name,
    List<InterfaceElement> owners,
  ) {
    if (name != null) {
      for (final owner in owners) {
        final member = owner.getInterfaceMember(Name(owner.library.uri, name));
        if (member is! GetterElement || member.isStatic) continue;
        final field = _declared(member.baseElement);
        final doc = _doc(field).text;
        if (doc.isNotEmpty) return (doc: doc, from: _reference(field));
      }
    }
    return (doc: '', from: null);
  }

  String? _reference(Element element) {
    final (:id, :url) = ids.linkOf(element);
    return id ?? url;
  }

  String? _defaultOf(FormalParameterElement parameter) {
    final target = parameter.baseElement;
    if (target.defaultValueCode case final code?) {
      return code.contains(_privateName)
          ? _standsFor(target.constantInitializer)
          : code;
    }
    return switch (target) {
      SuperFormalParameterElement(:final superConstructorParameter?) =>
        _defaultOf(superConstructorParameter),
      _ => switch (_redirection(target)) {
        (element: _, :final parameter) => _defaultOf(parameter),
        null => null,
      },
    };
  }

  /// The source of the constant [value] names, or null where that names
  /// something private too, as a default a reader can't look up says nothing.
  String? _standsFor(Expression? value) {
    final named = switch (value) {
      SimpleIdentifier(:final element) => element,
      PrefixedIdentifier(:final element) => element,
      _ => null,
    };
    if (named is! GetterElement) return null;
    final constant = named.baseElement.variable.constantInitializer;
    if (constant == null) return null;
    final source = constant.toSource();
    if (source.contains(_privateName)) return _standsFor(constant);
    return constant is InstanceCreationExpression && constant.keyword == null
        ? 'const $source'
        : source;
  }

  /// What [element] inherits, from the nearest supertype on: the members of
  /// each documented one that nothing nearer declares, and the nearest
  /// superclass of another package by name alone.
  List<Object> _inherited(InterfaceElement element) {
    final seen = {for (final member in _members(element)) member.name};
    final done = <InterfaceElement>{element};
    final out = <Object>[];
    var foreign = false;
    void add(InterfaceType type, {required bool isSuperclass}) {
      final parent = type.element;
      if (type.isDartCoreObject || !done.add(parent)) return;
      if (!ids.isDocumented(parent)) {
        if (foreign || !isSuperclass) return;
        foreign = true;
        out.add({
          'from': parent.name,
          'url': ?ids.urlOf(parent),
          'members': const <Object>[],
        });
        return;
      }
      final members = [
        for (final member in _members(parent))
          if (!modifiersOf(member).contains('static') && seen.add(member.name))
            {
              'name': memberName(member),
              'kind': _memberKind(member),
              'ref': ?ids.idOf(member),
              'summary': firstParagraph(_doc(member).text),
            },
      ];
      if (parent.isPublic && members.isNotEmpty) {
        out.add({
          'from': ids.idOf(parent) ?? parent.name,
          'members': members,
        });
      }
      for (final mixin in parent.mixins.reversed) {
        if (mixin.element.isPublic) add(mixin, isSuperclass: false);
      }
      if (parent.supertype case final supertype?) {
        add(supertype, isSuperclass: isSuperclass);
      }
      for (final interface in parent.interfaces) {
        add(interface, isSuperclass: false);
      }
    }

    for (final mixin in publicMixins(element).reversed) {
      add(mixin, isSuperclass: false);
    }
    if (element.supertype case final supertype? when element is ClassElement) {
      add(supertype, isSuperclass: true);
    }
    for (final interface in element.interfaces) {
      add(interface, isSuperclass: false);
    }
    if (element is MixinElement) {
      for (final type in element.superclassConstraints) {
        add(type, isSuperclass: true);
      }
    }
    return out;
  }

  String _category(Element element) {
    final name = element.name!;
    if (name.startsWith('debug')) return 'debug';
    if (element is ExecutableElement) return 'function';
    if (element is EnumElement) return 'enum';
    if (element is ExtensionElement) return 'extension';
    if (element is TopLevelVariableElement) return 'constant';
    if (element is TypeAliasElement) {
      if (element.aliasedType is! FunctionType) return 'typedef';
      return name.endsWith('Builder') ? 'builder' : 'callback';
    }
    for (final MapEntry(key: type, value: category) in _byType.entries) {
      if (_isA(element, type)) return category;
    }
    for (final MapEntry(key: suffix, value: category) in _bySuffix.entries) {
      if (name.endsWith(suffix)) return category;
    }
    if (_isA(element, 'Listenable')) return 'listenable';
    if (element is ClassElement && _isNamespace(element)) return 'namespace';
    final path = element.library!.uri.pathSegments;
    return path.contains('motion_laws') ? 'motion law' : 'value';
  }

  bool _isNamespace(ClassElement element) =>
      element.isAbstract &&
      _constructors(element).isEmpty &&
      _members(
        element,
      ).every((member) => modifiersOf(member).contains('static'));

  bool _isA(Element element, String name) =>
      element is InterfaceElement &&
      (element.name == name ||
          element.allSupertypes.any((type) => type.element.name == name));
}

String _kind(Element element) => switch (element) {
  ClassElement() => 'class',
  MixinElement() => 'mixin',
  EnumElement() => 'enum',
  ExtensionTypeElement() => 'extension type',
  ExtensionElement() => 'extension',
  TypeAliasElement() => 'typedef',
  TopLevelFunctionElement() => 'function',
  TopLevelVariableElement(isOriginGetterSetter: true) => 'getter',
  TopLevelVariableElement() => 'variable',
  _ => throw StateError('No kind for ${element.kind}: $element'),
};

String _memberKind(Element member) => switch (member) {
  FieldElement() => 'field',
  GetterElement() => 'getter',
  SetterElement() => 'setter',
  MethodElement(isOperator: true) => 'operator',
  _ => 'method',
};

final _privateName = RegExp(r'(?<![\w$])_\w');

String? _shown(String? value, int longest) =>
    value != null && value.length < longest && !value.contains(_privateName)
    ? value
    : null;

Map<String, Object?> _list(String key, List<Object> items) =>
    items.isEmpty ? const {} : {key: items};

List<String> _sorted(Set<String> names) {
  final list = names.toList();
  list.sort();
  return list;
}

/// The value of the top-level [key] of a pubspec, its folded lines joined.
String _pubspecValue(String pubspec, String key) {
  final match = RegExp(
    '^$key:[ ]*(?:>-?\\n)?((?:.*)(?:\\n[ ]+.*)*)',
    multiLine: true,
  ).firstMatch(pubspec);
  return (match?[1] ?? '')
      .split('\n')
      .map((line) => line.trim())
      .join(' ')
      .trim()
      .replaceAll(RegExp(r'''^["']|["']$'''), '');
}
