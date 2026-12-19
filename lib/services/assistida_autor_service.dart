// lib/services/assistida_autor_service.dart
import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/assistida_autor.dart';

class AssistidaAutorService {
  final CollectionReference<Map<String, dynamic>> _collection =
      AppFirestore.instance.collection('assistidas_autores');

  Future<String> criarVinculo(AssistidaAutor vinculo) async {
    final doc = await _collection.add(vinculo.toMap());
    return doc.id;
  }

  Future<void> atualizarVinculo(AssistidaAutor vinculo) async {
    if (vinculo.id == null) {
      throw ArgumentError('ID do vínculo não pode ser nulo para atualização.');
    }
    await _collection.doc(vinculo.id).update(vinculo.toMap());
  }

  Stream<List<AssistidaAutor>> listarVinculosPorAssistida(String idAssistida) {
    return _collection
        .where('idAssistida', isEqualTo: idAssistida)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AssistidaAutor.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<AssistidaAutor>> listarVinculosPorAutor(String idAutor) {
    return _collection
        .where('idAutor', isEqualTo: idAutor)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AssistidaAutor.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<AssistidaAutor>> listarTodosVinculos() {
    return _collection.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => AssistidaAutor.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
