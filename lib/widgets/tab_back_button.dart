import 'package:flutter/material.dart';

/// The back arrow shown at the top-left of the main tab screens.
/// It takes the person back to the tab they came from.
class TabBackButton extends StatelessWidget {
  const TabBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Back',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: onPressed,
    );
  }
}