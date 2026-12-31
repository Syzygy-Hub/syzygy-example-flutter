import 'package:flutter/material.dart' hide TabBar;
import 'package:syzygy_ui_flutter/syzygy_ui_flutter.dart';

/// Bars, tabs, steps, a side menu and the page transitions.
class NavigationGallery extends StatefulWidget {
  const NavigationGallery({super.key, required this.show});

  final ValueChanged<String> show;

  @override
  State<NavigationGallery> createState() => _NavigationGalleryState();
}

class _NavigationGalleryState extends State<NavigationGallery> {
  static const _steps = ['Cart', 'Address', 'Payment'];
  static const _tabs = [
    TabBarItem(tag: 'home', icon: Icons.home_outlined, label: 'Home'),
    TabBarItem(tag: 'search', icon: Icons.search, label: 'Search'),
    TabBarItem(tag: 'profile', icon: Icons.person_outline, label: 'Profile'),
  ];

  int _step = 0;
  String _tab = 'home';

  void _select(String tab) {
    setState(() => _tab = tab);
    widget.show('Tab: $tab');
  }

  Future<void> _open(String name, PageRouteBuilder<void> route) async {
    await Navigator.of(context).push(route);
    if (mounted) widget.show('Closed the $name page');
  }

  @override
  Widget build(BuildContext context) {
    Widget page(BuildContext context) => const _TransitionPage();
    final transitions = <String, PageRouteBuilder<void> Function()>{
      'slide': () => NavigationTransitions.slideTransition(builder: page),
      'slide up': () => NavigationTransitions.slideVerticalTransition(
        builder: page,
        topToBottom: false,
      ),
      'cross-fade': () =>
          NavigationTransitions.crossFadeTransition(builder: page),
      'modal': () =>
          NavigationTransitions.modalPresentationTransition(builder: page),
      'scale': () => NavigationTransitions.scaleTransition(builder: page),
      'fade through': () =>
          NavigationTransitions.fadeThroughTransition(builder: page),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        SecondaryButton(
          label: 'Next step',
          onPressed: () {
            setState(() => _step = (_step + 1) % _steps.length);
            widget.show('Step: ${_steps[_step]}');
          },
        ),
        StepIndicator(steps: _steps, currentStep: _step),
        SyzygyAppBar(
          title: 'SyzygyAppBar',
          leading: AppBackButton(
            onPressed: () => widget.show('AppBackButton: tapped'),
          ),
        ),
        Breadcrumbs(
          items: [
            BreadcrumbItem(
              label: 'Shop',
              onTap: () => widget.show('Breadcrumbs: Shop'),
            ),
            const BreadcrumbItem(label: 'Shoes'),
          ],
        ),
        TabBar<String>(
          items: _tabs,
          selection: _tab,
          onSelectionChanged: _select,
        ),
        FloatingTabBar<String>(
          items: _tabs,
          selection: _tab,
          onSelectionChange: _select,
        ),
        _MenuPanel(show: widget.show),
        const Text('NavigationTransitions, each opens a page:'),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final MapEntry(key: name, value: route) in transitions.entries)
              GhostButton(label: name, onPressed: () => _open(name, route())),
          ],
        ),
      ],
    );
  }
}

/// A small screen of its own, as a side menu belongs to a [Scaffold].
class _MenuPanel extends StatelessWidget {
  const _MenuPanel({required this.show});

  final ValueChanged<String> show;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: ClipRect(
      child: Scaffold(
        primary: false,
        drawer: SideMenu(
          child: Builder(
            builder: (context) => ListRow(
              title: 'Choose this',
              onTap: () {
                Scaffold.of(context).closeDrawer();
                show('SideMenu: chosen');
              },
            ),
          ),
        ),
        body: Builder(
          builder: (context) => Center(
            child: SecondaryButton(
              label: 'Open the side menu',
              onPressed: () {
                Scaffold.of(context).openDrawer();
                show('SideMenu: open');
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _TransitionPage extends StatelessWidget {
  const _TransitionPage();

  @override
  Widget build(BuildContext context) => const Scaffold(
    appBar: SyzygyAppBar(title: 'Transition', leading: AppBackButton()),
    body: Center(child: Text('Go back to see it in reverse')),
  );
}
