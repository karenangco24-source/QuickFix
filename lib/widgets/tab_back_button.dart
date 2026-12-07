import 'package:flutter/material.dart';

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