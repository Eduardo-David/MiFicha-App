import 'package:flutter/material.dart';

import 'history_timeline_section.dart';

class RecentHistorySection extends StatelessWidget {
  const RecentHistorySection({
    super.key,
    required this.rawTokens,
    required this.isActiveEstado,
    required this.sectionHeader,
    this.limit = 10,
  });

  final List<Map<String, dynamic>> rawTokens;
  final bool Function(dynamic estadoRaw) isActiveEstado;
  final Widget sectionHeader;
  final int limit;

  static String _formatStatus(dynamic estadoRaw) {
    final s = (estadoRaw ?? '').toString().trim().toUpperCase();
    if (s == 'ATENDIDO' || s == 'ATENDIDA') return 'Atendido';
    if (s == 'CANCELADA_POR_USUARIO' || s == 'CANCELADA' || s == 'CANCELADO') {
      return 'Cancelado';
    }
    if (s == 'NO_ATENDIDO') return 'No atendido';
    return s.isEmpty ? 'Cerrado' : s;
  }

  static DateTime _parseDate(Map<String, dynamic> raw) {
    final rawDate = (raw['completed_at'] ??
            raw['target_date'] ??
            raw['hora_atencion'] ??
            raw['estimated_time'] ??
            raw['created_at'] ??
            '')
        .toString()
        .trim();
    return DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();
  }

  static String? _firstValidText(List<dynamic> candidates) {
    for (final candidate in candidates) {
      final value = (candidate ?? '').toString().trim();
      if (value.isNotEmpty && value.toLowerCase() != 'null') {
        return value;
      }
    }
    return null;
  }

  static String _resolveSpecialty(Map<String, dynamic> raw, String doctorName) {
    String? resolved = _firstValidText([
      raw['service_name'],
      raw['serviceName'],
      raw['specialty'],
      raw['specialty_name'],
      raw['specialtyName'],
      raw['especialidad'],
    ]);

    if (resolved == null) {
      for (final key in ['service', 'specialty_obj', 'especialidad_obj']) {
        final nested = raw[key];
        if (nested is Map<String, dynamic>) {
          resolved = _firstValidText([
            nested['name'],
            nested['title'],
            nested['service_name'],
            nested['specialty_name'],
          ]);
          if (resolved != null) break;
        }
      }
    }

    if (resolved == null ||
        resolved.toLowerCase() == doctorName.toLowerCase()) {
      return 'Consulta médica';
    }

    return resolved;
  }

  static TicketHistoryItem _toHistoryItem(Map<String, dynamic> raw) {
    final doctorName = _firstValidText([
          raw['doctor_name'],
          raw['doctorName'],
        ]) ??
        'Médico asignado';
    final specialtyName = _resolveSpecialty(raw, doctorName);

    return TicketHistoryItem(
      specialty: specialtyName,
      date: _parseDate(raw),
      doctor: doctorName,
      status: _formatStatus(raw['estado']),
    );
  }

  List<TicketHistoryItem> _buildItems() {
    final closed = rawTokens.where((r) => !isActiveEstado(r['estado'])).toList()
      ..sort((a, b) => _parseDate(b).compareTo(_parseDate(a)));

    return closed.take(limit).map(_toHistoryItem).toList();
  }

  @override
  Widget build(BuildContext context) {
    return HistoryTimelineSection(
      items: _buildItems(),
      sectionHeader: sectionHeader,
    );
  }
}