import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ticket_palette.dart';

const List<({int turns, String label})> _alertOptions = [
  (turns: 5, label: '5 turnos previos'),
  (turns: 3, label: '3 turnos previos'),
  (turns: 2, label: '2 turnos previos'),
  (turns: 0, label: 'Sin notificación (desactivar)'),
];

class AdjustAlertDialog extends StatefulWidget {
  const AdjustAlertDialog({super.key, required this.initialTurns});

  final int initialTurns;

  @override
  State<AdjustAlertDialog> createState() => _AdjustAlertDialogState();
}

class _AdjustAlertDialogState extends State<AdjustAlertDialog> {
  late int _turns = widget.initialTurns;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: TicketPalette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: TicketPalette.navyA(0.10)),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      actionsPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: TicketPalette.emeraldA(0.14),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: TicketPalette.emerald,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Ajustar alerta',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: TicketPalette.navy,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '¿Con cuántos turnos de anticipación deseas recibir la notificación?',
              style: TextStyle(
                fontSize: 14,
                color: TicketPalette.slate,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            for (final option in _alertOptions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _AlertOptionTile(
                  label: option.label,
                  isDisableOption: option.turns == 0,
                  selected: _turns == option.turns,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _turns = option.turns);
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: TicketPalette.navyA(0.20),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(
                      color: TicketPalette.slate,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _turns),
                  style: FilledButton.styleFrom(
                    backgroundColor: TicketPalette.navy,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Guardar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AlertOptionTile extends StatelessWidget {
  const _AlertOptionTile({
    required this.label,
    required this.selected,
    required this.isDisableOption,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDisableOption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isDisableOption ? TicketPalette.danger : TicketPalette.emerald;
    final selectedBg =
        isDisableOption ? TicketPalette.dangerBg : TicketPalette.emeraldA(0.12);

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        animationDuration: const Duration(milliseconds: 160),
        color: selected ? selectedBg : TicketPalette.bgLight,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? accent : TicketPalette.navyA(0.12),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: selected ? accent : TicketPalette.slate,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? accent : TicketPalette.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}