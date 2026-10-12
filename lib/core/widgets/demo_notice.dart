import 'package:flutter/material.dart';

void showDemoNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('$message Демонстраційний режим: дані не зберігаються.'),
    ),
  );
}
