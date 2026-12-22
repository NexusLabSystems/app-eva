import 'app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/visita.dart';

class VisitaService {
  final FirebaseFirestore _db = AppFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _colecao =>
      _db.collection('visitas');

  /// Cria uma nova visita ou atualiza se já tiver `id`.
  Future<void> criarVisita(Visita visita) async {
    if (visita.id == null) {
      await _colecao.add(visita.toMap());
    } else {
      await _colecao
          .doc(visita.id)
          .set(visita.toMap(), SetOptions(merge: true));
    }
  }

  /// Lista TODAS as visitas. Atenção: baixa a coleção inteira (milhares de
  /// leituras a cada uso). Prefira [listarVisitasPeriodo] ou [listarPorDia].
  Stream<List<Visita>> listarVisitas() {
    return _colecao
        .orderBy('dataHora', descending: true)
        .limit(AppFirestore.limiteConsulta)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Visita.fromMap(doc.id, doc.data()))
              .toList();
        });
  }

  /// Lista as visitas a partir de [inicio] (inclusive) até [fim] (exclusivo),
  /// da mais recente para a mais antiga. Use no lugar de [listarVisitas]
  /// para não baixar a coleção inteira.
  Stream<List<Visita>> listarVisitasPeriodo(DateTime inicio, [DateTime? fim]) {
    Query<Map<String, dynamic>> query = _colecao.where(
      'dataHora',
      isGreaterThanOrEqualTo: inicio.millisecondsSinceEpoch,
    );
    if (fim != null) {
      query = query.where('dataHora', isLessThan: fim.millisecondsSinceEpoch);
    }
    return query
        .orderBy('dataHora', descending: true)
        .limit(AppFirestore.limiteConsulta)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Visita.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Lista as visitas de um único dia (todas as guarnições).
  Stream<List<Visita>> listarPorDia(DateTime data) {
    final inicio = DateTime(data.year, data.month, data.day);
    return listarVisitasPeriodo(inicio, inicio.add(const Duration(days: 1)));
  }

  /// Conta visitas sem baixar os documentos (1 leitura a cada 1.000 contadas).
  /// [inicio]/[fim] são opcionais; [fim] é exclusivo.
  /// Com [somenteDescumprimento] e período juntos, o Firestore usa o índice
  /// composto houveDescumprimento + dataHora (já criado no projeto).
  ///
  /// A consulta tem limite; se a contagem bater nele, divide o período ao meio
  /// e soma as partes, para o total não parar no limite.
  Future<int> contarVisitas({
    DateTime? inicio,
    DateTime? fim,
    bool somenteDescumprimento = false,
    int limite = AppFirestore.limiteConsulta,
  }) async {
    Query<Map<String, dynamic>> query = _colecao;
    if (somenteDescumprimento) {
      query = query.where('houveDescumprimento', isEqualTo: true);
    }
    if (inicio != null) {
      query = query.where(
        'dataHora',
        isGreaterThanOrEqualTo: inicio.millisecondsSinceEpoch,
      );
    }
    if (fim != null) {
      query = query.where('dataHora', isLessThan: fim.millisecondsSinceEpoch);
    }
    if (inicio != null || fim != null) {
      // Mesma ordem do índice composto já existente
      // (houveDescumprimento ASC + dataHora DESC).
      query = query.orderBy('dataHora', descending: true);
    }
    final total = (await query.limit(limite).count().get()).count ?? 0;
    if (total < limite) return total;

    // O formulário só aceita datas de 2020 a 2100.
    final de = inicio ?? DateTime(2020);
    final ate = fim ?? DateTime(2101);
    final duracao = ate.difference(de);
    if (duracao.inMinutes < 2) return total;
    final meio = de.add(duracao ~/ 2);
    final partes = await Future.wait([
      for (final (a, b) in [(de, meio), (meio, ate)])
        contarVisitas(
          inicio: a,
          fim: b,
          somenteDescumprimento: somenteDescumprimento,
          limite: limite,
        ),
    ]);
    return partes[0] + partes[1];
  }

  /// Lista visitas de uma assistida específica.
  Stream<List<Visita>> listarPorAssistida(String idAssistida) {
    return _colecao
        .where('idAssistida', isEqualTo: idAssistida)
        .orderBy('dataHora', descending: true)
        .limit(AppFirestore.limiteConsulta)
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

    return query
        .orderBy('dataHora', descending: true)
        .limit(AppFirestore.limiteConsulta)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Visita.fromMap(doc.id, doc.data()))
              .toList();
        });
  }

  /// Exclui uma visita pelo ID.
  Future<void> excluirVisita(String id) async {
    await _colecao.doc(id).delete();
  }
}
