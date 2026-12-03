import 'dart:async';
import 'package:flutter/material.dart';

class RequestTicketModal extends StatefulWidget {
  final Function(Map<String, dynamic>) onTicketCreated;
  final List<Map<String, dynamic>> activeTickets;

  const RequestTicketModal({
    super.key,
    required this.onTicketCreated,
    required this.activeTickets,
  });

  @override
  State<RequestTicketModal> createState() => _RequestTicketModalState();
}

class _RequestTicketModalState extends State<RequestTicketModal> {
  static const Color _navyPrimary = Color(0xFF1E3246);
  static const Color _emeraldMuted = Color(0xFF437C68);
  static const Color _bgLight = Color(0xFFF7F9F8);
  static const Color _cardFill = Color(0xFFFFFFFF);
  static const Color _warningColor = Color(0xFFB45309);
  static const Color _warningBg = Color(0xFFFFFBEB);
  static const Color _warningBorder = Color(0xFFFCD34D);

  // Puedes agregar aquí todas las especialidades que necesites
  static const List<String> _specialties = [
    'Medicina General',
    'Pediatría',
    'Odontología',
    'Ginecología',
    'Cardiología',
    'Dermatología',
    'Oftalmología',
    'Traumatología',
    'Neurología',
    'Nutrición',
  ];

  String selectedSpecialty = 'Medicina General';
  String selectedShift = 'Mañana';
  bool _isSpecialtyDropdownOpen = false;

  String? _duplicateWarningMessage;
  Timer? _warningTimer;

  @override
  void dispose() {
    _warningTimer?.cancel();
    super.dispose();
  }

  void _showTopDuplicateWarning(String specialty) {
    _warningTimer?.cancel();

    setState(() {
      _duplicateWarningMessage =
          'Ya posees una ficha médica activa para $specialty.';
    });

    _warningTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _duplicateWarningMessage = null;
      });
    });
  }

  void _dismissWarning() {
    _warningTimer?.cancel();
    setState(() {
      _duplicateWarningMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final double maxSheetHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      decoration: BoxDecoration(
        color: _cardFill,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: _navyPrimary.withValues(alpha: 0.10)),
        ),
        boxShadow: [
          BoxShadow(
            color: _navyPrimary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Indicador superior del modal
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _navyPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Título y botón cerrar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Solicitar Ficha Médica',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _navyPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: _bgLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _navyPrimary.withValues(alpha: 0.10),
                    ),
                  ),
                  child: IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      color: _navyPrimary,
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),

            // Alerta superior dentro de la vista
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _duplicateWarningMessage != null
                  ? Padding(
                      key: const ValueKey('duplicate_warning_banner'),
                      padding: const EdgeInsets.only(top: 12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _warningBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _warningBorder),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: _warningColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _duplicateWarningMessage!,
                                style: const TextStyle(
                                  color: _warningColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _dismissWarning,
                              child: const Padding(
                                padding: EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 17,
                                  color: _warningColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            const SizedBox(height: 18),

            // Selección de Especialidad con scroll interno acotado
            const Text(
              'Especialidad',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _navyPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      _isSpecialtyDropdownOpen = !_isSpecialtyDropdownOpen;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      color: _bgLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _isSpecialtyDropdownOpen
                            ? _emeraldMuted
                            : _navyPrimary.withValues(alpha: 0.12),
                        width: _isSpecialtyDropdownOpen ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.medical_services_outlined,
                          color: _navyPrimary.withValues(alpha: 0.65),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            selectedSpecialty,
                            style: const TextStyle(
                              color: _navyPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          _isSpecialtyDropdownOpen
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: _navyPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isSpecialtyDropdownOpen)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 210),
                    child: Container(
                      margin: const EdgeInsets.only(top: 6),
                      decoration: BoxDecoration(
                        color: _cardFill,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _navyPrimary.withValues(alpha: 0.12),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _navyPrimary.withValues(alpha: 0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _specialties.length,
                        itemBuilder: (context, index) {
                          final String specialty = _specialties[index];
                          final bool isSelected = selectedSpecialty == specialty;

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              setState(() {
                                selectedSpecialty = specialty;
                                _isSpecialtyDropdownOpen = false;
                              });
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? _emeraldMuted.withValues(alpha: 0.12)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      specialty,
                                      style: TextStyle(
                                        color: isSelected
                                            ? _emeraldMuted
                                            : _navyPrimary,
                                        fontSize: 14.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: _emeraldMuted,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 18),

            // Selección de Jornada (Mañana / Tarde con ícono solar)
            // Selección de Jornada (Mañana / Tarde invertidos)
            const Text(
              'Jornada del Día',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _navyPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wb_twilight_rounded, size: 17),
                        SizedBox(width: 6),
                        Text('Turno Mañana'),
                      ],
                    ),
                    selected: selectedShift == 'Mañana',
                    selectedColor: _emeraldMuted,
                    backgroundColor: _bgLight,
                    side: BorderSide(
                      color: selectedShift == 'Mañana'
                          ? _emeraldMuted
                          : _navyPrimary.withValues(alpha: 0.12),
                    ),
                    labelStyle: TextStyle(
                      color: selectedShift == 'Mañana'
                          ? Colors.white
                          : _navyPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    iconTheme: IconThemeData(
                      color: selectedShift == 'Mañana'
                          ? Colors.white
                          : _navyPrimary,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (selected) {
                      if (selected) setState(() => selectedShift = 'Mañana');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wb_sunny_rounded, size: 17),
                        SizedBox(width: 6),
                        Text('Turno Tarde'),
                      ],
                    ),
                    selected: selectedShift == 'Tarde',
                    selectedColor: _emeraldMuted,
                    backgroundColor: _bgLight,
                    side: BorderSide(
                      color: selectedShift == 'Tarde'
                          ? _emeraldMuted
                          : _navyPrimary.withValues(alpha: 0.12),
                    ),
                    labelStyle: TextStyle(
                      color: selectedShift == 'Tarde'
                          ? Colors.white
                          : _navyPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                    iconTheme: IconThemeData(
                      color: selectedShift == 'Tarde'
                          ? Colors.white
                          : _navyPrimary,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (selected) {
                      if (selected) setState(() => selectedShift = 'Tarde');
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Botón Confirmar Reserva
            Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: _navyPrimary.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navyPrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final bool hasDuplicateSpecialty = widget.activeTickets.any(
                    (ticket) =>
                        ticket['specialty'].toString().toLowerCase() ==
                        selectedSpecialty.toLowerCase(),
                  );

                  if (hasDuplicateSpecialty) {
                    _showTopDuplicateWarning(selectedSpecialty);
                    return;
                  }

                  _dismissWarning();

                  final newTicket = {
                    'id': DateTime.now().millisecondsSinceEpoch,
                    'specialty': selectedSpecialty,
                    'ticketNumber': 22,
                    'shift': selectedShift.toUpperCase(),
                    'time': selectedShift == 'Mañana'
                        ? 'Hoy, 10:15 AM'
                        : 'Hoy, 03:00 PM',
                    'room': selectedSpecialty == 'Pediatría'
                        ? 'Consultorio 02'
                        : 'Consultorio 05',
                    'doctor': selectedSpecialty == 'Pediatría'
                        ? 'Dra. María Ugarte'
                        : 'Dr. Carlos Mendoza',
                    'peopleAhead': 5,
                    'alertTurnsBefore': 3,
                  };

                  widget.onTicketCreated(newTicket);
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ficha para $selectedSpecialty confirmada.'),
                      backgroundColor: _emeraldMuted,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                },
                child: const Text(
                  'Confirmar Reserva',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}