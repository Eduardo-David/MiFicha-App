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

  static TicketHistoryItem _toHistoryItem(Map<String, dynamic> raw) {
    final doctorName =
        (raw['doctor_name'] ?? 'Médico asignado').toString().trim();
    final serviceName =
        (raw['service_name'] ?? raw['specialty'] ?? doctorName).toString().trim();

    return TicketHistoryItem(
      specialty: serviceName.isEmpty ? 'Consulta Médica' : serviceName,
      date: _parseDate(raw),
      doctor: doctorName.isEmpty ? 'Médico asignado' : doctorName,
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