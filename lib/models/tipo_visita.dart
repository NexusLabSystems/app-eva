import 'package:flutter/material.dart';

/// Tipo do registro. [valor] é o texto gravado em `tipoVisita`, igual ao que
/// o painel web usa na agenda planejada.
enum TipoVisita {
  presencial('Visita Presencial', 'Visita', Icons.home_outlined, [
    'Assistida localizada - situação normal',
    'Assistida localizada - sinais de vulnerabilidade',
    'Assistida não localizada - residência fechada',
    'Assistida não localizada - mudou-se',
    'Autor presente - cumprindo medida',
    'Autor presente - descumprimento de medida',
    'Situação de risco iminente',
  ]),
  // O tipo vem no começo do texto para aparecer também onde só a situação
  // é mostrada (painel web e versões antigas do app).
  telefone('Contato Telefônico', 'Telefone', Icons.phone_outlined, [
    'Contato telefônico - assistida sem alterações',
    'Contato telefônico - sinais de vulnerabilidade',
    'Contato telefônico - relatou descumprimento de medida',
    'Contato telefônico - não atendeu',
    'Contato telefônico - número errado ou desligado',
    'Contato telefônico - situação de risco iminente',
  ]),
  ronda('Rondas', 'Ronda', Icons.local_police_outlined, [
    'Ronda - sem alterações',
    'Ronda - autor visto nas proximidades',
    'Ronda - descumprimento de medida',
    'Ronda - situação de risco iminente',
  ]);

  const TipoVisita(this.valor, this.rotulo, this.icone, this.situacoes);

  final String valor;
  final String rotulo;
  final IconData icone;
  final List<String> situacoes;

  /// Registros antigos não têm o campo: são visitas presenciais.
  static TipoVisita doValor(Object? valor) => TipoVisita.values.firstWhere(
    (t) => t.valor == valor,
    orElse: () => TipoVisita.presencial,
  );
}
