import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/assistida.dart';
import 'storage_service.dart';

class AssistidaService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('assistidas');

  Future<String> criarAssistida(Assistida assistida) async {
    final doc = await _collection.add(assistida.toMap());
    return doc.id;
  }

  Future<void> atualizarAssistida(Assistida assistida) async {
    if (assistida.id == null) {
      throw ArgumentError(
        'ID da assistida não pode ser nulo para atualização.',
      );
    }
    await _collection.doc(assistida.id).update(assistida.toMap());
  }

  Stream<List<Assistida>> listarAssistidas() {
    return _collection
        .orderBy('nomeCompleto')
        .limit(AppFirestore.limiteConsulta)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Assistida.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Conta as assistidas cadastradas sem baixar os documentos
  /// (custa 1 leitura a cada 1.000 documentos contados).
  Future<int> contarAssistidas() async {
    final snap = await _collection
        .limit(AppFirestore.limiteConsulta)
        .count()
        .get();
    return snap.count ?? 0;
  }

  /// Inativa o acompanhamento da assistida, mantendo histórico.
  Future<void> inativarAssistida(
    String idAssistida, {
    required String motivo,
    String? observacao,
    String? inativadaPor,
    DateTime? dataInativacao,
  }) async {
    final obs = (observacao ?? '').trim();
    final resp = (inativadaPor ?? '').trim();

    await _collection.doc(idAssistida).update({
      'ativa': false,
      'dataInativacao':
          (dataInativacao ?? DateTime.now()).millisecondsSinceEpoch,
      'motivoInativacao': motivo.trim(),
      'observacaoInativacao': obs.isEmpty ? null : obs,
      'inativadaPor': resp.isEmpty ? null : resp,
    });
  }

  /// Reativa o acompanhamento (remove metadados de inativação).
  Future<void> reativarAssistida(String idAssistida) async {
    await _collection.doc(idAssistida).update({
      'ativa': true,
      'dataInativacao': FieldValue.delete(),
      'motivoInativacao': FieldValue.delete(),
      'observacaoInativacao': FieldValue.delete(),
      'inativadaPor': FieldValue.delete(),
    });
  }

  Future<Assistida?> buscarPorId(String id) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists) return null;
    return Assistida.fromMap(doc.id, doc.data()!);
  }

  Future<void> atualizarFoto(String idAssistida, String fotoUrl) async {
    await _collection.doc(idAssistida).update({'fotoUrl': fotoUrl});
  }

  /// Exclui a assistida, removendo vínculos, visitas e a foto (se existir).
  Future<void> excluirAssistida(String idAssistida, {String? fotoUrl}) async {
    final batch = _db.batch();

    // 1) Excluir vínculos assistida × autor
    final vinculosSnapshot = await _db
        .collection('assistidas_autores')
        .where('idAssistida', isEqualTo: idAssistida)
        .get();

    for (final doc in vinculosSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // 2) Excluir visitas vinculadas a essa assistida
    final visitasSnapshot = await _db
        .collection('visitas')
        .where('idAssistida', isEqualTo: idAssistida)
        .limit(AppFirestore.limiteConsulta)
        .get();

    for (final doc in visitasSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // 3) Excluir o próprio documento da assistida
    batch.delete(_collection.doc(idAssistida));

    await batch.commit();

    // 4) Tentar remover a foto do Storage (se existir)
    if (fotoUrl != null && fotoUrl.isNotEmpty) {
      await StorageService().deletarArquivoPorUrl(fotoUrl);
    }
  }
}
