// lib/models/agenda_planejada.dart

import 'tipo_visita.dart';

class AgendaPlanejada {
  final String? id;
  final String guarnicao;     // PMP Alfa, PMP Bravo, PMP Charlie, PMP Delta
  final DateTime data;        // Dia planejado (somente a data é relevante)
  final String idAssistida;   // Referência à assistida
  final int ordem;            // Usado para ordenar a rota
  final String? observacoes;  // Observações do ponto (opcional)
  final TipoVisita? tipo;     // Definido no painel web; pontos do app não têm

  AgendaPlanejada({
    this.id,
    required this.guarnicao,
    required this.data,
    required this.idAssistida,
    required this.ordem,
    this.observacoes,
    this.tipo,
  });

  Map<String, dynamic> toMap() {
    String two(int x) => x.toString().padLeft(2, '0');
    final dataDia = '${data.year.toString().padLeft(4, '0')}-'
        '${two(data.month)}-${two(data.day)}';

    final chaveDiaGuarnicao = '$dataDia|$guarnicao';

    return {
      'guarnicao': guarnicao,
      'data': DateTime(data.year, data.month, data.day)
          .millisecondsSinceEpoch, // normalizado para 00:00
      'dataDia': dataDia,
      'chaveDiaGuarnicao': chaveDiaGuarnicao,
      'idAssistida': idAssistida,
      'ordem': ordem,
      'observacoes': observacoes,
      if (tipo != null) 'tipoVisita': tipo!.valor,
    };
  }

  factory AgendaPlanejada.fromMap(String id, Map<String, dynamic> map) {
    return AgendaPlanejada(
      id: id,
      guarnicao: map['guarnicao'] ?? '',
      data: map['data'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['data'])
          : DateTime.now(),
      idAssistida: map['idAssistida'] ?? '',
      ordem: map['ordem'] is int ? map['ordem'] as int : 0,
      observacoes: map['observacoes'],
      tipo: map['tipoVisita'] == null
          ? null
          : TipoVisita.doValor(map['tipoVisita']),
    );
  }
}
