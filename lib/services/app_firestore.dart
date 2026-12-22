import 'package:cloud_firestore/cloud_firestore.dart';

/// Ponto único de acesso ao Firestore.
///
/// Em produção devolve `FirebaseFirestore.instance`. Os testes de imagem das
/// telas trocam por um banco falso em memória via [substituto].
class AppFirestore {
  AppFirestore._();

  /// Limite posto em toda consulta de lista ou contagem de assistidas, autores
  /// e visitas. É folgado de propósito: serve para as regras do Firestore
  /// reconhecerem este app. O app antigo consulta sem limite e é recusado;
  /// uma consulta nova sem `.limit()` também seria.
  ///
  /// Não aumentar: com 20.000 o Firestore recusa a consulta
  /// (invalid-argument). O painel web usa 9.000 em produção.
  static const limiteConsulta = 9000;

  static FirebaseFirestore? substituto;

  static FirebaseFirestore get instance =>
      substituto ?? FirebaseFirestore.instance;
}
