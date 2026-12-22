import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

/// Dados fictícios para as imagens das telas. Nenhum dado real.
const bairros = ['Centro', 'Jardim', 'Vila Nova', 'São José', 'Industrial'];
const riscos = ['alto', 'médio', 'baixo', 'médio', 'alto', 'baixo'];

Future<void> semear(FakeFirebaseFirestore db) async {
  final hoje = DateTime.now();
  final dia0 = DateTime(hoje.year, hoje.month, hoje.day);
  String two(int x) => x.toString().padLeft(2, '0');
  final dataDia = '${dia0.year}-${two(dia0.month)}-${two(dia0.day)}';

  for (var i = 1; i <= 30; i++) {
    await db.collection('assistidas').doc('a$i').set({
      'nomeCompleto': 'Assistida $i',
      'logradouro': 'Rua Exemplo',
      'numero': '${i * 10}',
      'bairro': bairros[i % bairros.length],
      'cidade': 'Cidade',
      'uf': 'UF',
      'guarnicaoPmp': 'PMP Alfa',
      'telefonePrincipal': '(00) 00000-0000',
      'numeroProcesso': '[nº do processo]',
      'varaComarca': 'Vara de Violência Doméstica',
      'tipoMedidaPrincipal': 'Afastamento do lar',
      'situacaoMedida': 'Vigente',
      'dataConcessaoMedida': dia0
          .subtract(const Duration(days: 120))
          .millisecondsSinceEpoch,
      'dataValidadeMedida': dia0
          .add(Duration(days: 20 + i * 3))
          .millisecondsSinceEpoch,
      'grauRisco': riscos[i % riscos.length],
      'ativa': true,
      'latitude': -3.0 - i / 1000,
      'longitude': -60.0 - i / 1000,
      'tiposViolenciaSofrida': ['Psicológica'],
    });
  }
  for (var i = 1; i <= 24; i++) {
    await db.collection('autores').doc('r$i').set({
      'nomeCompleto': 'Autor $i',
      'vinculoPadrao': i.isEven ? 'Ex-cônjuge' : 'Ex-companheiro',
      'bairro': bairros[i % bairros.length],
      'cidade': 'Cidade',
      'uf': 'UF',
      'situacao': ['Solto', 'Monitorado', 'Preso'][i % 3],
      'possuiArmaFogo': i % 5 == 0 ? 'Sim' : 'Não',
      'flagDescumprimentoMedida': i % 4 == 0,
      'qtdDescumprimentos': i % 4 == 0 ? 2 : 0,
      'profissao': 'Profissão',
      'telefone': '(00) 00000-0000',
      'dataNascimento': DateTime(1985, 3, i).millisecondsSinceEpoch,
      'historicoViolencia': 'Texto de exemplo.',
    });
  }
  // agenda de hoje (PMP Alfa)
  for (var i = 1; i <= 6; i++) {
    await db.collection('agendas_planejadas').add({
      'guarnicao': 'PMP Alfa',
      'data': dia0.millisecondsSinceEpoch,
      'dataDia': dataDia,
      'chaveDiaGuarnicao': '$dataDia|PMP Alfa',
      'idAssistida': 'a$i',
      'ordem': i,
      'observacoes': null,
      if (i == 3) 'tipoVisita': 'Contato Telefônico',
      if (i == 4) 'tipoVisita': 'Rondas',
    });
  }
  // visitas
  final situacoes = [
    'Sem alterações',
    'Assistida não encontrada',
    'Sem alterações',
    'Descumprimento',
  ];
  for (var i = 0; i < 40; i++) {
    final quando = hoje.subtract(Duration(hours: i * 9 + 1));
    final desc = i % 13 == 3;
    await db.collection('visitas').add({
      'idAssistida': 'a${(i % 30) + 1}',
      'dataHora': quando.millisecondsSinceEpoch,
      'guarnicao': 'PMP Alfa',
      'policialResponsavel': 'Sd Exemplo',
      'situacaoEncontrada': desc ? 'Descumprimento' : situacoes[i % 3],
      'houveDescumprimento': desc,
      'observacoesGerais': 'Observação de exemplo.',
    });
  }
  await db.collection('assistidas_autores').add({
    'idAssistida': 'a3',
    'idAutor': 'r3',
    'tipoVinculo': 'Ex-cônjuge',
    'dataRegistroVinculo': dia0
        .subtract(const Duration(days: 90))
        .millisecondsSinceEpoch,
  });
  // visitas já feitas hoje para 2 itens da agenda
  for (final id in ['a1', 'a2']) {
    await db.collection('visitas').add({
      'idAssistida': id,
      'dataHora': dia0.add(const Duration(hours: 9)).millisecondsSinceEpoch,
      'guarnicao': 'PMP Alfa',
      'situacaoEncontrada': 'Sem alterações',
      'houveDescumprimento': false,
    });
  }
  // relatórios de serviço de hoje (Alfa e Charlie)
  for (final (g, k, cmt) in [
    ('PMP Alfa', 'PMP_ALFA', 'Sgt Exemplo'),
    ('PMP Charlie', 'PMP_CHARLIE', 'Cb Exemplo'),
  ]) {
    final ms = dia0.add(const Duration(hours: 18, minutes: 40));
    await db.collection('relatorios_servico').doc('$dataDia|$k').set({
      'criadoEm': ms.millisecondsSinceEpoch,
      'atualizadoEm': ms.millisecondsSinceEpoch,
      'dataServico': dia0.millisecondsSinceEpoch,
      'dataDia': dataDia,
      'guarnicao': g,
      'guarnicaoKey': k,
      'comandanteGuarnicao': cmt,
      'prefixoViatura': 'VTR 0000',
      'placaViatura': 'AAA0A00',
      'kmInicial': 12000,
      'kmFinal': 12086,
      'efetivo': 'Sgt Exemplo, Cb Exemplo, Sd Exemplo',
      'observacoesGerais': 'Serviço transcorreu sem alterações relevantes.',
      'pendenciasProximoServico': 'Retornar à Assistida 4 (não encontrada).',
      'problemasOperacionais': null,
      'resumoAuto': {
        'visitasTotal': k == 'PMP_ALFA' ? 6 : 4,
        'assistidasUnicas': 5,
        'descumprimentos': k == 'PMP_ALFA' ? 1 : 0,
        'agendaPlanejada': 6,
        'agendaRealizada': k == 'PMP_ALFA' ? 5 : 4,
        'agendaNaoRealizada': 1,
      },
      'resumoConfere': true,
      'acoes': [
        {'tipo': 'RONDAS', 'quantidade': 3, 'detalhe': null},
        {
          'tipo': 'PALESTRA',
          'quantidade': 1,
          'detalhe': 'Escola do bairro Centro',
        },
      ],
      'eventos': [
        {
          'tipo': 'APOIO AO COPOM',
          'inicio': dia0.add(const Duration(hours: 14)).millisecondsSinceEpoch,
          'fim': dia0
              .add(const Duration(hours: 15, minutes: 10))
              .millisecondsSinceEpoch,
          'descricao': 'Apoio em ocorrência no bairro Industrial.',
        },
      ],
    });
  }
  // usuários (fictícios)
  final usuarios = [
    ('u1', 'Admin Exemplo', 'admin', true, 2),
    ('u2', 'Sgt Exemplo', 'gestor', true, 2),
    ('u3', 'Cb Alfa', 'guarnicao', true, 2),
    ('u4', 'Sd Bravo', 'guarnicao', true, 1),
    ('u5', 'Sd Charlie', 'guarnicao', false, 2),
    ('u6', 'Cb Delta', 'guarnicao', true, 1),
  ];
  for (final (uid, nome, role, ativo, versao) in usuarios) {
    await db.collection('users').doc(uid).set({
      'nomeGuerra': nome,
      'numeroOrdem': '000.000-$uid',
      'email': '$uid@exemplo.com',
      'role': role,
      'ativo': ativo,
      'versaoApp': versao,
    });
  }
}
