import 'package:flutter/material.dart';

class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    this.hint,
    this.initialValue,
    this.password = false,
    this.email = false,
  });
  final String label;
  final String? hint;
  final String? initialValue;
  final bool password;
  final bool email;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextFormField(
        initialValue: initialValue,
        obscureText: password,
        keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
        enableSuggestions: !password,
        autocorrect: !password,
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}
