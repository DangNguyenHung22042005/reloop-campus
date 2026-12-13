import 'package:flutter/material.dart';

class LoadingSurface extends StatefulWidget {
  const LoadingSurface({super.key, this.height = 136});
  final double height;
  @override
  State<LoadingSurface> createState() => _LoadingSurfaceState();
}

class _LoadingSurfaceState extends State<LoadingSurface>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
      pulse.value = .5;
    } else if (!pulse.isAnimating) {
      pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải',
    child: FadeTransition(
      opacity: Tween(begin: .5, end: 1.0).animate(pulse),
      child: Container(
        height: widget.height,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final factor in [.65, .38])
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: FractionallySizedBox(
                  widthFactor: factor,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Theme.of(context).colorScheme.surface,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
