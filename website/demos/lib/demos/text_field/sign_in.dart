import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const SignIn({super.key}) extends StatefulWidget {
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState() extends State<SignIn> {
  final _form = GlobalKey<FormState>();
  var _hidden = true;

  static final _style = GlassTextField.styleFrom(
    borderStyle: GlassTextFieldBorderStyle.filled,
  );

  void _submit() {
    if (_form.currentState!.validate()) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) => GlassSurface(
    role: GlassRole.panel,
    shape: const LiquidRoundedSuperellipse(radius: 34),
    glass: const Glass.regular(
      tint: GlassDynamicColor.withBrightness(
        color: Color(0x99FFFFFF),
        darkColor: Color(0x99000000),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              // #docregion look
              FormField<String>(
                initialValue: '',
                autovalidateMode: AutovalidateMode.onUnfocus,
                validator: (email) =>
                    email!.contains('@') ? null : 'Enter your full email.',
                builder: (field) => GlassTextField(
                  onChanged: field.didChange,
                  errorText: field.errorText,
                  placeholder: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  style: _style,
                ),
              ),
              // #enddocregion look
              // #docregion password
              FormField<String>(
                initialValue: '',
                validator: (password) =>
                    password!.isEmpty ? 'Enter your password.' : null,
                builder: (field) => GlassTextField(
                  onChanged: field.didChange,
                  onSubmitted: (_) => _submit(),
                  errorText: field.errorText,
                  placeholder: 'Password',
                  obscureText: _hidden,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.go,
                  suffix: GlassButton.plain(
                    onPressed: () => setState(() => _hidden = !_hidden),
                    semanticLabel: _hidden ? 'Show password' : 'Hide password',
                    child: Icon(
                      _hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                      size: 20,
                    ),
                  ),
                  style: _style,
                ),
              ),
              // #enddocregion password
              GlassButton.filled(
                onPressed: _submit,
                child: const Text('Sign in'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
// #enddocregion

const demo = Demo(
  child: SignIn(),
  backdrop: Backdrop.alpine,
  height: 460,
  zoom: 1.6,
);
