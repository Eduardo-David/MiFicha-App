import 'package:flutter/material.dart';

class ProfilePalette {
  static const navyPrimary = Color(0xFF1E3246);
  static const emeraldMuted = Color(0xFF437C68);
  static const slateText = Color(0xFF64748B);
  static const bgLight = Color(0xFFF7F9F8);
  static const cardFill = Color(0xFFFFFFFF);
  static const dangerRed = Colors.redAccent;
}

class ProfileCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: ProfilePalette.cardFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ProfilePalette.navyPrimary.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: ProfilePalette.navyPrimary.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class ProfileReadOnlyTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const ProfileReadOnlyTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ProfilePalette.bgLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ProfilePalette.navyPrimary.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: ProfilePalette.slateText.withValues(alpha: 0.75),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: ProfilePalette.slateText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: ProfilePalette.slateText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  const ProfileInputField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.enabled = true,
    this.keyboardType = TextInputType.text,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      style: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: enabled ? ProfilePalette.navyPrimary : ProfilePalette.slateText,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontSize: 13, color: ProfilePalette.slateText),
        prefixIcon: Icon(
          icon,
          size: 20,
          color: enabled
              ? ProfilePalette.navyPrimary.withValues(alpha: 0.70)
              : ProfilePalette.slateText.withValues(alpha: 0.75),
        ),
        filled: true,
        fillColor: enabled ? ProfilePalette.cardFill : ProfilePalette.bgLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: ProfilePalette.navyPrimary.withValues(alpha: 0.12),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: ProfilePalette.navyPrimary.withValues(alpha: 0.12),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: ProfilePalette.emeraldMuted,
            width: 1.5,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: ProfilePalette.navyPrimary.withValues(alpha: 0.08),
          ),
        ),
      ),
      validator: validator ??
          (value) {
            if (enabled && (value == null || value.trim().isEmpty)) {
              return 'Este campo no puede estar vacío';
            }
            return null;
          },
    );
  }
}