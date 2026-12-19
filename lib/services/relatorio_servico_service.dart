import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/relatorio_servico.dart';

class RelatorioServicoService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('relatorios_servico');

  Future<bool> salvar(RelatorioServico rel) async {
    // Retorna true se criou novo, false se atualizou existente
    final ref = _col.doc(rel.id);
    final snap = await ref.get();
    final existed = snap.exists;

    await ref.set(rel.toMap(), SetOptions(merge: true));
    return !existed;
  }

  Stream<List<RelatorioServico>> listarPorDia(DateTime dia) {
    final d = RelatorioServico.normalizeDate(dia);
    final dataDia = RelatorioServico.formatDia(d);

    return _col
        .where('dataDia', isEqualTo: dataDia)
        .orderBy('guarnicaoKey')
        .snapshots()
        .map((s) => s.docs
            .map((doc) => RelatorioServico.fromMap(doc.id, doc.data()))
            .toList());
  }

  Future<void> excluir(String id) async {
    await _col.doc(id).delete();
  }
}
