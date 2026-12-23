import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/stage.dart';

// #docregion
class const DeparturesPage({super.key}) extends StatefulWidget {
  @override
  State<DeparturesPage> createState() => _DeparturesPageState();
}

class _DeparturesPageState() extends State<DeparturesPage> {
  final _refresh = GlassRefreshController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _refresh.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() =>
      Future<void>.delayed(const Duration(milliseconds: 1600));

  // #docregion look
  Future<void> _reload() async {
    if (_refresh.isRefreshing) return;
    _refresh.beginRefreshing();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    unawaited(
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      ),
    );
    await _load();
    if (mounted) _refresh.endRefreshing();
  }
  // #enddocregion look

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Departures'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.arrow_clockwise),
          semanticLabel: 'Reload',
          onPressed: () => unawaited(_reload()),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          GlassSliverRefreshControl(controller: _refresh, onRefresh: _load),
          SliverSafeArea(
            top: false,
            sliver: GlassSliverListSection(
              layout: GlassListLayout.plain,
              itemCount: _ferries.length,
              itemBuilder: (context, i) => GlassListRow(
                title: Text(_ferries[i].$1),
                detail: Text(_ferries[i].$2),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

const _ferries = [
  ('Harbour island', '10:15'),
  ('Lighthouse', '10:40'),
  ('North pier', '11:05'),
  ('Harbour island', '11:15'),
  ('Seal bay', '11:30'),
  ('Lighthouse', '11:40'),
  ('North pier', '12:05'),
  ('Harbour island', '12:15'),
  ('Seal bay', '12:45'),
  ('Lighthouse', '13:10'),
  ('North pier', '13:35'),
];
// #enddocregion

const demo = Demo(child: DeparturesPage(), frame: DemoFrame.phone, height: 520);
