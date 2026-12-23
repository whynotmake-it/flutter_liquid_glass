import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_example/components/bench.dart';
import 'package:apple_liquid_glass_example/components/stage.dart';
import 'package:apple_liquid_glass_example/looks/ink_field.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// `GlassTextField` on the bench.
class const TextFieldPage({super.key}) extends StatefulWidget {
  @override
  State<TextFieldPage> createState() => _TextFieldPageState();
}

enum _Level(@override final String title, @override final String note)
    implements BenchLevel {
  ios('iOS', 'GlassTextField as it ships, in any of five borders.'),
  style(
    'Style',
    'GlassTextFieldStyle: the fill, the border, the text and the cursor in '
        'colors of your own.',
  ),
  raw(
    'Raw',
    'RawGlassTextField on a line of ink that runs out from its middle, its '
        'label climbing out of the way.',
  ),
}

const _rounded = GlassTextFieldStyle(
  borderStyle: GlassTextFieldBorderStyle.roundedRect,
);

class _TextFieldPageState() extends State<TextFieldPage> {
  static const _moss = Color(0xFF2E7D4F);

  final _email = TextEditingController();
  final _quote = TextEditingController(
    text: 'A fern needs shade, damp soil and patience.',
  );
  var _enabled = true;
  var _error = false;
  var _hidden = true;
  var _labelled = false;
  var _readOnly = false;
  var _centered = false;
  var _limited = false;
  var _clear = GlassClearButtonMode.whileEditing;
  var _border = GlassTextFieldBorderStyle.roundedRect;
  var _looked = 'Select a word and choose Look Up';

  @override
  void dispose() {
    _email.dispose();
    _quote.dispose();
    super.dispose();
  }

  String? get _emailError {
    final email = _email.text;
    if (email.isEmpty || email.contains('@')) return null;
    return 'An email has an @ in it.';
  }

  GlassTextFieldStyle _styleOf(_Level level) => level == _Level.style
      ? GlassTextFieldStyle(
          borderStyle: _border,
          backgroundColor: WidgetStatePropertyAll(
            _moss.withValues(alpha: 0.12),
          ),
          borderColor: WidgetStatePropertyAll(_moss.withValues(alpha: 0.6)),
          foregroundColor: const WidgetStatePropertyAll(_moss),
          placeholderColor: WidgetStatePropertyAll(
            _moss.withValues(alpha: 0.6),
          ),
          cursorColor: const WidgetStatePropertyAll(_moss),
        )
      : GlassTextFieldStyle(borderStyle: _border);

  Widget _build(BuildContext context, _Level level) {
    final align = _centered ? TextAlign.center : TextAlign.start;
    final limit = _limited ? 12 : null;
    if (level == _Level.raw) {
      return InkField(
        label: 'Name',
        accent: _moss,
        enabled: _enabled,
        readOnly: _readOnly,
        textAlign: align,
        maxLength: limit,
      );
    }
    return GlassTextField(
      placeholder: 'Name',
      style: _styleOf(level),
      enabled: _enabled,
      readOnly: _readOnly,
      textAlign: align,
      maxLength: limit,
      clearButtonMode: _clear,
      labelText: _labelled ? 'Name' : null,
      helperText: _labelled ? 'As it shows on your profile' : null,
      errorText: _error ? 'Enter your name.' : null,
    );
  }

  Widget _preview(BuildContext context, _Level level) => FittedBox(
    fit: BoxFit.scaleDown,
    child: SizedBox(
      width: 130,
      child: level == _Level.raw
          ? const InkField(label: 'Name', accent: _moss)
          : GlassTextField(placeholder: 'Name', style: _styleOf(level)),
    ),
  );

  @override
  Widget build(BuildContext context) => BenchPage(
    name: 'GlassTextField',
    summary:
        'A field to type into, with no border, a line, a bezel, a rounded '
        'rect or a fill.',
    stageHeight: 160,
    levels: _Level.values,
    builder: _build,
    preview: _preview,
    onReset: () => setState(() {
      _enabled = true;
      _error = false;
      _labelled = false;
      _readOnly = false;
      _centered = false;
      _limited = false;
      _clear = GlassClearButtonMode.whileEditing;
      _border = GlassTextFieldBorderStyle.roundedRect;
    }),
    knobs: [
      BenchChoice<GlassTextFieldBorderStyle>(
        'Border',
        value: _border,
        options: const {
          GlassTextFieldBorderStyle.none: 'None',
          GlassTextFieldBorderStyle.line: 'Line',
          GlassTextFieldBorderStyle.bezel: 'Bezel',
          GlassTextFieldBorderStyle.roundedRect: 'Rounded',
          GlassTextFieldBorderStyle.filled: 'Filled',
        },
        onChanged: (border) => setState(() => _border = border),
      ),
      BenchChoice<GlassClearButtonMode>(
        'Clear button',
        value: _clear,
        options: const {
          GlassClearButtonMode.never: 'Never',
          GlassClearButtonMode.whileEditing: 'Editing',
          GlassClearButtonMode.unlessEditing: 'Not editing',
          GlassClearButtonMode.always: 'Always',
        },
        onChanged: (mode) => setState(() => _clear = mode),
      ),
      BenchToggle(
        'Enabled',
        icon: CupertinoIcons.hand_point_right_fill,
        value: _enabled,
        onChanged: (on) => setState(() => _enabled = on),
      ),
      BenchToggle(
        'Error',
        icon: CupertinoIcons.exclamationmark_circle_fill,
        value: _error,
        onChanged: (on) => setState(() => _error = on),
      ),
      BenchToggle(
        'Label',
        semanticLabel: 'Label and helper',
        icon: CupertinoIcons.tag_fill,
        value: _labelled,
        onChanged: (on) => setState(() => _labelled = on),
      ),
      BenchToggle(
        'Read only',
        icon: CupertinoIcons.lock_fill,
        value: _readOnly,
        onChanged: (on) => setState(() => _readOnly = on),
      ),
      BenchToggle(
        'Centered',
        icon: CupertinoIcons.text_aligncenter,
        value: _centered,
        onChanged: (on) => setState(() => _centered = on),
      ),
      BenchToggle(
        '12 letters',
        semanticLabel: 'At most 12 letters',
        icon: CupertinoIcons.textformat_123,
        value: _limited,
        onChanged: (on) => setState(() => _limited = on),
      ),
    ],
    notes: const [
      BenchNote(
        'A loupe over the caret',
        icon: CupertinoIcons.zoom_in,
        'Hold the text: a loupe of glass rises over the caret and follows the '
            'finger.',
      ),
      BenchNote(
        "The system's edit menu",
        icon: CupertinoIcons.doc_on_clipboard_fill,
        'A selection opens the menu of the platform itself, so Paste asks no '
            'permission on iOS.',
      ),
    ],
    uses: [
      BenchUse(
        'Sign in',
        'The email says what is wrong under it as you type. The password '
            'shows its text from a plain button at its end.',
        child: Stage(
          height: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassTextField(
                controller: _email,
                style: _rounded,
                placeholder: 'Email',
                keyboardType: TextInputType.emailAddress,
                textCapitalization: TextCapitalization.none,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                errorText: _emailError,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              GlassTextField(
                placeholder: 'Password',
                style: _rounded,
                obscureText: _hidden,
                autofillHints: const [AutofillHints.password],
                suffix: GlassButton.plain(
                  onPressed: () => setState(() => _hidden = !_hidden),
                  semanticLabel: _hidden ? 'Show password' : 'Hide password',
                  child: Icon(
                    _hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      BenchUse(
        'An action of its own in the menu',
        "The system's edit menu over a selection, with the field's own "
            'actions and one more.',
        child: Stage(
          height: null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassTextField(
                controller: _quote,
                style: _rounded,
                maxLines: 2,
                contextMenuBuilder: (context, editable) =>
                    GlassEditMenu.editableText(
                      editableTextState: editable,
                      buttonItems: [
                        ...editable.contextMenuButtonItems,
                        ContextMenuButtonItem(
                          label: 'Look Up',
                          onPressed: () {
                            final value = editable.textEditingValue;
                            final word = value.selection.textInside(value.text);
                            editable.hideToolbar();
                            setState(
                              () => _looked = word.trim().isEmpty
                                  ? 'Nothing selected'
                                  : 'Looked up "${word.trim()}"',
                            );
                          },
                        ),
                      ],
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                _looked,
                style: TextStyle(
                  color: GlassDynamicColor.resolve(
                    GlassColors.secondaryLabel,
                    context,
                  ),
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
      const BenchUse(
        'A settings form',
        'GlassTextFieldRow puts a field in a list, its text in line with the '
            "other rows'.",
        flush: true,
        child: GlassListSection(
          children: [
            GlassTextFieldRow(field: GlassTextField(placeholder: 'Name')),
            GlassTextFieldRow(
              field: GlassTextField(
                placeholder: 'Email',
                keyboardType: TextInputType.emailAddress,
              ),
            ),
          ],
        ),
      ),
      const BenchUse(
        'A note',
        'Three lines tall, growing to six before it scrolls.',
        child: Stage(
          height: null,
          child: GlassTextField(
            placeholder: 'What happened?',
            style: _rounded,
            minLines: 3,
            maxLines: 6,
          ),
        ),
      ),
    ],
  );
}
