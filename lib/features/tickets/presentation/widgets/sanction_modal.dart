import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../services/appointment_service.dart';

abstract final class _Palette {
  static const navy = Color(0xFF1E3246);
  static const emerald = Color(0xFF437C68);
  static const bgLight = Color(0xFFF7F9F8);
  static const surface = Color(0xFFFFFFFF);
  static const dangerDark = Color(0xFF991B1B);
  static const dangerText = Color(0xFFB91C1C);
  static const dangerBg = Color(0xFFFEF2F2);
  static const dangerBorder = Color(0xFFFCA5A5);

  static Color navyA(double a) => navy.withValues(alpha: a);
}

class SanctionModal extends StatefulWidget {
  const SanctionModal({
    super.key,
    required this.hasActiveSanction,
    required this.sanctionUntil,
    this.sanctionId,
    required this.onAppealSubmitted,
  });

  final bool hasActiveSanction;
  final String sanctionUntil;
  final String? sanctionId;
  final void Function(Map<String, dynamic> appealData) onAppealSubmitted;

  static Future<void> show(
    BuildContext context, {
    required bool hasActiveSanction,
    required String sanctionUntil,
    String? sanctionId,
    required void Function(Map<String, dynamic> appealData) onAppealSubmitted,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => SanctionModal(
        hasActiveSanction: hasActiveSanction,
        sanctionUntil: sanctionUntil,
        sanctionId: sanctionId,
        onAppealSubmitted: onAppealSubmitted,
      ),
    );
  }

  @override
  State<SanctionModal> createState() => _SanctionModalState();
}

class _SanctionModalState extends State<SanctionModal> {
  final TextEditingController _reasonController = TextEditingController();
  bool _showForm = false;
  bool _isSubmitting = false;
  String? _evidenceFileName;
  List<int>? _evidenceBytes;
  String? _errorText;
  bool _submitted = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _pickEvidence() {
    HapticFeedback.selectionClick();
    // Placeholder en memoria para pruebas; conecta file_picker / image_picker para archivo real.
    setState(() {
      _evidenceFileName = 'certificado_medico_evidencia.jpg';
      _evidenceBytes = utf8.encode('evidencia_prueba_micha');
      _errorText = null;
    });
  }

  Future<void> _submitAppeal() async {
    if (_isSubmitting) return;
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorText = 'Ingresa el motivo o explicación de la ausencia.');
      return;
    }
    if (_evidenceBytes == null || _evidenceBytes!.isEmpty) {
      setState(() => _errorText = 'Adjunta una imagen de evidencia antes de enviar.');
      return;
    }

    final sanctionId = widget.sanctionId?.trim() ?? '';
    if (sanctionId.isEmpty) {
      setState(() => _errorText = 'No se encontró el ID de la sanción activa.');
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final result = await AppointmentService.submitSanctionAppeal(
      sanctionId: sanctionId,
      motivo: reason,
      fileBytes: _evidenceBytes,
      fileName: _evidenceFileName ?? 'evidencia.jpg',
    );

    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _isSubmitting = false;
        _errorText = result.message;
      });
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorText = null;
      _submitted = true;
      _showForm = false;
    });

    widget.onAppealSubmitted({
      'reason': reason,
      'evidenceName': _evidenceFileName,
      'status': result.data?['status']?.toString() ?? 'PENDIENTE_DE_REVISION',
      'data': result.data,
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: _Palette.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 14, 24, 20 + bottomInset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _Palette.navyA(0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mi Sanción',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _Palette.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: _Palette.navy),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildStatusCard(),
                const SizedBox(height: 16),
                if (_submitted)
                  _buildSubmittedBox()
                else if (!_showForm)
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: widget.hasActiveSanction
                          ? () => setState(() => _showForm = true)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _Palette.navy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.edit_note_rounded, size: 20),
                      label: const Text(
                        'Enviar Impugnación',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  )
                else
                  _buildAppealForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    if (!widget.hasActiveSanction) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _Palette.bgLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Palette.navyA(0.08)),
        ),
        child: const Row(
          children: [
            Icon(Icons.verified_user_outlined, color: _Palette.emerald),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'No tienes sanciones activas. Puedes solicitar fichas normalmente.',
                style: TextStyle(fontSize: 14, color: _Palette.navy),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Palette.dangerBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Palette.dangerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sanción activa por inasistencia',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _Palette.dangerDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Restricción vigente hasta ${widget.sanctionUntil}.',
            style: const TextStyle(fontSize: 13.5, color: _Palette.dangerText),
          ),
        ],
      ),
    );
  }

  Widget _buildAppealForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Motivo / Explicación de la ausencia',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _Palette.navy,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _reasonController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Describe el motivo de tu inasistencia...',
            filled: true,
            fillColor: _Palette.bgLight,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: _Palette.navyA(0.12)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _isSubmitting ? null : _pickEvidence,
          style: OutlinedButton.styleFrom(
            foregroundColor: _Palette.navy,
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(Icons.attach_file_rounded, size: 19),
          label: Text(
            _evidenceFileName ?? 'Adjuntar imagen de evidencia',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorText!,
            style: const TextStyle(
              color: _Palette.dangerText,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _isSubmitting ? null : _submitAppeal,
            style: FilledButton.styleFrom(
              backgroundColor: _Palette.emerald,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              _isSubmitting ? 'Enviando...' : 'Confirmar y Enviar',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmittedBox() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Palette.bgLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Palette.emerald.withValues(alpha: 0.35)),
      ),
      child: const Text(
        'Tu impugnación fue enviada y será evaluada por el administrador del hospital.',
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: _Palette.navy,
        ),
      ),
    );
  }
}