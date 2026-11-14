import 'package:flutter/material.dart';

import '../../casting/casting_tokens.dart';

class RuleSearchBar extends StatelessWidget {
  const RuleSearchBar({
    super.key,
    required this.hintText,
    required this.onChanged,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: CastingTokens.textPrimary),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: CastingTokens.textSecondary),
          prefixIcon: const Icon(Icons.search, color: CastingTokens.textBody),
          filled: true,
          fillColor: CastingTokens.surfaceActive,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: CastingTokens.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: CastingTokens.accentBorder),
          ),
        ),
      ),
    );
  }
}
