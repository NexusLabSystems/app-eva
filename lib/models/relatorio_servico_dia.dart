import 'package:cloud_firestore/cloud_firestore.dart';

class RelatorioServicoDia {
  final String id; // YYYY-MM-DD|PMP_ALFA
  final int criadoEm; // epoch ms
  final int atualizadoEm; // epoch ms

  final int dataServico; // epoch ms (00:00)
  final String dataDia; // YYYY-MM-DD

  final String guarnicao; // PMP Alfa/Bravo...
  final String guarnicaoKey; // PMP_ALFA...

  final String comandanteGuarnicao;
  final String prefixoViatura;
  final String placaViatura;

  final int? kmInicial;
  final int? kmFinal;
  final String? efetivo; // opcional (texto curto)
  final String? observacoesGerais;
  final String? pendenciasProximoServico;
  final String? problemasOperacionais;

  final ResumoAuto? resumoAuto; // calculado na tela
  final bool? resumoConfere; // validação da GU
  final String? justificativaDivergencia;

  final List<AcaoServico> acoes; // checklist + qty + detalhe
  final List<EventoServico> eventos; // exceções

  RelatorioServicoDia({
    required this.id,
    required this.criadoEm,
    required this.atualizadoEm,
    required this.dataServico,
    required this.dataDia,
    required this.guarnicao,
    required this.guarnicaoKey,
    required this.comandanteGuarnicao,
    required this.prefixoViatura,
    required this.placaViatura,
    this.kmInicial,
    this.kmFinal,
    this.efetivo,
    this.observacoesGerais,
    this.pendenciasProximoServico,
    this.problemasOperacionais,
    this.resumoAuto,
    this.resumoConfere,
    this.justificativaDivergencia,
    required this.acoes,
    required this.eventos,
  });

  RelatorioServicoDia copyWith({
    String? id,
    int? criadoEm,
    int? atualizadoEm,
    int? dataServico,
    String? dataDia,
    String? guarnicao,
    String? guarnicaoKey,
    String? comandanteGuarnicao,
    String? prefixoViatura,
    String? placaViatura,
    int? kmInicial,
    int? kmFinal,
    String? efetivo,
    String? observacoesGerais,
    String? pendenciasProximoServico,
    String? problemasOperacionais,
    ResumoAuto? resumoAuto,
    bool? resumoConfere,
    String? justificativaDivergencia,
    List<AcaoServico>? acoes,
    List<EventoServico>? eventos,
  }) {
    return RelatorioServicoDia(
      id: id ?? this.id,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
      dataServico: dataServico ?? this.dataServico,
      dataDia: dataDia ?? this.dataDia,
      guarnicao: guarnicao ?? this.guarnicao,
      guarnicaoKey: guarnicaoKey ?? this.guarnicaoKey,
      comandanteGuarnicao: comandanteGuarnicao ?? this.comandanteGuarnicao,
      prefixoViatura: prefixoViatura ?? this.prefixoViatura,
      placaViatura: placaViatura ?? this.placaViatura,
      kmInicial: kmInicial ?? this.kmInicial,
      kmFinal: kmFinal ?? this.kmFinal,
      efetivo: efetivo ?? this.efetivo,
      observacoesGerais: observacoesGerais ?? this.observacoesGerais,
      pendenciasProximoServico:
          pendenciasProximoServico ?? this.pendenciasProximoServico,
      problemasOperacionais: problemasOperacionais ?? this.problemasOperacionais,
      resumoAuto: resumoAuto ?? this.resumoAuto,
      resumoConfere: resumoConfere ?? this.resumoConfere,
      justificativaDivergencia:
          justificativaDivergencia ?? this.justificativaDivergencia,
      acoes: acoes ?? this.acoes,
      eventos: eventos ?? this.eventos,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'criadoEm': criadoEm,
      'atualizadoEm': atualizadoEm,
      'dataServico': dataServico,
      'dataDia': dataDia,
      'guarnicao': guarnicao,
      'guarnicaoKey': guarnicaoKey,
      'comandanteGuarnicao': comandanteGuarnicao,
      'prefixoViatura': prefixoViatura,
      'placaViatura': placaViatura,
      'kmInicial': kmInicial,
      'kmFinal': kmFinal,
      'efetivo': efetivo,
      'observacoesGerais': observacoesGerais,
      'pendenciasProximoServico': pendenciasProximoServico,
      'problemasOperacionais': problemasOperacionais,
      'resumoAuto': resumoAuto?.toMap(),
      'resumoConfere': resumoConfere,
      'justificativaDivergencia': justificativaDivergencia,
      'acoes': acoes.map((a) => a.toMap()).toList(),
      'eventos': eventos.map((e) => e.toMap()).toList(),
    };
  }

  factory RelatorioServicoDia.fromMap(String id, Map<String, dynamic> map) {
    return RelatorioServicoDia(
      id: id,
      criadoEm: _asEpoch(map['criadoEm']),
      atualizadoEm: _asEpoch(map['atualizadoEm']),
      dataServico: _asEpoch(map['dataServico']),
      dataDia: (map['dataDia'] ?? '').toString(),
      guarnicao: (map['guarnicao'] ?? '').toString(),
      guarnicaoKey: (map['guarnicaoKey'] ?? '').toString(),
      comandanteGuarnicao: (map['comandanteGuarnicao'] ?? '').toString(),
      prefixoViatura: (map['prefixoViatura'] ?? '').toString(),
      placaViatura: (map['placaViatura'] ?? '').toString(),
      kmInicial: _asNullableInt(map['kmInicial']),
      kmFinal: _asNullableInt(map['kmFinal']),
      efetivo: _asNullableString(map['efetivo']),
      observacoesGerais: _asNullableString(map['observacoesGerais']),
      pendenciasProximoServico: _asNullableString(map['pendenciasProximoServico']),
      problemasOperacionais: _asNullableString(map['problemasOperacionais']),
      resumoAuto: map['resumoAuto'] is Map
          ? ResumoAuto.fromMap(Map<String, dynamic>.from(map['resumoAuto']))
          : null,
      resumoConfere: map['resumoConfere'] is bool ? map['resumoConfere'] as bool : null,
      justificativaDivergencia: _asNullableString(map['justificativaDivergencia']),
      acoes: _asListMap(map['acoes'])
          .map((m) => AcaoServico.fromMap(m))
          .toList(),
      eventos: _asListMap(map['eventos'])
          .map((m) => EventoServico.fromMap(m))
          .toList(),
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
    final up = guarnicao.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    if (up == 'ALFA' || up == 'BRAVO' || up == 'CHARLIE' || up == 'DELTA') {
      return 'PMP_$up';
    }
    // PMP ALFA / PMP_ALFA / PMP-ALFA
    var s = up.replaceAll('-', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.startsWith('PMP ')) {
      s = s.replaceFirst('PMP ', 'PMP_');
    }
    s = s.replaceAll(' ', '_');
    return s;
  }

  static String normalizeGuarnicaoKeyFromAny(String? v) {
    if (v == null) return '';
    return normalizeGuarnicaoKey(v);
  }

  static int _asEpoch(dynamic v) {
    if (v is int) return v;
    if (v is Timestamp) return v.millisecondsSinceEpoch;
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  static int? _asNullableInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static String? _asNullableString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static List<Map<String, dynamic>> _asListMap(dynamic v) {
    if (v is List) {
      return v
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }
    return const [];
  }
}

class ResumoAuto {
  final int visitasTotal;
  final int assistidasUnicas;
  final int descumprimentos;

  final int agendaPlanejada;
  final int agendaRealizada;
  final int agendaNaoRealizada;

  ResumoAuto({
    required this.visitasTotal,
    required this.assistidasUnicas,
    required this.descumprimentos,
    required this.agendaPlanejada,
    required this.agendaRealizada,
    required this.agendaNaoRealizada,
  });

  Map<String, dynamic> toMap() {
    return {
      'visitasTotal': visitasTotal,
      'assistidasUnicas': assistidasUnicas,
      'descumprimentos': descumprimentos,
      'agendaPlanejada': agendaPlanejada,
      'agendaRealizada': agendaRealizada,
      'agendaNaoRealizada': agendaNaoRealizada,
    };
  }

  factory ResumoAuto.fromMap(Map<String, dynamic> map) {
    int asInt(dynamic v) {
      if (v is int) return v;
      if (v is double) return v.toInt();
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    return ResumoAuto(
      visitasTotal: asInt(map['visitasTotal']),
      assistidasUnicas: asInt(map['assistidasUnicas']),
      descumprimentos: asInt(map['descumprimentos']),
      agendaPlanejada: asInt(map['agendaPlanejada']),
      agendaRealizada: asInt(map['agendaRealizada']),
      agendaNaoRealizada: asInt(map['agendaNaoRealizada']),
    );
  }
}

class AcaoServico {
  final String tipo; // ex.: RONDAS
  final int? quantidade; // opcional
  final String? detalhe; // opcional

  AcaoServico({required this.tipo, this.quantidade, this.detalhe});

  Map<String, dynamic> toMap() {
    return {
      'tipo': tipo,
      'quantidade': quantidade,
      'detalhe': detalhe,
    };
  }

  factory AcaoServico.fromMap(Map<String, dynamic> map) {
    int? asInt(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is double) return v.toInt();
      if (v is String) return int.tryParse(v);
      return null;
    }

    String? asStr(dynamic v) {
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty ? null : s;
    }

    return AcaoServico(
      tipo: (map['tipo'] ?? '').toString(),
      quantidade: asInt(map['quantidade']),
      detalhe: asStr(map['detalhe']),
    );
  }
}

class EventoServico {
  final String tipo; // APOIO AO COPOM, MANUTENÇÃO VTR...
  final int? inicio; // epoch ms (opcional)
  final int? fim; // epoch ms (opcional)
  final String descricao;

  EventoServico({
    required this.tipo,
    required this.descricao,
    this.inicio,
    this.fim,
  });

  Map<String, dynamic> toMap() {
    return {
      'tipo': tipo,
      'inicio': inicio,
      'fim': fim,
      'descricao': descricao,
    };
  }

  factory EventoServico.fromMap(Map<String, dynamic> map) {
    int? asEpochNullable(dynamic v) {
      if (v == null) return null;
      if (v is int) return v;
      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is String) return int.tryParse(v);
      return null;
    }

    return EventoServico(
      tipo: (map['tipo'] ?? '').toString(),
      descricao: (map['descricao'] ?? '').toString(),
      inicio: asEpochNullable(map['inicio']),
      fim: asEpochNullable(map['fim']),
    );
  }
}
