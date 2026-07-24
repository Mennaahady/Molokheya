import 'package:flutter/material.dart';

/// A plain Scaffold on the app's flat cream background — used by every
/// screen instead of building a Scaffold directly, so a future background
/// treatment only needs to change in one place.
class TexturedScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;

  const TexturedScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      body: body,
    );
  }
}
