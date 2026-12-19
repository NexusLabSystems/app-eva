// lib/services/agenda_planejada_service.dart

import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/agenda_planejada.dart';

class AgendaPlanejadaService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _colecao =>
      _db.collection('agendas_planejadas');

  String _chaveDiaGuarnicao(DateTime data, String guarnicao) {
    String two(int x) => x.toString().padLeft(2, '0');
    final dataDia = '${data.year.toString().padLeft(4, '0')}-'
        '${two(data.month)}-${two(data.day)}';
    return '$dataDia|$guarnicao';
  }

  /// Cria um novo ponto de agenda planejada.
  Future<String> criarPonto(AgendaPlanejada ponto) async {
    final doc = await _colecao.add(ponto.toMap());
    return doc.id;
  }

  /// Remove um ponto da agenda planejada.
  Future<void> excluirPonto(String id) async {
    await _colecao.doc(id).delete();
  }

  /// Lista os pontos planejados para uma determinada data + guarnição.
  /// (Otimização: já vem ordenado do Firestore por 'ordem')
  Stream<List<AgendaPlanejada>> listarPorDataGuarnicao(
    DateTime data,
    String guarnicao,
  ) {
    final chave = _chaveDiaGuarnicao(data, guarnicao);

    return _colecao
        .where('chaveDiaGuarnicao', isEqualTo: chave)
        .orderBy('ordem')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AgendaPlanejada.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Atualiza a ordem (rota) em lote após reordenação por drag & drop.
  /// Define uma base e incrementa para garantir ordem única/estável.
  Future<void> atualizarOrdemEmLote(List<AgendaPlanejada> pontosOrdenados) async {
    final base = DateTime.now().millisecondsSinceEpoch;
    final batch = _db.batch();

    for (int i = 0; i < pontosOrdenados.length; i++) {
      final p = pontosOrdenados[i];
      if (p.id == null) continue;
      batch.update(_colecao.doc(p.id), {'ordem': base + i});
    }

    await batch.commit();
  }
}
