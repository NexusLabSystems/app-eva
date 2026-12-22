import 'tipo_visita.dart';

class Visita {
  final TipoVisita tipo;
  final String? id;
  final String idAssistida;
  final String? idAutor; // opcional
  final DateTime dataHora;
  final String? guarnicao;
  final String? policialResponsavel;
  final String? situacaoEncontrada; // ex.: Sem alterações, Descumprimento etc.
  final bool houveDescumprimento;
  final String? detalhesDescumprimento;
  final String? observacoesGerais;
  final double? latitude;
  final double? longitude;


  Visita({
    this.id,
    this.tipo = TipoVisita.presencial,
    required this.idAssistida,
    this.idAutor,
    required this.dataHora,
    this.guarnicao,
    this.policialResponsavel,
    this.situacaoEncontrada,
    required this.houveDescumprimento,
    this.detalhesDescumprimento,
    this.observacoesGerais,
    this.latitude,
    this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'tipoVisita': tipo.valor,
      'idAssistida': idAssistida,
      'idAutor': idAutor,
      'dataHora': dataHora.millisecondsSinceEpoch,
      'guarnicao': guarnicao,
      'policialResponsavel': policialResponsavel,
      'situacaoEncontrada': situacaoEncontrada,
      'houveDescumprimento': houveDescumprimento,
      'detalhesDescumprimento': detalhesDescumprimento,
      'observacoesGerais': observacoesGerais,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Visita.fromMap(String id, Map<String, dynamic> map) {
    return Visita(
      id: id,
      tipo: TipoVisita.doValor(map['tipoVisita']),
      idAssistida: map['idAssistida'],
      idAutor: map['idAutor'],
      dataHora: DateTime.fromMillisecondsSinceEpoch(map['dataHora']),
      guarnicao: map['guarnicao'],
      policialResponsavel: map['policialResponsavel'],
      situacaoEncontrada: map['situacaoEncontrada'],
      houveDescumprimento: map['houveDescumprimento'] ?? false,
      detalhesDescumprimento: map['detalhesDescumprimento'],
      observacoesGerais: map['observacoesGerais'],
      latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}
