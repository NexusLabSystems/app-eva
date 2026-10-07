import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/visita.dart';

class VisitaService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _colecao =>
      _db.collection('visitas');

  /// Cria uma nova visita ou atualiza se já tiver `id`.
  Future<void> criarVisita(Visita visita) async {
    if (visita.id == null) {
      await _colecao.add(visita.toMap());
    } else {
      await _colecao.doc(visita.id).set(
            visita.toMap(),
            SetOptions(merge: true),
          );
    }
  }

  /// Lista as [limite] visitas mais recentes (tela geral e mapa de visitas).
  ///
  /// Sem limite, cada abertura de tela lia a coleção inteira (1 leitura por
  /// visita já registrada), e o custo crescia todo dia.
  Stream<List<Visita>> listarVisitasRecentes({required int limite}) {
    return _colecao
        .orderBy('dataHora', descending: true)
        .limit(limite)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Visita.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Lista visitas de uma assistida específica.
  Stream<List<Visita>> listarPorAssistida(String idAssistida) {
    return _colecao
        .where('idAssistida', isEqualTo: idAssistida)
        .orderBy('dataHora', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => Visita.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Lista visitas por DIA + GUARINIÇÃO.
  ///
  /// Requisitos esperados no Firestore:
  /// - dataHora: int (millisecondsSinceEpoch)
  /// - guarnicao: String
  ///
  /// Observação: pode exigir criação de índice composto (guarnicao + dataHora).
  Stream<List<Visita>> listarPorDiaGuarnicao(DateTime data, String guarnicao) {
    final inicio = DateTime(data.year, data.month, data.day);
    final fim = inicio.add(const Duration(days: 1));

    final inicioMs = inicio.millisecondsSinceEpoch;
    final fimMs = fim.millisecondsSinceEpoch;

    Query<Map<String, dynamic>> query = _colecao
        .where('dataHora', isGreaterThanOrEqualTo: inicioMs)
        .where('dataHora', isLessThan: fimMs);

    final g = guarnicao.trim();
    if (g.isNotEmpty) {
      query = query.where('guarnicao', isEqualTo: g);
    }

    return query.orderBy('dataHora', descending: true).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Visita.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  /// Conta visitas no intervalo [inicio, fim) sem baixar os documentos.
  /// Agregações custam 1 leitura a cada 1000 documentos contados.
  ///
  /// Com [somenteDescumprimento] e intervalo, o Firestore exige um índice
  /// composto (houveDescumprimento + dataHora); o link para criá-lo aparece
  /// no erro retornado.
  Future<int> contarVisitas({
    DateTime? inicio,
    DateTime? fim,
    bool somenteDescumprimento = false,
  }) async {
    Query<Map<String, dynamic>> query = _colecao;
    if (somenteDescumprimento) {
      query = query.where('houveDescumprimento', isEqualTo: true);
    }
    if (inicio != null) {
      query = query.where('dataHora',
          isGreaterThanOrEqualTo: inicio.millisecondsSinceEpoch);
    }
    if (fim != null) {
      query = query.where('dataHora', isLessThan: fim.millisecondsSinceEpoch);
    }
    final snap = await query.count().get();
    return snap.count ?? 0;
  }

  /// Exclui uma visita pelo ID.
  Future<void> excluirVisita(String id) async {
    await _colecao.doc(id).delete();
  }
}
