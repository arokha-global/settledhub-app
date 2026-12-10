import 'package:flutter/material.dart';

/// SettledHub logo (same file as the website's public/logo.png).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 44});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'SettledHub',
      errorBuilder: (_, _, _) => Text(
        'SettledHub',
        style: TextStyle(
          fontSize: height * 0.55,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
