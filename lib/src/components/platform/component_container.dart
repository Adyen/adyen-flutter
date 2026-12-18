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
    final isLoading = viewportHeight == null;
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final view = SizedBox(
      key: componentWidgetKey,
      height: _determineHeight(viewportHeight),
      child: componentWidget,
    );

    return Stack(
      children: [
        // HCPP needs a painted platform view before it can report its height.
        if (isAndroid)
          view
        else
          AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            curve: Curves.fastOutSlowIn,
            opacity: isLoading ? 0 : 1,
            child: view,
          ),
        if (isAndroid && isLoading)
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: const Center(child: CircularProgressIndicator()),
            ),
          ),
      ],
    );
  }

  double _determineHeight(int? height) {
    return height == null ? initialViewPortHeight : height + bottomSpacing;
  }
}
