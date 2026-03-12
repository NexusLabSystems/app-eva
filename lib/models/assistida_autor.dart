// lib/models/assistida_autor.dart
class AssistidaAutor {
  final String? id;
  final String idAssistida;
  final String idAutor;
  final String? tipoVinculo;
  final DateTime dataRegistroVinculo;
  final String? observacaoVinculo;

  AssistidaAutor({
    this.id,
    required this.idAssistida,
    required this.idAutor,
    this.tipoVinculo,
    required this.dataRegistroVinculo,
    this.observacaoVinculo,
  });

  Map<String, dynamic> toMap() {
    return {
      'idAssistida': idAssistida,
      'idAutor': idAutor,
      'tipoVinculo': tipoVinculo,
      'dataRegistroVinculo': dataRegistroVinculo.millisecondsSinceEpoch,
      'observacaoVinculo': observacaoVinculo,
    };
  }

  factory AssistidaAutor.fromMap(String id, Map<String, dynamic> map) {
    return AssistidaAutor(
      id: id,
      idAssistida: map['idAssistida'],
      idAutor: map['idAutor'],
      tipoVinculo: map['tipoVinculo'],
      dataRegistroVinculo: DateTime.fromMillisecondsSinceEpoch(
        map['dataRegistroVinculo'],
      ),
      observacaoVinculo: map['observacaoVinculo'],
    );
  }
}
