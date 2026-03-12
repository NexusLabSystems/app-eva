class Autor {
  final String? id;
  final String nomeCompleto;
  final String? alcunha;
  final DateTime? dataNascimento;
  final String? profissao;
  final String? cpf;
  final String? rg;
  final String? telefone;
  final String? telefoneWhatsapp;

  final String? logradouro;
  final String? numero;
  final String? bairro;
  final String? cidade;
  final String? uf;

  final String? vinculoPadrao; // Cônjuge, Ex-cônjuge, Namorado etc.
  final String? situacao; // Solto, Preso, Monitorado...
  final String? possuiArmaFogo; // "Sim", "Não", "Desconhecido"
  final String? historicoViolencia;
  final bool? flagDescumprimentoMedida;
  final int? qtdDescumprimentos;
  final String? observacoesAutor;
  final String? fotoUrl;

  Autor({
    this.id,
    required this.nomeCompleto,
    this.alcunha,
    this.dataNascimento,
    this.profissao,
    this.cpf,
    this.rg,
    this.telefone,
    this.telefoneWhatsapp,
    this.logradouro,
    this.numero,
    this.bairro,
    this.cidade,
    this.uf,
    this.vinculoPadrao,
    this.situacao,
    this.possuiArmaFogo,
    this.historicoViolencia,
    this.flagDescumprimentoMedida,
    this.qtdDescumprimentos,
    this.observacoesAutor,
    this.fotoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'nomeCompleto': nomeCompleto,
      'alcunha': alcunha,
      'dataNascimento': dataNascimento?.millisecondsSinceEpoch,
      'profissao': profissao,
      'cpf': cpf,
      'rg': rg,
      'telefone': telefone,
      'telefoneWhatsapp': telefoneWhatsapp,
      'logradouro': logradouro,
      'numero': numero,
      'bairro': bairro,
      'cidade': cidade,
      'uf': uf,
      'vinculoPadrao': vinculoPadrao,
      'situacao': situacao,
      'possuiArmaFogo': possuiArmaFogo,
      'historicoViolencia': historicoViolencia,
      'flagDescumprimentoMedida': flagDescumprimentoMedida,
      'qtdDescumprimentos': qtdDescumprimentos,
      'observacoesAutor': observacoesAutor,
      'fotoUrl': fotoUrl,
    };
  }

  factory Autor.fromMap(String id, Map<String, dynamic> map) {
    return Autor(
      id: id,
      nomeCompleto: map['nomeCompleto'] ?? '',
      alcunha: map['alcunha'],
      dataNascimento: map['dataNascimento'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dataNascimento'])
          : null,
      profissao: map['profissao'],
      cpf: map['cpf'],
      rg: map['rg'],
      telefone: map['telefone'],
      telefoneWhatsapp: map['telefoneWhatsapp'],
      logradouro: map['logradouro'],
      numero: map['numero'],
      bairro: map['bairro'],
      cidade: map['cidade'],
      uf: map['uf'],
      vinculoPadrao: map['vinculoPadrao'],
      situacao: map['situacao'],
      possuiArmaFogo: map['possuiArmaFogo'],
      historicoViolencia: map['historicoViolencia'],
      flagDescumprimentoMedida: map['flagDescumprimentoMedida'],
      qtdDescumprimentos: map['qtdDescumprimentos'],
      observacoesAutor: map['observacoesAutor'],
      fotoUrl: map['fotoUrl'],
    );
  }
}
