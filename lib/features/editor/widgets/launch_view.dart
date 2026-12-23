import 'package:flutter/material.dart';

import '../../../core/brand_colors.dart';

class LaunchView extends StatefulWidget {
  const LaunchView({super.key, required this.progress});

  final int progress;

  @override
  State<LaunchView> createState() => _LaunchViewState();
}

class _LaunchViewState extends State<LaunchView> {
  static const mark = AssetImage('assets/images/mokapin_mark.png');
  bool isPrecached = false;

  // Keeps the native splash visible until the logo is ready to paint.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (isPrecached) return;
    isPrecached = true;
    final binding = WidgetsBinding.instance..deferFirstFrame();
    precacheImage(mark, context).whenComplete(binding.allowFirstFrame);
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: BrandColors.background,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Image(image: mark, width: 112),
            Padding(
              padding: const EdgeInsets.only(top: 192),
              child: SizedBox(
                width: 96,
                child: LinearProgressIndicator(
                  value: widget.progress / 100,
                  minHeight: 3,
                  color: BrandColors.primary,
                  backgroundColor: Colors.white12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
