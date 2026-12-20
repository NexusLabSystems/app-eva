import 'coordenada.dart';

class Assistida {
  final String? id; // ID do documento no Firestore

  // Dados pessoais
  final String nomeCompleto;
  final String? nomeSocial;
  final DateTime? dataNascimento;
  final int? idade;
  final String? cpf;
  final String? rg;

  // Contatos
  final String? telefonePrincipal;
  final String? telefoneWhatsapp;
  final String? telefoneAlternativo;
  final String? contatoReferenciaNome;
  final String? contatoReferenciaTelefone;

  // Foto / GPS
  final String? fotoUrl;
  final double? latitude;
  final double? longitude;

  /// Tem latitude/longitude válidas (dentro do Brasil).
  bool get temLocalizacao => coordenadaValida(latitude, longitude);

  // Endereço
  final String? logradouro;
  final String? numero;
  final String? complemento;
  final String? bairro;
  final String? cidade;
  final String? guarnicaoPmp;
  final String? uf;
  final String? cep;
  final String? pontoReferencia;

  // Medida protetiva
  final String? numeroProcesso;
  final String? varaComarca;
  final DateTime? dataConcessaoMedida;
  final DateTime? dataValidadeMedida;
  final String? situacaoMedida;
  final String? tipoMedidaPrincipal;
  final String? outrosDetalhesMedida;

  // Risco
  final String? grauRisco;
  final DateTime? dataAvaliacaoRisco;
  final String? responsavelAvaliacao;
  final String? observacoesGerais;

  // Campos sociais / fiscalização
  final String? localFiscalizacao;
  final String? melhorTurnoFiscalizacao;
  final String? estadoCivil;

  final bool? possuiFilhos;
  final String? quantidadeFilhos;
  final String? faixaEtariaFilhos;

  final bool? possuiFilhosComAgressor;
  final String? quantidadeFilhosComAgressor;

  final String? profissao;
  final String? localTrabalho;

  final String? principalResponsavelSustento;

  final String? beneficioGoverno;
  final bool? possuiNis;
  final String? numeroNis;

  // ✅ MÚLTIPLA SELEÇÃO
  final List<String> tiposViolenciaSofrida; // NOVO (lista)
  final String? localAgressao;

  // Status de acompanhamento
  final bool ativa; // true = em acompanhamento
  final DateTime? dataInativacao;
  final String? motivoInativacao;
  final String? observacaoInativacao;
  final String? inativadaPor;

  Assistida({
    this.id,
    required this.nomeCompleto,
    this.nomeSocial,
    this.dataNascimento,
    this.idade,
    this.cpf,
    this.rg,
    this.telefonePrincipal,
    this.telefoneWhatsapp,
    this.telefoneAlternativo,
    this.contatoReferenciaNome,
    this.contatoReferenciaTelefone,
    this.logradouro,
    this.numero,
    this.complemento,
    this.bairro,
    this.cidade,
    this.guarnicaoPmp,
    this.uf,
    this.cep,
    this.pontoReferencia,
    this.numeroProcesso,
    this.varaComarca,
    this.dataConcessaoMedida,
    this.dataValidadeMedida,
    this.situacaoMedida,
    this.tipoMedidaPrincipal,
    this.outrosDetalhesMedida,
    this.grauRisco,
    this.dataAvaliacaoRisco,
    this.responsavelAvaliacao,
    this.observacoesGerais,
    this.fotoUrl,
    this.latitude,
    this.longitude,
    this.localFiscalizacao,
    this.melhorTurnoFiscalizacao,
    this.estadoCivil,
    this.possuiFilhos,
    this.quantidadeFilhos,
    this.faixaEtariaFilhos,
    this.possuiFilhosComAgressor,
    this.quantidadeFilhosComAgressor,
    this.profissao,
    this.localTrabalho,
    this.principalResponsavelSustento,
    this.beneficioGoverno,
    this.possuiNis,
    this.numeroNis,

    // Status de acompanhamento
    this.ativa = true,
    this.dataInativacao,
    this.motivoInativacao,
    this.observacaoInativacao,
    this.inativadaPor,

    List<String>? tiposViolenciaSofrida,
    this.localAgressao,
  }) : tiposViolenciaSofrida = tiposViolenciaSofrida ?? const [];

  Map<String, dynamic> toMap() {
    return {
      'nomeCompleto': nomeCompleto,
      'nomeSocial': nomeSocial,
      'dataNascimento': dataNascimento?.millisecondsSinceEpoch,
      'idade': idade,
      'cpf': cpf,
      'rg': rg,

      'telefonePrincipal': telefonePrincipal,
      'telefoneWhatsapp': telefoneWhatsapp,
      'telefoneAlternativo': telefoneAlternativo,
      'contatoReferenciaNome': contatoReferenciaNome,
      'contatoReferenciaTelefone': contatoReferenciaTelefone,

      'logradouro': logradouro,
      'numero': numero,
      'complemento': complemento,
      'bairro': bairro,
      'cidade': cidade,
      'guarnicaoPmp': guarnicaoPmp,
      'uf': uf,
      'cep': cep,
      'pontoReferencia': pontoReferencia,

      'numeroProcesso': numeroProcesso,
      'varaComarca': varaComarca,
      'dataConcessaoMedida': dataConcessaoMedida?.millisecondsSinceEpoch,
      'dataValidadeMedida': dataValidadeMedida?.millisecondsSinceEpoch,
      'situacaoMedida': situacaoMedida,
      'tipoMedidaPrincipal': tipoMedidaPrincipal,
      'outrosDetalhesMedida': outrosDetalhesMedida,

      'grauRisco': grauRisco,
      'dataAvaliacaoRisco': dataAvaliacaoRisco?.millisecondsSinceEpoch,
      'responsavelAvaliacao': responsavelAvaliacao,
      'observacoesGerais': observacoesGerais,

      'fotoUrl': fotoUrl,
      'latitude': latitude,
      'longitude': longitude,

      'localFiscalizacao': localFiscalizacao,
      'melhorTurnoFiscalizacao': melhorTurnoFiscalizacao,
      'estadoCivil': estadoCivil,

      'possuiFilhos': possuiFilhos,
      'quantidadeFilhos': quantidadeFilhos,
      'faixaEtariaFilhos': faixaEtariaFilhos,

      'possuiFilhosComAgressor': possuiFilhosComAgressor,
      'quantidadeFilhosComAgressor': quantidadeFilhosComAgressor,

      'profissao': profissao,
      'localTrabalho': localTrabalho,
      'principalResponsavelSustento': principalResponsavelSustento,

      'beneficioGoverno': beneficioGoverno,
      'possuiNis': possuiNis,
      'numeroNis': numeroNis,

      // Status de acompanhamento
      'ativa': ativa,
      'dataInativacao': dataInativacao?.millisecondsSinceEpoch,
      'motivoInativacao': motivoInativacao,
      'observacaoInativacao': observacaoInativacao,
      'inativadaPor': inativadaPor,

      // ✅ salva lista
      'tiposViolenciaSofrida': tiposViolenciaSofrida,
      'localAgressao': localAgressao,
    };
  }

  // Helpers tolerantes
  static String? _asString(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }

  static int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString().replaceAll(',', '.'));
  }

  static bool? _asBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().trim().toLowerCase();
    if (s == 'true' || s == 'sim' || s == 's' || s == '1') return true;
    if (s == 'false' || s == 'não' || s == 'nao' || s == 'n' || s == '0')
      return false;
    return null;
  }

  // ✅ aceita tanto lista nova quanto string antiga (migração)
  static List<String> _asStringList(dynamic v) {
    if (v == null) return [];
    if (v is List) {
      return v
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }
    final s = v.toString().trim();
    if (s.isEmpty) return [];
    return [s]; // compat com dados antigos: "tipoViolenciaSofrida": "Física"
  }

  factory Assistida.fromMap(String id, Map<String, dynamic> map) {
    return Assistida(
      id: id,
      nomeCompleto: _asString(map['nomeCompleto']) ?? '',
      nomeSocial: _asString(map['nomeSocial']),
      dataNascimento: map['dataNascimento'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              _asInt(map['dataNascimento']) ?? 0,
            )
          : null,

      idade: _asInt(map['idade']),
      cpf: _asString(map['cpf']),
      rg: _asString(map['rg']),

      telefonePrincipal: _asString(map['telefonePrincipal']),
      telefoneWhatsapp: _asString(map['telefoneWhatsapp']),
      telefoneAlternativo: _asString(map['telefoneAlternativo']),
      contatoReferenciaNome: _asString(map['contatoReferenciaNome']),
      contatoReferenciaTelefone: _asString(map['contatoReferenciaTelefone']),

      logradouro: _asString(map['logradouro']),
      numero: _asString(map['numero']),
      complemento: _asString(map['complemento']),
      bairro: _asString(map['bairro']),
      cidade: _asString(map['cidade']),
      guarnicaoPmp: _asString(map['guarnicaoPmp']),
      uf: _asString(map['uf']),
      cep: _asString(map['cep']),
      pontoReferencia: _asString(map['pontoReferencia']),

      numeroProcesso: _asString(map['numeroProcesso']),
      varaComarca: _asString(map['varaComarca']),
      dataConcessaoMedida: map['dataConcessaoMedida'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              _asInt(map['dataConcessaoMedida']) ?? 0,
            )
          : null,
      dataValidadeMedida: map['dataValidadeMedida'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              _asInt(map['dataValidadeMedida']) ?? 0,
            )
          : null,
      situacaoMedida: _asString(map['situacaoMedida']),
      tipoMedidaPrincipal: _asString(map['tipoMedidaPrincipal']),
      outrosDetalhesMedida: _asString(map['outrosDetalhesMedida']),

      grauRisco: _asString(map['grauRisco']),
      dataAvaliacaoRisco: map['dataAvaliacaoRisco'] != null
          ? DateTime.fromMillisecondsSinceEpoch(
              _asInt(map['dataAvaliacaoRisco']) ?? 0,
            )
          : null,
      responsavelAvaliacao: _asString(map['responsavelAvaliacao']),
      observacoesGerais: _asString(map['observacoesGerais']),

      fotoUrl: _asString(map['fotoUrl']),
      latitude: _asDouble(map['latitude']),
      longitude: _asDouble(map['longitude']),

      localFiscalizacao: _asString(map['localFiscalizacao']),
      melhorTurnoFiscalizacao: _asString(map['melhorTurnoFiscalizacao']),
      estadoCivil: _asString(map['estadoCivil']),

      possuiFilhos: _asBool(map['possuiFilhos']),
      quantidadeFilhos: _asString(map['quantidadeFilhos']),
      faixaEtariaFilhos: _asString(map['faixaEtariaFilhos']),

      possuiFilhosComAgressor: _asBool(map['possuiFilhosComAgressor']),
      quantidadeFilhosComAgressor: _asString(
        map['quantidadeFilhosComAgressor'],
      ),

      profissao: _asString(map['profissao']),
      localTrabalho: _asString(map['localTrabalho']),
      principalResponsavelSustento: _asString(
        map['principalResponsavelSustento'],
      ),

      beneficioGoverno: _asString(map['beneficioGoverno']),
      possuiNis: _asBool(map['possuiNis']),
      numeroNis: _asString(map['numeroNis']),

      // Status de acompanhamento
      ativa: _asBool(map['ativa']) ?? true,
      dataInativacao: map['dataInativacao'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dataInativacao'])
          : null,
      motivoInativacao: _asString(map['motivoInativacao']),
      observacaoInativacao: _asString(map['observacaoInativacao']),
      inativadaPor: _asString(map['inativadaPor']),

      // ✅ lê lista nova; se existir campo antigo 'tipoViolenciaSofrida', também funciona
      tiposViolenciaSofrida: _asStringList(
        map['tiposViolenciaSofrida'] ?? map['tipoViolenciaSofrida'],
      ),
      localAgressao: _asString(map['localAgressao']),
    );
  }
}
