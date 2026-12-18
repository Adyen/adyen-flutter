import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class ComponentContainer extends StatelessWidget {
  const ComponentContainer({
    super.key,
    required this.viewportHeight,
    required this.componentWidgetKey,
    required this.initialViewPortHeight,
    required this.componentWidget,
  });

  final double bottomSpacing = 8;
  final double initialViewPortHeight;
  final int? viewportHeight;
  final Key componentWidgetKey;
  final Widget componentWidget;

  @override
  Widget build(BuildContext context) {
    final view = SizedBox(
      key: componentWidgetKey,
      height: _determineHeight(viewportHeight),
      child: componentWidget,
    );
    if (defaultTargetPlatform == TargetPlatform.android) {
      // HCPP needs a painted platform view before it can report its height.
      return Stack(
        children: [
          view,
          if (viewportHeight == null)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      );
    }

    return Stack(
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastOutSlowIn,
          opacity: viewportHeight != null ? 1 : 0,
          child: view,
        ),
        if (viewportHeight == null)
          SizedBox(
            height: initialViewPortHeight,
            child: const Center(child: SizedBox.shrink()),
          )
      ],
    );
  }

  double _determineHeight(int? height) {
    return height == null ? initialViewPortHeight : height + bottomSpacing;
  }
}
