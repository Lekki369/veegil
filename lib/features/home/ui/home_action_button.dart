import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomeActionButton extends StatelessWidget {
  const HomeActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      minimumSize: const Size.fromHeight(76),
    );

    void handleTap() {
      HapticFeedback.lightImpact();
      onPressed();
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );

    if (isPrimary) {
      return FilledButton(
        onPressed: handleTap,
        style: style,
        child: content,
      );
    }

    return FilledButton.tonal(
      onPressed: handleTap,
      style: style,
      child: content,
    );
  }
}
