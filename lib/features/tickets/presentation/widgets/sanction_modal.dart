import 'dart:io';
//import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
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
  bool _isPickingFile = false;
  String? _evidenceFileName;
  Uint8List? _evidenceBytes;
  String? _errorText;
  bool _submitted = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _pickEvidence() async {
    if (_isPickingFile || _isSubmitting) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isPickingFile = true;
      _errorText = null;
    });

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (!mounted) return;
      if (files.isEmpty) {
        setState(() => _isPickingFile = false);
        return;
      }

      final picked = files.first;
      Uint8List? bytes;
      try {
        bytes = await picked.readAsBytes();
      } catch (_) {
        if (picked.path != null) {
          bytes = await File(picked.path!).readAsBytes();
        }
      }

      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _isPickingFile = false;
          _errorText = 'No se pudo leer el archivo seleccionado.';
        });
        return;
      }

      setState(() {
        _evidenceFileName = picked.name;
        _evidenceBytes = bytes;
        _isPickingFile = false;
        _errorText = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isPickingFile = false;
        _errorText = 'Ocurrió un error al seleccionar el archivo.';
      });
    }
  }

  void _clearEvidence() {
    if (_isSubmitting) return;
    setState(() {
      _evidenceFileName = null;
      _evidenceBytes = null;
      _errorText = null;
    });
  }

  Future<void> _submitAppeal() async {
    if (_isSubmitting) return;
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(
        () => _errorText = 'Ingresa el motivo o explicación de la ausencia.',
      );
      return;
    }
    if (_evidenceBytes == null || _evidenceBytes!.isEmpty) {
      setState(
        () => _errorText = 'Adjunta un archivo de evidencia antes de enviar.',
      );
      return;
    }

    final sanctionId = widget.sanctionId?.trim() ?? '';
    if (sanctionId.isEmpty) {
      setState(
        () => _errorText = 'No se encontró el ID de la sanción activa.',
      );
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
      fileName: _evidenceFileName ?? 'evidencia',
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
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _Palette.navy,
                      ),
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

  Widget _buildEvidenceUploader() {
    final hasFile = _evidenceFileName != null && _evidenceBytes != null;
    final disabled = _isSubmitting || _isPickingFile;

    if (hasFile) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _Palette.bgLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Palette.emerald.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.insert_drive_file_outlined,
              color: _Palette.emerald,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _evidenceFileName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _Palette.navy,
                    ),
                  ),
                  Text(
                    _formatSize(_evidenceBytes!.length),
                    style: TextStyle(
                      fontSize: 12,
                      color: _Palette.navyA(0.65),
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: disabled ? null : _pickEvidence,
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text(
                'Cambiar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(foregroundColor: _Palette.navy),
            ),
            IconButton(
              tooltip: 'Quitar archivo',
              onPressed: _isSubmitting ? null : _clearEvidence,
              icon: const Icon(
                Icons.close_rounded,
                color: _Palette.dangerText,
                size: 20,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 50,
      child: OutlinedButton.icon(
        onPressed: disabled ? null : _pickEvidence,
        style: OutlinedButton.styleFrom(
          foregroundColor: _Palette.navy,
          backgroundColor: _Palette.bgLight,
          side: BorderSide(color: _Palette.navyA(0.18)),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: Icon(
          _isPickingFile
              ? Icons.hourglass_top_rounded
              : Icons.upload_file_rounded,
          size: 20,
          color: _Palette.emerald,
        ),
        label: Text(
          _isPickingFile
              ? 'Abriendo selector de archivos...'
              : 'Subir archivo de evidencia',
          style: const TextStyle(fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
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
        const Text(
          'Evidencia (cualquier archivo, hasta 10 MiB)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: _Palette.navy,
          ),
        ),
        const SizedBox(height: 8),
        _buildEvidenceUploader(),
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