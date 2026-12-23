import 'package:flutter/material.dart';

import '../features/editor/editor_page.dart';

class MokapinApp extends StatelessWidget {
  const MokapinApp({super.key});

  @override
  Widget build(BuildContext context) =>
      const MaterialApp(debugShowCheckedModeBanner: false, home: EditorPage());
}
