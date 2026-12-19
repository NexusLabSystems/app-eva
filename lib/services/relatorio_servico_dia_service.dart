import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/relatorio_servico_dia.dart';

class RelatorioServicoDiaService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('relatorios_servico');

  Future<RelatorioServicoDia?> buscarPorId(String id) async {
    final snap = await _col.doc(id).get();
    if (!snap.exists || snap.data() == null) return null;
    return RelatorioServicoDia.fromMap(snap.id, snap.data()!);
  }

  Future<void> salvar(RelatorioServicoDia rel) async {
    final ref = _col.doc(rel.id);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final now = DateTime.now().millisecondsSinceEpoch;

      int created = now;
      if (snap.exists && snap.data() != null) {
        final data = snap.data()!;
        final v = data['criadoEm'];
        if (v is int) created = v;
      }

      final payload = rel.copyWith(
        criadoEm: created,
        atualizadoEm: now,
      );

      tx.set(ref, payload.toMap(), SetOptions(merge: true));
    });
  }

  Stream<List<RelatorioServicoDia>> listarPorDia(DateTime dia) {
    final d = RelatorioServicoDia.normalizeDate(dia);
    final dataDia = RelatorioServicoDia.formatDia(d);

    return _col
        .where('dataDia', isEqualTo: dataDia)
        .snapshots()
        .map((s) {
          final list = s.docs
              .map((doc) => RelatorioServicoDia.fromMap(doc.id, doc.data()))
              .toList();

          list.sort((a, b) => a.guarnicaoKey.compareTo(b.guarnicaoKey));
          return list;
        });
  }


  Future<void> excluir(String id) async {
    await _col.doc(id).delete();
  }
}
