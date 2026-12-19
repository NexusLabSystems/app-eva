import 'package:cloud_firestore/cloud_firestore.dart';

/// Ponto único de acesso ao Firestore.
///
/// Em produção devolve `FirebaseFirestore.instance`. Os testes de imagem das
/// telas trocam por um banco falso em memória via [substituto].
class AppFirestore {
  AppFirestore._();

  static FirebaseFirestore? substituto;

  static FirebaseFirestore get instance =>
      substituto ?? FirebaseFirestore.instance;
}
