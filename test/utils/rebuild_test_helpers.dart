import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Host that rebuilds its child with new widget instances, like a parent
/// `setState` would.
class RebuildHost extends StatefulWidget {
  const RebuildHost({super.key, required this.builder});

  final Widget Function() builder;

  @override
  State<RebuildHost> createState() => RebuildHostState();
}

class RebuildHostState extends State<RebuildHost> {
  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => widget.builder();
}

extension RebuildHostTester on WidgetTester {
  /// Rebuilds the subtree owned by [host] with new widget instances.
  Future<void> rebuild(GlobalKey<RebuildHostState> host) async {
    host.currentState!.rebuild();
    await pumpAndSettle();
  }
}

/// The notifiers used by [component]'s `ValueListenableBuilder`s.
///
/// They must be owned by the component's `State`, so rebuilding the widget
/// reuses them instead of creating another pair that nothing can dispose.
List<ValueListenable<bool>> componentNotifiers(
  WidgetTester tester,
  Finder component,
) =>
    tester
        .widgetList<ValueListenableBuilder<bool>>(
          find.descendant(
            of: component,
            matching: find.byType(ValueListenableBuilder<bool>),
          ),
        )
        .map((builder) => builder.valueListenable)
        .toList();

/// A checkout whose callbacks never run in these tests.
AdvancedCheckout testCheckout() => AdvancedCheckout(
      onSubmit: (_, [__]) async => Finished(resultCode: 'Authorised'),
      onAdditionalDetails: (_) async => Finished(resultCode: 'Authorised'),
    );
