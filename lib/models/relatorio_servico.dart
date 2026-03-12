import 'package:cloud_firestore/cloud_firestore.dart';

class RelatorioServico {
  final String id; // YYYY-MM-DD|PMP_ALFA (ex.)
  final int criadoEm; // epoch ms
  final int atualizadoEm; // epoch ms

  final int dataServico; // epoch ms (00:00 do dia)
  final String dataDia; // YYYY-MM-DD

  final String guarnicao; // PMP Alfa, PMP Bravo...
  final String guarnicaoKey; // PMP_ALFA, PMP_BRAVO...

  final String prefixoViatura;
  final String placaViatura;
  final int kmInicial;
  final String comandanteGuarnicao;

  final List<String> acoes; // multi-seleção (strings)

  final String? observacoes; // opcional

  RelatorioServico({
    required this.id,
    required this.criadoEm,
    required this.atualizadoEm,
    required this.dataServico,
    required this.dataDia,
    required this.guarnicao,
    required this.guarnicaoKey,
    required this.prefixoViatura,
    required this.placaViatura,
    required this.kmInicial,
    required this.comandanteGuarnicao,
    required this.acoes,
    this.observacoes,
  });

  Map<String, dynamic> toMap() {
    return {
      'criadoEm': criadoEm,
      'atualizadoEm': atualizadoEm,
      'dataServico': dataServico,
      'dataDia': dataDia,
      'guarnicao': guarnicao,
      'guarnicaoKey': guarnicaoKey,
      'prefixoViatura': prefixoViatura,
      'placaViatura': placaViatura,
      'kmInicial': kmInicial,
      'comandanteGuarnicao': comandanteGuarnicao,
      'acoes': acoes,
      'observacoes': observacoes,
    };
  }

  factory RelatorioServico.fromMap(String id, Map<String, dynamic> map) {
    return RelatorioServico(
      id: id,
      criadoEm: _asEpoch(map['criadoEm']),
      atualizadoEm: _asEpoch(map['atualizadoEm']),
      dataServico: _asEpoch(map['dataServico']),
      dataDia: (map['dataDia'] ?? '').toString(),
      guarnicao: (map['guarnicao'] ?? '').toString(),
      guarnicaoKey: (map['guarnicaoKey'] ?? '').toString(),
      prefixoViatura: (map['prefixoViatura'] ?? '').toString(),
      placaViatura: (map['placaViatura'] ?? '').toString(),
      kmInicial: _asInt(map['kmInicial']) ?? 0,
      comandanteGuarnicao: (map['comandanteGuarnicao'] ?? '').toString(),
      acoes: (map['acoes'] is List)
          ? List<String>.from(map['acoes'])
          : <String>[],
      observacoes: _asNullableString(map['observacoes']),
    );
  }

  static DateTime normalizeDate(DateTime d) => DateTime(d.year, d.month, d.day);

  static String formatDia(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String normalizeGuarnicaoKey(String guarnicao) {
    // "PMP Alfa" -> "PMP_ALFA"
    final v = guarnicao.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '_');
    return v;
  }

  static int _asEpoch(dynamic v) {
    if (v is int) return v;
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  static int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is String) return int.tryParse(v);
    if (v is double) return v.toInt();
    return null;
  }

  static String? _asNullableString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}
