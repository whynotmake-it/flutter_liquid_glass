import 'package:meta/meta.dart';

/// Whether shaders load from the package's own folder, as in its tests,
/// rather than from the assets of an app that depends on it.
@visibleForTesting
bool isLocalTest = false;

const String _appShadersRoot = 'packages/liquid_glass_renderer/';

String get _shadersRoot => isLocalTest ? '' : _appShadersRoot;

/// The folder of the package the shader programs' sources lie in, each a
/// `.frag` at its top.
const String shaderSources = 'lib/assets/shaders/';

/// The folder of the package the build hook writes its programs to.
const String shaderBundles = 'build/shaderbundles/';

/// What builds a shader program from its source.
enum ShaderCompiler {
  /// The Flutter tool, from `flutter.shaders` in the pubspec, for every
  /// backend including SkSL: drawn on any engine.
  flutterTool,

  /// The package's build hook, to `<stem>.iplr` in [shaderBundles], for
  /// Impeller's backends alone: drawn where the engine draws shader filters.
  /// It builds every program of [shaderSources] the Flutter tool does not.
  ///
  /// `flutter.shaders` are compiled to SkSL too, which these programs'
  /// sampling cannot be written in: Impeller builds would warn and Skia
  /// builds (such as `flutter build web`) fail.
  hook;

  /// The asset key of the program of [stem] this compiler builds.
  String keyOf(String stem) => _keyIn(_shadersRoot, stem);

  String _keyIn(String root, String stem) => switch (this) {
    flutterTool => '$root$shaderSources$stem.frag',
    hook => '$root$shaderBundles$stem.iplr',
  };
}

/// The shader programs glass draws with, but for the final shader's
/// variants (FinalShaderVariant), which the hook builds.
enum ShaderProgram {
  /// The surface of fake glass.
  fakeGlassSurface('fake_glass_surface', ShaderCompiler.flutterTool),

  /// The surface of a fake glass body a field describes.
  fakeGlassFieldSurface(
    'fake_glass_field_surface',
    ShaderCompiler.flutterTool,
  ),

  /// Content drawn over a shape with its colors parted.
  bentContent('bent_content', ShaderCompiler.flutterTool),

  /// A copy drawn through a LiquidGlassFrostFilterEffect.
  backdropFrost('backdrop_frost', ShaderCompiler.hook),

  /// A narrow frost drawn into a copy in one pass.
  backdropFrostSquare('backdrop_frost_square', ShaderCompiler.hook),

  /// One axis of a frost drawn into a copy.
  backdropFrostAxis('backdrop_frost_axis', ShaderCompiler.hook),

  /// A scroll edge's frost drawn from a copy and the levels beside it.
  backdropBand('backdrop_band', ShaderCompiler.hook),

  /// The levels a copy carries beside it, up to the level the coarser ones
  /// average.
  copyLevels('copy_levels', ShaderCompiler.hook),

  /// The coarser levels a copy carries beside it, and its fill level.
  copyLevelsCover('copy_levels_cover', ShaderCompiler.hook),

  /// The rows of a copy's fill levels read as rows, between the two passes
  /// of its levels.
  copyLevelsRows('copy_levels_rows', ShaderCompiler.hook),

  /// The coarser levels a copy carries beside it, and its fill levels, where
  /// one is read as rows.
  copyLevelsFillRows('copy_levels_fill_rows', ShaderCompiler.hook),

  /// The coarser levels a copy carries beside it, and its fill levels, where
  /// one is read as rows, each pixel weighed by how much of it lies inside
  /// the copy.
  copyLevelsFillRowsCover('copy_levels_fill_rows_cover', ShaderCompiler.hook);

  const ShaderProgram(this.stem, this.compiler);

  /// The name of its source in [shaderSources], without `.frag`.
  final String stem;

  /// What builds it.
  final ShaderCompiler compiler;

  /// Its asset key.
  String get key => (isLocalTest ? _testKeys : _appKeys)[index];

  static final List<String> _appKeys = _keysIn(_appShadersRoot);
  static final List<String> _testKeys = _keysIn('');

  static List<String> _keysIn(String root) => [
    for (final program in values) program.compiler._keyIn(root, program.stem),
  ];
}

/// The name of the Flutter GPU shader bundle of the geometry renderer,
/// which the hook builds into [shaderBundles] from
/// `<name>.shaderbundle.json` at the package's root.
const String geometryBundleName = 'liquid_glass_renderer';

/// The asset key of the Flutter GPU shader bundle of the geometry renderer.
String get geometryBundleKey =>
    '$_shadersRoot$shaderBundles$geometryBundleName.shaderbundle';
