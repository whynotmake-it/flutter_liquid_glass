// Records demos in real glass into website/public/media. Run it through
// tool/record.sh. On a Mac the clips are drawn by its GPU, in an app that is
// never seen (src/mac_app.dart). Everything else, and all of it on other
// systems, is drawn on the processor by flutter_tester, for which record.sh
// waits in line. Both give the same pictures.
//
//   tool/record.sh button/basic --sheet      a sheet of 12 frames and the
//                                            still, to check a script with
//   tool/record.sh 'button/**' --still       only the stills
//   tool/record.sh button/basic              the clips, both themes
//   tool/record.sh --all                     every clip that is stale
//   tool/record.sh --watch                   runs until it is stopped and
//                                            records every clip that is
//                                            missing or stale and whose files
//                                            have rested for five minutes;
//                                            on a Mac only
//
//   --theme light      light, dark or both (--sheet: light, else both)
//   --fps 60           frames a second of the clips
//   --tester           draw the clips with flutter_tester on a Mac too
//   --force            record what has not changed too
//   --check            record nothing; list what is stale and exit with 1
//   --library          count media made with other library code as stale
//   --again            record nothing, but count these demos as stale from
//                      now on, for the watcher to record them again
//   --sweep            delete the media of demos that are gone and of themes
//                      a demo no longer has; with --check only list it
//
// It writes <id>.<theme>.webp, the still, <id>.<theme>.mp4, the clip of a
// demo that has a script in record/, and <id>.json, what the site needs to
// know of them. The sheet goes to build/sheets/<id>.<theme>.png.
// Needs ffmpeg and cwebp (brew install ffmpeg webp).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:glass_docs_demos/src/record/sheet.dart';
import 'package:path/path.dart' as p;

import 'src/demos.dart';
import 'src/mac_app.dart';

/// Raised when what this file does to the frames changes. A change of the
/// encoders' settings below makes every recording stale by itself.
const _encoding = '2';

/// The room under the demo in the tester's view, by attempt: the tester
/// crashes reading some scenes back at one height and not at another.
const _views = [200, 340, 120, 480, 260, 400, 60, 540];

/// How many demos share a tester, which costs a build.
const _atOnce = 12;

/// How many takes go into a build of the Mac app, how many a run of it makes,
/// and how many run side by side, each with an encoder that fills some cores.
const _inApp = 240;
const _inRun = 8;
final _sideBySide = (Platform.numberOfProcessors / 2).ceil().clamp(1, 4);

const _restsFor = Duration(minutes: 5);
const _triesAgainAfter = Duration(minutes: 40);

const _toVideo =
    'scale=in_range=pc:out_range=tv:out_color_matrix=bt709:'
    'flags=accurate_rnd+full_chroma_int+full_chroma_inp,format=yuv420p';

/// The settings of the clips. All of them together stay under the gigabyte
/// GitHub Pages takes for a site.
const _toClip = [
  ...['-vf', _toVideo, '-c:v', 'libx264', '-preset', 'slow', '-crf', '24'],
  ...['-x264-params', 'aq-mode=3:aq-strength=0.9'],
  ...['-colorspace', 'bt709', '-color_primaries', 'bt709'],
  ...['-color_trc', 'iec61966-2-1', '-color_range', 'tv'],
  ...['-movflags', '+faststart', '-f', 'mp4'],
];
const _toStill = ['-quiet', '-q', '88', '-m', '6', '-sharp_yuv'];

final _media = p.join(site, 'public', 'media');
final _work = p.join(root, 'build', 'record');
final _slot = p.join(root, 'tool', 'slot.sh');
final _takes = p.join(root, 'test', 'src', 'takes.dart');
final _watcher = File(p.join(_work, 'watcher.pid'));

/// The slot record.sh waited for.
final _held = Platform.environment['GLASS_DOCS_SLOT'];

/// What a run makes of a demo.
enum _Kind { still, sheet, clip }

Future<void> main(List<String> arguments) async {
  await _run(arguments);
  await stdout.flush();
  await stderr.flush();
  exit(exitCode);
}

Future<void> _run(List<String> arguments) async {
  if (arguments case ['--part', final path]) return _recordPart(path);
  final options = _Options.parse(arguments);
  if (options == null) {
    exitCode = 64;
    return;
  }
  if (options.sweep) return _sweep(isDry: options.check);
  if (options.again) return options.ids.forEach(_forget);
  final library = _digestOfLibrary();
  final takes = [
    for (final id in options.ids)
      ..._takesOf(id, options, library).where(
        (take) => options.force || !take.isFresh(options, library),
      ),
  ];
  if (options.check) {
    for (final take in takes) {
      stdout.writeln('stale: $take');
    }
    if (takes.isNotEmpty) exitCode = 1;
    return;
  }
  if (options.watch && !Platform.isMacOS) {
    stderr.writeln('The watcher needs a Mac.');
    exitCode = 69;
    return;
  }
  if (_held == null && !options.isInApp) {
    stderr.writeln('Run tool/record.sh with the same arguments instead.');
    exitCode = 64;
    return;
  }
  if (takes.isEmpty && !options.watch) {
    stdout.writeln('${options.ids.length} demos up to date');
    return;
  }
  for (final tool in ['ffmpeg', 'cwebp']) {
    if ((await Process.run('which', [tool])).exitCode != 0) {
      stderr.writeln('$tool is missing: brew install ffmpeg webp');
      exitCode = 69;
      return;
    }
  }

  for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    signal.watch().listen((_) async {
      await _kill(pid, itself: false);
      _Run.dropFolders();
      for (final file in Directory(_work).listSync().whereType<File>()) {
        if (p.basename(file.path).startsWith('part-$pid-')) file.deleteSync();
      }
      if (options.watch && _watcher.existsSync()) _watcher.deleteSync();
      exit(130);
    });
  }
  if (options.watch) return _watch(options);
  final ids = {for (final take in takes) take.id}.toList();
  if (options.isInApp) {
    final sorted = [for (final (_, take) in _mostSeenFirst(takes)) take];
    for (var i = 0; i < sorted.length; i += _inApp) {
      await _recordInApp(sorted.skip(i).take(_inApp).toList(), options);
    }
    ids.clear();
  } else {
    await _prepare();
  }
  for (var i = 0; i < ids.length; i += _atOnce) {
    final batch = ids.skip(i).take(_atOnce).toSet();
    await _Run(
      [
        for (final take in takes)
          if (batch.contains(take.id)) take,
      ],
      options,
      library,
    ).record();
  }
  final failed = takes.where((take) => !take.isDone).toList();
  if (failed.isNotEmpty) {
    stderr.writeln('failed: ${failed.join(', ')}');
    exitCode = 1;
  }
}

String _digestOfLibrary() => digestOfFolders([
  for (final name in ['apple_liquid_glass', 'liquid_glass_renderer'])
    p.join(p.dirname(site), 'packages', name, 'lib'),
]);

/// Records what is stale and at rest, the most seen first, for as long as it
/// is let run.
Future<void> _watch(_Options options) async {
  if (_watcher.existsSync()) {
    final other = _watcher.readAsStringSync().trim();
    if ((await Process.run('kill', ['-0', other])).exitCode == 0) {
      stderr.writeln('A watcher runs already: $other');
      exitCode = 1;
      return;
    }
  }
  writeWhole(_watcher.path, '$pid');
  final failed = <String, (String, DateTime)>{};
  final busy = <String>{};
  final made = <DateTime>[];
  final started = DateTime.now();
  var isIdle = false;

  /// What is left to record, the most seen first and light before dark.
  List<(int, _Take)> left({bool resting = false}) {
    final now = DateTime.now();
    final library = _digestOfLibrary();
    final waiting = <_Take>[];
    for (final id in allDemos()) {
      final changed = lastChange([demoFile(id), scriptFile(id)]);
      if (!resting && now.difference(changed) < _restsFor) continue;
      for (final take in _takesOf(id, options, library)) {
        if (busy.contains('$take') || take.isFresh(options, library)) continue;
        if (failed['$take'] case (final digest, final at)
            when take.digest == digest &&
                now.difference(at) < _triesAgainAfter) {
          continue;
        }
        waiting.add(take);
      }
    }
    return _mostSeenFirst(waiting);
  }

  void end(_Take take) {
    if (!take.isDone) failed['$take'] = (take.digest, DateTime.now());
    made.add(DateTime.now());
    busy.remove('$take');
  }

  void tell() {
    final now = DateTime.now();
    final waiting = left(resting: true);
    final since = now.subtract(const Duration(minutes: 20));
    final from = started.isAfter(since) ? started : since;
    final rate =
        made.where((at) => at.isAfter(from)).length *
        60 /
        now.difference(from).inSeconds;
    final count = waiting.length + busy.length;
    final groups = [
      for (final (i, name) in _groups.indexed)
        '$name ${waiting.where((one) => one.$1 == i).length}',
    ];
    final end = rate == 0
        ? null
        : now.add(Duration(minutes: (count / rate).round()));
    stdout.writeln(
      '${_clock()} == $count left (${groups.join(', ')}, '
      'in work ${busy.length}, failed ${failed.length}), '
      '${rate.toStringAsFixed(1)} a minute, '
      'done about ${end == null ? '?' : '$end'.substring(11, 16)}',
    );
  }

  Timer.periodic(const Duration(minutes: 10), (_) => tell());
  Timer(const Duration(minutes: 4), tell);
  while (true) {
    try {
      final batch = [for (final (_, take) in left().take(_inApp)) take];
      if (batch.isNotEmpty) {
        isIdle = false;
        busy.addAll([for (final take in batch) '$take']);
        await _recordInApp(batch, options, onEnd: end);
        continue;
      }
      if (!isIdle) {
        isIdle = true;
        stdout.writeln('${_clock()} nothing to record');
      }
    } on Object catch (error) {
      stdout.writeln('${_clock()} going on after $error');
    } finally {
      busy.clear();
    }
    await Future<void>.delayed(const Duration(seconds: 20));
  }
}

/// [takes] with how early a visitor comes by each, the most seen first, light
/// before dark.
List<(int, _Take)> _mostSeenFirst(List<_Take> takes) {
  final ranks = visitorRanks();
  int place((int, _Take) one) => one.$1 * 2 + (one.$2.theme == 'dark' ? 1 : 0);
  return [for (final take in takes) (ranks[take.id] ?? 4, take)]..sort((a, b) {
    final order = place(a).compareTo(place(b));
    return order != 0 ? order : a.$2.id.compareTo(b.$2.id);
  });
}

/// Records [takes] in the Mac app, of which one is built and used at a time on
/// this machine, and tells [onEnd] of each as it ends.
Future<void> _recordInApp(
  List<_Take> takes,
  _Options options, {
  void Function(_Take take)? onEnd,
}) async {
  Directory(_work).createSync(recursive: true);
  final lock = await File(
    p.join(_work, 'app.lock'),
  ).open(mode: FileMode.append);
  try {
    await lock.lock();
  } on FileSystemException {
    stdout.writeln('Waiting for another run of the app to end');
    await lock.lock(FileLock.blockingExclusive);
  }
  try {
    final ids = {for (final take in takes) take.id};
    while (ids.isNotEmpty) {
      final log = await MacApp.build(ids.toList());
      if (log == null) break;
      final broken = _brokenIn(log, ids);
      if (broken.isEmpty) throw StateError(_short(log));
      for (final take in takes) {
        if (broken[take.id] case final error?) {
          take.fail(error, isBrief: options.watch);
          onEnd?.call(take);
        }
      }
      ids.removeAll(broken.keys);
    }
    final open = [
      for (final take in takes)
        if (take.failure == null) take,
    ];
    final parts = [
      for (var i = 0; i < open.length; i += _inRun)
        open.skip(i).take(_inRun).toList(),
    ].indexed.iterator;
    Future<void> work(int worker) async {
      await Future<void>.delayed(Duration(seconds: 2 * worker));
      while (true) {
        while (worker > 0 && await _freeMemory() < 27) {
          await Future<void>.delayed(const Duration(seconds: 10));
        }
        if (!parts.moveNext()) return;
        final (number, part) = parts.current;
        await _startPart(part, options, number);
        if (onEnd != null) part.forEach(onEnd);
      }
    }

    await Future.wait([for (var i = 0; i < _sideBySide; i++) work(i)]);
  } finally {
    await lock.close();
  }
}

/// Records [takes] in a process of its own, which has their frames to read and
/// to mix.
Future<void> _startPart(List<_Take> takes, _Options options, int number) async {
  final file = File(p.join(_work, 'part-$pid-$number.json'));
  writeWhole(
    file.path,
    jsonEncode({
      'arguments': [
        '--${options.watch ? 'watch' : 'all'}',
        ...['--fps', '${options.fps}'],
      ],
      'takes': [
        for (final take in takes)
          {
            'id': take.id,
            'theme': take.theme,
            'digest': take.digest,
            'hasScript': take.hasScript,
          },
      ],
    }),
  );
  final process = await Process.start(
    'nice',
    [
      ...['-n', '5', Platform.resolvedExecutable],
      ...[Platform.script.toFilePath(), '--part', file.path],
    ],
    workingDirectory: root,
    mode: ProcessStartMode.inheritStdio,
  );
  await process.exitCode;
  final ended = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  final done = ended['done'] as List<Object?>? ?? const [];
  file.deleteSync();
  for (final take in takes) {
    take.isDone = done.contains('$take');
  }
}

/// Records the takes [_startPart] wrote to the file at [path] and leaves there
/// the names of those that are done.
Future<void> _recordPart(String path) async {
  final job = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final options = _Options.parse(
    (job['arguments']! as List<Object?>).cast<String>(),
  )!;
  final takes = [
    for (final take
        in (job['takes']! as List<Object?>).cast<Map<String, Object?>>())
      _Take(
        take['id']! as String,
        take['theme']! as String,
        digest: take['digest']! as String,
        hasScript: take['hasScript']! as bool,
      ),
  ];
  ProcessSignal.sigterm.watch().listen((_) async {
    await _kill(pid, itself: false);
    _Run.dropFolders();
    exit(130);
  });
  await _Run(takes, options, _digestOfLibrary(), inApp: true).record();
  writeWhole(
    path,
    jsonEncode({
      'done': [
        for (final take in takes)
          if (take.isDone) '$take',
      ],
    }),
  );
}

const _groups = ['home', 'gallery', 'first of a page', 'on a page', 'others'];

/// How much of the machine's memory is free, in percent.
Future<int> _freeMemory() async {
  final run = await Process.run('memory_pressure', const []);
  final free = RegExp(r'free percentage: (\d+)%').firstMatch('${run.stdout}');
  return int.parse(free?[1] ?? '100');
}

final _medium = RegExp(r'^(.+?)(?:\.(light|dark)\.(?:webp|mp4)|\.json)$');

/// Deletes the files of [_media] that no demo writes any more.
void _sweep({required bool isDry}) {
  final demos = allDemos().toSet();
  final folder = Directory(_media);
  for (final file in folder.listSync(recursive: true).whereType<File>()) {
    final name = p.relative(file.path, from: _media);
    final match = _medium.firstMatch(name);
    if (match == null) continue;
    final (id, theme) = (match[1]!, match[2]);
    if (demos.contains(id)) {
      final themes = _themesOf(id);
      if (theme == null) {
        final facts = jsonDecode(file.readAsStringSync());
        final listed = (facts as Map<String, Object?>)['themes'];
        if (listed is! List<Object?> ||
            listed.isEmpty ||
            !listed.every(themes.contains)) {
          stdout.writeln('other themes: $name');
          if (!isDry) _dropThemes(id, facts);
        }
        continue;
      }
      if (themes.contains(theme)) continue;
    }
    stdout.writeln('left over: $name');
    if (!isDry) file.deleteSync();
  }
}

/// Lists only the themes [id] has in its sidecar of [facts]; without one left
/// the sidecar goes too.
void _dropThemes(String id, Map<String, Object?> facts) {
  final themes = [
    for (final theme in facts['themes'] as List<Object?>? ?? const [])
      if (_themesOf(id).contains(theme)) theme,
  ];
  final file = File(p.join(_media, '$id.json'));
  if (themes.isEmpty) return file.deleteSync();
  writeWhole(file.path, '${_json.convert({...facts, 'themes': themes})}\n');
}

/// Counts the media of [id] as stale.
void _forget(String id) {
  final file = File(p.join(_media, '$id.json'));
  if (!file.existsSync()) return;
  final facts = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
  writeWhole(
    file.path,
    '${_json.convert({...facts, 'digests': const <String, Object?>{}})}\n',
  );
  stdout.writeln('to record again: $id');
}

const _json = JsonEncoder.withIndent('  ');

String _clock() => '${DateTime.now()}'.substring(11, 19);

class _Options({
  required final List<String> ids,
  required final List<String> themes,
  required final _Kind kind,
  required final bool watch,
  required final bool tester,
  required final bool force,
  required final bool check,
  required final bool library,
  required final bool again,
  required final bool sweep,
  required final int fps,
}) {
  /// Whether the Mac app draws, not the tester.
  bool get isInApp => Platform.isMacOS && kind == _Kind.clip && !tester;

  static _Options? parse(List<String> arguments) {
    final flags = <String>{};
    final values = {'--theme': '', '--fps': '60'};
    final asked = <String>[];
    for (var i = 0; i < arguments.length; i++) {
      final argument = arguments[i];
      if (values.containsKey(argument) && i + 1 < arguments.length) {
        values[argument] = arguments[++i];
      } else if (argument.startsWith('--')) {
        flags.add(argument);
      } else {
        asked.add(argument);
      }
    }
    final unknown = flags.difference({
      '--all',
      '--watch',
      '--sheet',
      '--still',
      '--tester',
      '--force',
      '--check',
      '--library',
      '--again',
      '--sweep',
    });
    final all = allDemos();
    final watch = flags.contains('--watch');
    final kind = flags.contains('--sheet')
        ? _Kind.sheet
        : flags.contains('--still')
        ? _Kind.still
        : _Kind.clip;
    final sweep = flags.contains('--sweep');
    final ids = <String>{if (watch || sweep || flags.contains('--all')) ...all};
    for (final pattern in asked) {
      final area = pattern.replaceFirst(RegExp(r'\*+$'), '');
      final found = area == pattern
          ? all.where((id) => id == pattern)
          : all.where((id) => id.startsWith(area));
      if (found.isEmpty) unknown.add(pattern);
      ids.addAll(found);
    }
    final themes = switch (values['--theme']) {
      '' when kind == _Kind.sheet => const ['light'],
      '' || 'both' => const ['light', 'dark'],
      final theme && ('light' || 'dark') => [theme!],
      _ => const <String>[],
    };
    if (unknown.isNotEmpty || themes.isEmpty || ids.isEmpty) {
      if (unknown.isNotEmpty) stderr.writeln('unknown: ${unknown.join(' ')}');
      stderr.writeln(
        'tool/record.sh <area>/<name> | <area>/** | --all | --watch '
        '[--sheet | --still] [--theme light|dark|both] [--fps 60] '
        '[--tester] [--force] [--check] [--library] [--again] | '
        '--sweep [--check]',
      );
      return null;
    }
    return _Options(
      ids: ids.toList()..sort(),
      themes: themes,
      kind: kind,
      watch: watch,
      tester: flags.contains('--tester'),
      force: flags.contains('--force'),
      check: flags.contains('--check'),
      library: flags.contains('--library'),
      again: flags.contains('--again'),
      sweep: sweep,
      fps: int.parse(values['--fps']!),
    );
  }
}

final _pinned = RegExp(r'\bbrightness: Brightness\.(light|dark)\b');

/// The themes [id] is recorded in: one where the demo pins its brightness.
List<String> _themesOf(String id) {
  final source = File(demoFile(id)).readAsStringSync();
  final staging = source.substring(source.lastIndexOf(' demo = '));
  final pinned = _pinned.firstMatch(staging)?[1];
  return pinned == null ? const ['light', 'dark'] : [pinned];
}

List<_Take> _takesOf(String id, _Options options, String library) {
  final themes = _themesOf(id);
  final hasScript = File(scriptFile(id)).existsSync();
  final digest = digestOf([
    demoFile(id),
    scriptFile(id),
    p.join(root, 'lib', 'src', 'record', 'stage_demo.dart'),
  ], salt: [_encoding, options.fps, ..._toClip, ..._toStill].join(' '));
  return [
    for (final theme in themes)
      if (themes.length == 1 || options.themes.contains(theme))
        _Take(id, theme, digest: digest, hasScript: hasScript),
  ];
}

/// One theme of one demo: its frames come from the tester in order, across
/// as many runs as that takes, and go on to the encoder.
class _Take(
  final String id,
  final String theme, {
  required final String digest,
  required final bool hasScript,
}) {
  /// How many of the [_shown] frames came.
  int next = 0;
  Map<String, Object?>? facts;
  String? failure;
  bool isDone = false;
  String summary = '';
  int attemptsWithoutFrames = 0;
  Process? _encoder;
  Future<void>? _encoderErrors;
  final _encoderLog = StringBuffer();
  Uint8List? _first;
  Uint8List? _last;

  /// The frame that came last, for those that show the same.
  Uint8List? _frame;
  Directory? out;
  final _watch = Stopwatch();

  String get _name => p.join(_media, '$id.$theme');
  String get _sidecar => p.join(_media, '$id.json');

  late final _shown = (facts!['shown']! as List<Object?>).cast<int>();
  String get _sheet => p.join(root, 'build', 'sheets', '$id.$theme.png');

  int get _frames => _fact('frames');
  int get _width => _fact('width');
  int get _height => _fact('height');
  int _fact(String name) => facts![name]! as int;
  bool _moves(_Options options) =>
      options.kind != _Kind.still && (facts!['seconds']! as num) > 0;

  bool isFresh(_Options options, String library) {
    if (options.kind != _Kind.clip && hasScript) return false;
    final file = File(_sidecar);
    if (!file.existsSync()) return false;
    final made = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final digests = made['digests'] as Map<String, Object?>? ?? const {};
    return digests[theme] == digest &&
        (!options.library || made['library'] == library) &&
        File('$_name.webp').existsSync() &&
        (!hasScript || made['seconds'] == 0 || File('$_name.mp4').existsSync());
  }

  /// Takes the frames that are ready; true when there were any.
  Future<bool> consume(_Options options, String library) async {
    if (isDone || failure != null) return false;
    final out = this.out!;
    if (facts == null) {
      final file = File('${out.path}/take.json');
      if (!file.existsSync()) return false;
      final text = file.readAsStringSync();
      if (text.isEmpty) return false;
      facts = jsonDecode(text) as Map<String, Object?>;
      _watch.start();
    }
    var any = false;
    while (next < _shown.length) {
      final name = '${out.path}/${_shown[next].toString().padLeft(5, '0')}';
      final file = File('$name.rgba');
      final repeated = File('$name.same');
      final Uint8List frame;
      if (file.existsSync()) {
        frame = _frame = file.readAsBytesSync();
        file.deleteSync();
      } else if (repeated.existsSync()) {
        frame = _frame!;
        repeated.deleteSync();
      } else {
        break;
      }
      await _add(frame, _shown[next], options);
      next++;
      any = true;
    }
    if (next >= _shown.length) await _finish(options, library);
    return any;
  }

  Future<void> _add(Uint8List frame, int number, _Options options) async {
    if (number == facts!['still']) await _writeStill(frame);
    if (!_moves(options)) return;
    final first = _first ??= frame;
    _last = frame;
    var shown = frame;
    if (options.kind == _Kind.sheet) {
      final every = _fact('every');
      if (number % every != 0 || number ~/ every >= sheetFrames) return;
    } else {
      final fade = _fact('fade');
      final fading = number - (_frames - fade);
      if (fading >= 0) shown = _mix(frame, first, (fading + 1) / fade);
    }
    final encoder = _encoder ??= await _startEncoder(options);
    encoder.stdin.add(shown);
    await encoder.stdin.flush();
  }

  String get _tiled {
    final columns = _width > _height ? 3 : 6;
    return 'scale=${1800 ~/ columns}:-2,'
        'tile=${columns}x${sheetFrames ~/ columns}:padding=6:color=gray';
  }

  Future<Process> _startEncoder(_Options options) async {
    final isSheet = options.kind == _Kind.sheet;
    File(isSheet ? _sheet : _name).parent.createSync(recursive: true);
    final encoder = await Process.start('ffmpeg', [
      ...['-y', '-loglevel', 'error'],
      ...['-f', 'rawvideo', '-pix_fmt', 'rgba'],
      ...['-s', '${_width}x$_height', '-r', '${options.fps}', '-i', '-'],
      if (isSheet) ...[
        ...['-vf', 'format=rgb24,$_tiled'],
        ...['-frames:v', '1', '-update', '1', _sheet],
      ] else ...[
        ..._toClip,
        '$_name.mp4.part',
      ],
    ]);
    unawaited(encoder.stdout.drain<void>());
    _encoderErrors = encoder.stderr
        .transform(utf8.decoder)
        .forEach(_encoderLog.write);
    return encoder;
  }

  Future<void> _writeStill(Uint8List frame) async {
    File(_name).parent.createSync(recursive: true);
    final picture = File('${out!.path}/still.pam')
      ..writeAsBytesSync([
        ...ascii.encode(
          'P7\nWIDTH $_width\nHEIGHT $_height\nDEPTH 4\nMAXVAL 255\n'
          'TUPLTYPE RGB_ALPHA\nENDHDR\n',
        ),
        ...frame,
      ]);
    final written = await Process.run('cwebp', [
      ..._toStill,
      ...[picture.path, '-o', '$_name.webp.part'],
    ]);
    if (written.exitCode != 0) throw StateError('${written.stderr}');
    File('$_name.webp.part').renameSync('$_name.webp');
    picture.deleteSync();
  }

  Future<void> _finish(_Options options, String library) async {
    double? loop;
    if (_encoder case final encoder?) {
      await encoder.stdin.close();
      final code = await encoder.exitCode;
      await _encoderErrors;
      if (code != 0) {
        fail('ffmpeg: $_encoderLog', isBrief: options.watch);
        return;
      }
      if (options.kind == _Kind.clip) {
        File('$_name.mp4.part').renameSync('$_name.mp4');
        await _writeSheet();
      }
      if (_fact('fade') == 0) loop = _difference(_first!, _last!);
    }
    _first = _last = _frame = null;
    isDone = true;
    if (_log.existsSync()) _log.deleteSync();
    _writeSidecar(options, library);
    summary = [
      '$_width x $_height',
      if (_moves(options)) '$_frames frames',
      '${_watch.elapsed.inSeconds} s',
      'still ${File('$_name.webp').lengthSync() ~/ 1024} KB',
      if (_moves(options) && options.kind == _Kind.clip)
        'clip ${File('$_name.mp4').lengthSync() ~/ 1024} KB',
      if (_moves(options) && options.kind == _Kind.sheet)
        p.relative(_sheet, from: root),
      if (loop != null && loop > 0.0005)
        'the loop jumps by ${(loop * 100).toStringAsFixed(2)} % of its pixels',
    ].join(', ');
  }

  File get _log => File(p.join(root, 'build', 'failed', '$id.$theme.txt'));

  /// Gives up on the clip this started, if it did not end.
  void drop() {
    if (isDone || _encoder == null) return;
    _encoder!.kill(ProcessSignal.sigkill);
    final part = File('$_name.mp4.part');
    if (part.existsSync()) part.deleteSync();
  }

  void fail(String why, {required bool isBrief}) {
    failure = why;
    final log = _log;
    writeWhole(log.path, why);
    stdout.writeln(
      isBrief
          ? '${_clock()} $this failed: ${why.split('\n').first} '
                '(${p.relative(log.path, from: root)})'
          : '$this failed: ${_short(why)}',
    );
  }

  Future<void> _writeSheet() async {
    File(_sheet).parent.createSync(recursive: true);
    final picked = "select='not(mod(n,${_fact('every')}))',$_tiled";
    await Process.run('ffmpeg', [
      ...['-y', '-loglevel', 'error', '-i', '$_name.mp4', '-vf', picked],
      ...['-frames:v', '1', '-update', '1', _sheet],
    ]);
  }

  void _writeSidecar(_Options options, String library) {
    final lock = File(p.join(_work, 'sidecars.lock')).openSync(
      mode: FileMode.append,
    )..lockSync(FileLock.blockingExclusive);
    try {
      _mergeSidecar(options, library);
    } finally {
      lock.closeSync();
    }
  }

  void _mergeSidecar(_Options options, String library) {
    final file = File(_sidecar);
    final before = file.existsSync()
        ? jsonDecode(file.readAsStringSync()) as Map<String, Object?>
        : const <String, Object?>{};
    final digests = {
      ...before['digests'] as Map<String, Object?>? ?? const {},
    };
    if (options.kind == _Kind.clip || !hasScript) {
      digests[theme] = digest;
    } else if (digests[theme] != digest) {
      digests.remove(theme);
    }
    final themes = _themesOf(id);
    File medium(String theme, String kind) =>
        File(p.join(_media, '$id.$theme.$kind'));
    for (final theme in ['light', 'dark']) {
      final isGone = !themes.contains(theme);
      if (isGone) digests.remove(theme);
      for (final kind in ['webp', 'mp4']) {
        final file = medium(theme, kind);
        if (!isGone && (kind == 'webp' || facts!['seconds'] != 0)) continue;
        if (file.existsSync()) file.deleteSync();
      }
    }
    List<String> having(String kind) => [
      for (final theme in themes)
        if (medium(theme, kind).existsSync()) theme,
    ];
    final json = _json.convert({
      'id': id,
      'frame': facts!['frame'],
      'width': facts!['cssWidth'],
      'height': facts!['cssHeight'],
      'pixelWidth': _width,
      'pixelHeight': _height,
      'seconds': facts!['seconds'],
      'fps': options.fps,
      'themes': having('webp'),
      'video': having('webp').every(having('mp4').contains),
      'digest': digest,
      'digests': digests,
      'library': library,
    });
    writeWhole(_sidecar, '$json\n');
  }

  @override
  String toString() => '$id $theme';
}

/// A batch of takes on one tester at a time.
class _Run(
  final List<_Take> takes,
  final _Options options,
  final String library, {
  final bool inApp = false,
}) {
  late final _folder = Directory(p.join(_work, '$pid-${folders.length}'));
  static final folders = <Directory>[];

  static void dropFolders() {
    for (final folder in folders) {
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    }
  }

  /// How long nothing may come before what draws is taken to be stuck.
  Duration get _patience =>
      inApp ? const Duration(minutes: 1) : const Duration(minutes: 4);

  final _said = <String>{};

  Iterable<_Take> get _open =>
      takes.where((take) => !take.isDone && take.failure == null);

  Future<void> record() async {
    folders.add(_folder..createSync(recursive: true));
    try {
      _writeEntry();
      for (var attempt = 0; _open.isNotEmpty; attempt++) {
        if (await _attempt(_views[attempt % _views.length])) continue;
        if (_open.isEmpty) break;
        if ({for (final take in takes) take.id}.length == 1) break;
        for (final id in {for (final take in _open) take.id}) {
          await _Run(
            [
              for (final take in _open)
                if (take.id == id) take,
            ],
            options,
            library,
            inApp: inApp,
          ).record();
        }
        break;
      }
    } finally {
      for (final take in takes) {
        take.drop();
      }
      _folder.deleteSync(recursive: true);
    }
  }

  /// Says what was made of a demo once its last take is done.
  void _report() {
    for (final id in {for (final take in takes) take.id}.difference(_said)) {
      final made = takes.where((take) => take.id == id);
      if (made.any((take) => !take.isDone)) continue;
      _said.add(id);
      stdout.writeln(
        '${options.watch ? '${_clock()} ' : ''}$id: '
        '${made.map((take) => '${take.theme} ${take.summary}').join('; ')}',
      );
    }
  }

  void _writeEntry() {
    final ids = {for (final take in _open) take.id}.toList();
    for (final take in _open) {
      take.out = Directory(
        p.join(_folder.path, '${ids.indexOf(take.id)}-${take.theme}'),
      )..createSync();
    }
    if (inApp) return;
    File('${_folder.path}/entry.dart').writeAsStringSync(
      entryOf(
        ids,
        records: p.relative(p.join(root, 'record'), from: _folder.path),
        takes: p.relative(_takes, from: _folder.path),
        before: '  TestWidgetsFlutterBinding.ensureInitialized();',
        job: "'${_folder.path}/job.json'",
      ),
    );
  }

  Future<Process> _start() => inApp
      ? Process.start(
          MacApp.program,
          const [],
          environment: MacApp.environment('${_folder.path}/job.json'),
        )
      : Process.start('flutter', [
          ...['test', '--no-pub', '--enable-impeller', '--enable-flutter-gpu'],
          ...['--timeout', 'none', '--dart-define=RECORD_SLOT=$_held'],
          p.relative('${_folder.path}/entry.dart', from: root),
        ], workingDirectory: root);

  /// Runs the tester once over the open takes; false when it cannot build
  /// the batch.
  Future<bool> _attempt(int view) async {
    writeWhole(
      '${_folder.path}/job.json',
      jsonEncode({
        'fps': options.fps,
        'view': view,
        'repeats': true,
        'takes': [
          for (final take in _open)
            {
              'id': take.id,
              'theme': take.theme,
              'kind': options.kind.name,
              'out': take.out!.path,
              'from': take.next,
            },
        ],
      }),
    );
    final before = {for (final take in _open) take: take.next};
    final process = await _start();
    final log = StringBuffer();
    final read = Future.wait<void>([
      process.stdout.transform(utf8.decoder).forEach(log.write),
      process.stderr.transform(utf8.decoder).forEach(log.write),
    ]);
    int? code;
    unawaited(process.exitCode.then((value) => code = value));
    final quiet = Stopwatch()..start();
    var isAnyStarted = false;
    while (true) {
      final ended = code != null;
      var any = false;
      for (final take in _open.toList()) {
        any = await take.consume(options, library) || any;
      }
      if (any) {
        _report();
        quiet.reset();
        isAnyStarted = true;
      }
      if (ended && !any) break;
      if ((isAnyStarted || inApp) && quiet.elapsed > _patience) {
        await _kill(process.pid);
      }
      if (!any) await Future<void>.delayed(const Duration(milliseconds: 15));
    }
    await read;

    var isAnyBuilt = isAnyStarted;
    for (final take in _open) {
      final error = File('${take.out!.path}/error');
      if (error.existsSync()) {
        isAnyBuilt = true;
        take.fail(error.readAsStringSync(), isBrief: options.watch);
      }
    }
    if (_open.isEmpty) return true;
    if (!inApp && !isAnyBuilt && _isBroken('$log')) {
      if (_leaveOutBroken('$log')) return true;
      if ({for (final take in takes) take.id}.length == 1) {
        for (final take in _open.toList()) {
          take.fail('$log', isBrief: options.watch);
        }
      }
      return false;
    }
    final stopped = _open.first;
    if (stopped.next == before[stopped]) {
      stopped.attemptsWithoutFrames++;
    } else {
      stopped.attemptsWithoutFrames = 0;
    }
    if (stopped.attemptsWithoutFrames >= 4) {
      stopped.fail(
        'the tester died 4 times at frame ${stopped.next}\n$log',
        isBrief: options.watch,
      );
    } else {
      stdout.writeln(
        '$stopped: the tester stopped at frame ${stopped.next}, going on',
      );
    }
    return true;
  }

  /// Gives up on the takes whose files the compiler complains of; false when
  /// it names none.
  bool _leaveOutBroken(String log) {
    final broken = _brokenIn(log, {for (final take in _open) take.id});
    for (final take in _open.toList()) {
      if (broken[take.id] case final error?) {
        take.fail(error, isBrief: options.watch);
      }
    }
    final isAny = broken.isNotEmpty;
    if (isAny) _writeEntry();
    return isAny;
  }

  bool _isBroken(String log) =>
      log.contains('Failed to load') ||
      log.contains('Compilation failed') ||
      log.contains('Error: ');
}

/// What the compiler says in [log] of the files of each of the demos [ids].
Map<String, String> _brokenIn(String log, Set<String> ids) {
  final errors = <String, String>{};
  for (final line in const LineSplitter().convert(log)) {
    if (_compileError.firstMatch(line) case final match?) {
      errors.putIfAbsent(p.join(root, match[1]), line.trim);
    }
  }
  return {
    for (final id in ids)
      for (final file in filesOf([demoFile(id), scriptFile(id)]))
        if (errors[file] case final error?) id: error,
  };
}

String _short(String text) {
  final lines = const LineSplitter().convert(text);
  return lines.take(24).join('\n');
}

final _compileError = RegExp(
  r'(?:^|/website/demos/|\.\./)((?:lib|record)/[\w/]+\.dart):\d+:\d+: Error: ',
);

/// Builds the assets and the shaders once, alone, before testers that share
/// them start side by side.
Future<void> _prepare() async {
  final renderer = p.join(p.dirname(site), 'packages', 'liquid_glass_renderer');
  final built = digestOfFolders([
    p.join(renderer, 'hook'),
    p.join(renderer, 'lib', 'assets'),
    p.join(root, 'assets'),
  ]);
  final resolved = digestOf([
    p.join(root, 'pubspec.yaml'),
    p.join(root, 'pubspec.lock'),
  ]);
  final stamp = File(p.join(_work, 'prepared-$built-$resolved'));
  if (stamp.existsSync()) return;
  final entry = File(p.join(_work, 'prepare-$pid.dart'));
  entry.parent.createSync(recursive: true);
  entry.writeAsStringSync('''
import 'package:$package/stage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() => test('ready', () => expect(DemoFrame.values, isNotEmpty));
''');
  final run = await Process.run(_slot, [
    ...['prepare', '1', 'flutter', 'test', '--no-pub'],
    ...['--enable-impeller', '--enable-flutter-gpu'],
    p.relative(entry.path, from: root),
  ], workingDirectory: root);
  entry.deleteSync();
  if (run.exitCode != 0) {
    stderr.writeln('${run.stdout}${run.stderr}');
    exit(1);
  }
  stamp.writeAsStringSync('');
}

/// Kills the process [parent] and what it started.
Future<void> _kill(int parent, {bool itself = true}) async {
  final listed = await Process.run('ps', ['-axo', 'pid=,ppid=']);
  final children = <int, List<int>>{};
  for (final line in const LineSplitter().convert('${listed.stdout}')) {
    final [pid, ppid] = line
        .trim()
        .split(RegExp(r'\s+'))
        .map(int.parse)
        .toList();
    children.putIfAbsent(ppid, () => []).add(pid);
  }
  void end(int pid) {
    (children[pid] ?? const []).forEach(end);
    Process.killPid(pid);
  }

  if (itself) {
    end(parent);
  } else {
    (children[parent] ?? const []).forEach(end);
  }
}

/// [frame] on its way to [first], [part] of 0 to 1.
Uint8List _mix(Uint8List frame, Uint8List first, double part) {
  final share = (part * 256).round();
  final mixed = Uint8List(frame.length);
  for (var i = 0; i < frame.length; i++) {
    mixed[i] = (frame[i] * (256 - share) + first[i] * share) >> 8;
  }
  return mixed;
}

/// The share of pixels that differ enough to be seen.
double _difference(Uint8List a, Uint8List b) {
  var differing = 0;
  for (var i = 0; i < a.length; i += 4) {
    final apart =
        (a[i] - b[i]).abs() +
        (a[i + 1] - b[i + 1]).abs() +
        (a[i + 2] - b[i + 2]).abs();
    if (apart > 24) differing++;
  }
  return differing / (a.length / 4);
}
