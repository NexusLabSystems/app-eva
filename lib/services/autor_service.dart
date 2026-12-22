import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/autor.dart';
import 'storage_service.dart';

class AutorService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('autores');

  Future<String> criarAutor(Autor autor) async {
    final doc = await _collection.add(autor.toMap());
    return doc.id;
  }

  Future<void> atualizarAutor(Autor autor) async {
    if (autor.id == null) {
      throw ArgumentError('ID do autor não pode ser nulo para atualização.');
    }
    await _collection.doc(autor.id).update(autor.toMap());
  }

  Stream<List<Autor>> listarAutores() {
    return _collection
        .orderBy('nomeCompleto')
        .limit(AppFirestore.limiteConsulta)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Autor.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Conta os autores cadastrados sem baixar os documentos
  /// (custa 1 leitura a cada 1.000 documentos contados).
  Future<int> contarAutores() async {
    final snap = await _collection
        .limit(AppFirestore.limiteConsulta)
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<Autor?> buscarPorId(String id) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists) return null;
    return Autor.fromMap(doc.id, doc.data()!);
  }

  Future<void> atualizarFoto(String idAutor, String fotoUrl) async {
    await _collection.doc(idAutor).update({'fotoUrl': fotoUrl});
  }

  /// Exclui o autor, removendo vínculos, visitas e a foto (se existir).
  Future<void> excluirAutor(String idAutor, {String? fotoUrl}) async {
    final batch = _db.batch();

    // 1) Excluir vínculos assistida × autor
    final vinculosSnapshot = await _db
        .collection('assistidas_autores')
        .where('idAutor', isEqualTo: idAutor)
        .get();

    for (final doc in vinculosSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // 2) Excluir visitas onde esse autor foi registrado
    final visitasSnapshot = await _db
        .collection('visitas')
        .where('idAutor', isEqualTo: idAutor)
        .limit(AppFirestore.limiteConsulta)
        .get();

    for (final doc in visitasSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // 3) Excluir o próprio documento do autor
    batch.delete(_collection.doc(idAutor));

    await batch.commit();

    // 4) Tentar remover a foto do Storage
    if (fotoUrl != null && fotoUrl.isNotEmpty) {
      await StorageService().deletarArquivoPorUrl(fotoUrl);
    }
  }
}
