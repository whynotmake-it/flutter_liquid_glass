abstract class BuildContext {}

abstract class StatefulWidget {}

abstract class State<T extends StatefulWidget> {
  BuildContext get context => throw UnimplementedError();

  T get widget => throw UnimplementedError();

  bool get mounted => true;

  void setState(void Function() fn) {}
}
