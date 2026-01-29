import 'package:flutter/material.dart';

class Body extends StatelessWidget {
  const Body({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height,
      ),
      child: Stack(
        children: [
          // Background image
          Positioned.fill(
            child: Opacity(
              opacity: .05,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Image.asset('assets/images/bg.png', fit: BoxFit.contain),
              ),
            ),
          ),

          // Foreground content
          child,
        ],
      ),
    );
  }
}
