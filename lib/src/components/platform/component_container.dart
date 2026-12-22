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
    // HCPP needs a painted platform view before it can report its height, and
    // Flutter skips painting at alpha 0.
    final loadingOpacity = isAndroid ? 1 / 255 : 0.0;

    return Stack(
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastOutSlowIn,
          opacity: isLoading ? loadingOpacity : 1,
          child: ExcludeSemantics(
            excluding: isLoading,
            child: SizedBox(
              key: componentWidgetKey,
              height: _determineHeight(viewportHeight),
              child: componentWidget,
            ),
          ),
        ),
        if (isAndroid && isLoading)
          const Positioned.fill(
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  double _determineHeight(int? height) {
    return height == null ? initialViewPortHeight : height + bottomSpacing;
  }
}
