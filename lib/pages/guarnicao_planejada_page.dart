import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/agenda_planejada.dart';
import '../models/assistida.dart';
import '../models/visita.dart';

import '../services/agenda_planejada_service.dart';
import '../services/assistida_service.dart';
import '../services/visita_service.dart';

import 'agenda_planejada_form_page.dart';
import 'assistida_detail_page.dart';
import 'visita_form_page.dart';

class GuarnicaoPlanejadaPage extends StatefulWidget {
  const GuarnicaoPlanejadaPage({super.key});

  @override
  State<GuarnicaoPlanejadaPage> createState() => _GuarnicaoPlanejadaPageState();
}

enum _MpuAlerta { nenhuma, vencida, venceHoje, venceEm7Dias }

class _GuarnicaoPlanejadaPageState extends State<GuarnicaoPlanejadaPage> {
  final _agendaService = AgendaPlanejadaService();
  final _assistidaService = AssistidaService();
  final _visitaService = VisitaService();

  static const List<String> _guarnicoes = [
    'PMP Alfa',
    'PMP Bravo',
    'PMP Charlie',
    'PMP Delta',
  ];

  String _guarnicaoSelecionada = 'PMP Alfa';
  DateTime _dataSelecionada = DateTime.now();

  // Busca e filtros
  String _busca = '';
  bool _mostrarInativas = false;
  String? _filtroRisco; // null = todos

  // Cache de assistidas por ID (evita baixar coleção inteira)
  final Map<String, Assistida?> _assistidaCache = {};
  final Set<String> _assistidasCarregando = {};

  // Reordenação otimista
  List<AgendaPlanejada>? _overridePontos;
  String? _overrideChave;
  bool _salvandoOrdem = false;

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  String _formatarHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }

  String _chaveAtual() {
    String two(int x) => x.toString().padLeft(2, '0');
    final d = DateTime(_dataSelecionada.year, _dataSelecionada.month, _dataSelecionada.day);
    final dataDia = '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
    return '$dataDia|$_guarnicaoSelecionada';
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  _MpuAlerta _mpuAlerta(DateTime? validade) {
    if (validade == null) return _MpuAlerta.nenhuma;
    final hoje = _dateOnly(DateTime.now());
    final val = _dateOnly(validade);
    final dias = val.difference(hoje).inDays;

    if (dias < 0) return _MpuAlerta.vencida;
    if (dias == 0) return _MpuAlerta.venceHoje;
    if (dias <= 7) return _MpuAlerta.venceEm7Dias;
    return _MpuAlerta.nenhuma;
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dataSelecionada,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (data == null) return;

    setState(() {
      _dataSelecionada = DateTime(data.year, data.month, data.day);
      _overridePontos = null;
      _overrideChave = null;
    });
  }

  Future<void> _confirmarExclusao(AgendaPlanejada ponto) async {
    if (ponto.id == null) return;

    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover ponto da agenda'),
        content: Text(
          'Deseja realmente remover este ponto planejado?\n\n'
          'Observações: ${ponto.observacoes ?? '—'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirma == true) {
      await _agendaService.excluirPonto(ponto.id!);
    }
  }

  void _abrirFormNovoPonto() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AgendaPlanejadaFormPage(
          guarnicao: _guarnicaoSelecionada,
          data: _dataSelecionada,
        ),
      ),
    );
  }

  // ==========================
  // Cache / pré-carregamento
  // ==========================
  void _precarregarAssistidas(List<AgendaPlanejada> pontos) {
    for (final p in pontos) {
      final idA = p.idAssistida;
      if (idA.isEmpty) continue;

      if (_assistidaCache.containsKey(idA)) continue;
      if (_assistidasCarregando.contains(idA)) continue;

      _assistidasCarregando.add(idA);

      _assistidaService.buscarPorId(idA).then((assistida) {
        if (!mounted) return;
        setState(() {
          _assistidaCache[idA] = assistida; // pode ser null (não encontrada)
          _assistidasCarregando.remove(idA);
        });
      }).catchError((_) {
        if (!mounted) return;
        setState(() {
          _assistidaCache[idA] = null;
          _assistidasCarregando.remove(idA);
        });
      });
    }
  }

  // ==========================
  // Cores por risco
  // ==========================
  String _norm(String? v) {
    final s = (v ?? '').trim().toLowerCase();
    return s
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('â', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
  }

  Color _riscoBaseColor(String? grauRisco) {
    switch (_norm(grauRisco)) {
      case 'baixo':
        return Colors.green;
      case 'medio':
        return Colors.amber;
      case 'alto':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  Color _riscoBgColor(BuildContext context, String? grauRisco) {
    final base = _riscoBaseColor(grauRisco).withOpacity(0.14);
    final surface = Theme.of(context).colorScheme.surface;
    return Color.alphaBlend(base, surface);
  }

  bool _matchBusca(Assistida? a) {
    final q = _busca.trim().toLowerCase();
    if (q.isEmpty) return true;

    final nome = (a?.nomeCompleto ?? '').toLowerCase();
    final bairro = (a?.bairro ?? '').toLowerCase();
    final processo = (a?.numeroProcesso ?? '').toLowerCase();

    return nome.contains(q) || bairro.contains(q) || processo.contains(q);
  }

  bool _matchRisco(Assistida? a) {
    if (_filtroRisco == null || _filtroRisco!.trim().isEmpty) return true;
    return _norm(a?.grauRisco) == _norm(_filtroRisco);
  }

  // ==========================
  // Chips / UI helpers
  // ==========================
  Widget _chipRisco(BuildContext context, String? risco) {
    final r = (risco ?? '').trim();
    if (r.isEmpty) return const SizedBox.shrink();

    return Chip(
      label: Text('Risco: $r'),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    );
  }

  Widget _chipMpu(BuildContext context, DateTime? validade) {
    final alerta = _mpuAlerta(validade);
    if (alerta == _MpuAlerta.nenhuma) return const SizedBox.shrink();

    String texto;
    Color cor;
    switch (alerta) {
      case _MpuAlerta.vencida:
        texto = 'MPU vencida';
        cor = Colors.red;
        break;
      case _MpuAlerta.venceHoje:
        texto = 'MPU vence hoje';
        cor = Colors.deepOrange;
        break;
      case _MpuAlerta.venceEm7Dias:
        texto = 'MPU vence ≤ 7 dias';
        cor = Colors.amber;
        break;
      default:
        texto = '';
        cor = Colors.blueGrey;
    }

    final bg = Color.alphaBlend(cor.withOpacity(0.16), Theme.of(context).colorScheme.surface);

    return Chip(
      label: Text(texto),
      visualDensity: VisualDensity.compact,
      backgroundColor: bg,
      side: BorderSide(color: cor.withOpacity(0.7)),
      avatar: Icon(Icons.warning_amber_rounded, color: cor, size: 18),
    );
  }

  Widget _chipExecucao(
    BuildContext context, {
    required bool cumpridoHoje,
    required bool descumprimentoHoje,
    DateTime? ultimaVisitaHoje,
  }) {
    if (descumprimentoHoje) {
      final cor = Colors.red;
      final bg = Color.alphaBlend(cor.withOpacity(0.14), Theme.of(context).colorScheme.surface);
      return Chip(
        label: Text(ultimaVisitaHoje == null
            ? 'DESCUMPRIMENTO'
            : 'DESCUMPRIMENTO • ${_formatarHora(ultimaVisitaHoje)}'),
        visualDensity: VisualDensity.compact,
        backgroundColor: bg,
        side: BorderSide(color: cor.withOpacity(0.7)),
        avatar: Icon(Icons.report, color: cor, size: 18),
      );
    }

    if (cumpridoHoje) {
      final cor = Colors.green;
      final bg = Color.alphaBlend(cor.withOpacity(0.14), Theme.of(context).colorScheme.surface);
      return Chip(
        label: Text(ultimaVisitaHoje == null
            ? 'CUMPRIDO HOJE'
            : 'CUMPRIDO • ${_formatarHora(ultimaVisitaHoje)}'),
        visualDensity: VisualDensity.compact,
        backgroundColor: bg,
        side: BorderSide(color: cor.withOpacity(0.7)),
        avatar: Icon(Icons.check_circle, color: cor, size: 18),
      );
    }

    return const Chip(
      label: Text('PENDENTE'),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _bannerTopo(
    BuildContext context, {
    required IconData icon,
    required String texto,
    required Color cor,
  }) {
    final bg = Color.alphaBlend(cor.withOpacity(0.10), Theme.of(context).colorScheme.surface);
    final border = cor.withOpacity(0.65);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: cor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onReorder(List<AgendaPlanejada> pontosVisiveis, int oldIndex, int newIndex) async {
    if (_salvandoOrdem) return;

    final chave = _chaveAtual();

    final lista = List<AgendaPlanejada>.from(pontosVisiveis);
    if (newIndex > oldIndex) newIndex -= 1;

    final item = lista.removeAt(oldIndex);
    lista.insert(newIndex, item);

    setState(() {
      _overridePontos = lista;
      _overrideChave = chave;
      _salvandoOrdem = true;
    });

    try {
      await _agendaService.atualizarOrdemEmLote(lista);
    } finally {
      if (mounted) {
        setState(() => _salvandoOrdem = false);
      }
    }
  }

  String _linhaAssistidaResumo(
    int ordem,
    Assistida? a,
    AgendaPlanejada p, {
    required bool cumprido,
    required bool descumprimento,
    DateTime? ultimaVisita,
  }) {
    final nome = a?.nomeCompleto ?? 'Assistida não encontrada';
    final bairro = (a?.bairro ?? '').trim();
    final risco = (a?.grauRisco ?? '').trim();
    final proc = (a?.numeroProcesso ?? '').trim();

    final status = descumprimento
        ? 'DESCUMPRIMENTO'
        : (cumprido ? 'CUMPRIDO' : 'PENDENTE');

    final hora = ultimaVisita != null ? ' (${_formatarHora(ultimaVisita)})' : '';

    final parts = <String>[
      '$ordem) [$status$hora] $nome',
      if (bairro.isNotEmpty) 'Bairro: $bairro',
      if (risco.isNotEmpty) 'Risco: $risco',
      if (proc.isNotEmpty) 'Proc: $proc',
      if ((p.observacoes ?? '').trim().isNotEmpty) 'Obs: ${p.observacoes!.trim()}',
    ];

    return parts.join(' • ');
  }

  String _gerarResumoDoDia({
    required DateTime data,
    required String guarnicao,
    required List<AgendaPlanejada> pontos,
    required Set<String> cumpridas,
    required Set<String> descumprimentos,
    required Map<String, DateTime> ultimaVisitaPorAssistida,
  }) {
    final total = pontos.length;

    int inativasNaRota = 0;
    int ativasNaRota = 0;

    for (final p in pontos) {
      final a = _assistidaCache[p.idAssistida];
      if (a?.ativa == false) {
        inativasNaRota++;
      } else {
        ativasNaRota++;
      }
    }

    final cumpridasNaRota = pontos.where((p) => cumpridas.contains(p.idAssistida)).length;
    final descNaRota = pontos.where((p) => descumprimentos.contains(p.idAssistida)).length;
    final pendentes = total - cumpridasNaRota;

    int mpuVencida = 0;
    int mpuHoje = 0;
    int mpu7 = 0;

    for (final p in pontos) {
      final a = _assistidaCache[p.idAssistida];
      final al = _mpuAlerta(a?.dataValidadeMedida);
      if (al == _MpuAlerta.vencida) mpuVencida++;
      if (al == _MpuAlerta.venceHoje) mpuHoje++;
      if (al == _MpuAlerta.venceEm7Dias) mpu7++;
    }

    final sb = StringBuffer();
    sb.writeln('RELATÓRIO OPERACIONAL – PATRULHA MARIA DA PENHA');
    sb.writeln('Data: ${_formatarData(data)}');
    sb.writeln('Guarnição: $guarnicao');
    sb.writeln('');
    sb.writeln('Síntese:');
    sb.writeln('- Pontos planejados: $total (ativas: $ativasNaRota | inativas: $inativasNaRota)');
    sb.writeln('- Cumpridos hoje: $cumpridasNaRota');
    sb.writeln('- Pendentes: $pendentes');
    sb.writeln('- Descumprimentos (hoje): $descNaRota');
    sb.writeln('- Alertas MPU: vencida=$mpuVencida | vence hoje=$mpuHoje | vence ≤7 dias=$mpu7');
    sb.writeln('');
    sb.writeln('Detalhamento da rota:');

    for (int i = 0; i < pontos.length; i++) {
      final p = pontos[i];
      final a = _assistidaCache[p.idAssistida];

      final cumprido = cumpridas.contains(p.idAssistida);
      final desc = descumprimentos.contains(p.idAssistida);
      final ultima = ultimaVisitaPorAssistida[p.idAssistida];

      sb.writeln(_linhaAssistidaResumo(i + 1, a, p,
          cumprido: cumprido, descumprimento: desc, ultimaVisita: ultima));
    }

    return sb.toString().trim();
  }

  Future<void> _copiarResumo(String texto) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Resumo copiado para a área de transferência.')),
    );
  }

  Future<void> _abrirVisita(Assistida assistida, {required bool jaCumpridoHoje, required bool inativa}) async {
    if (jaCumpridoHoje) {
      final confirma = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Visita já registrada hoje'),
          content: const Text(
            'Já existe visita registrada hoje para esta assistida.\n'
            'Deseja registrar uma nova visita mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Registrar nova visita'),
            ),
          ],
        ),
      );
      if (confirma != true) return;
    }

    if (inativa) {
      final confirma = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Assistida inativa'),
          content: const Text(
            'Esta assistida está marcada como INATIVA.\n'
            'Deseja registrar visita mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Registrar visita'),
            ),
          ],
        ),
      );
      if (confirma != true) return;
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VisitaFormPage(assistida: assistida),
      ),
    );
  }

  // Streams recriados só quando data/guarnição mudam; criá-los no build()
  // refazia os listeners a cada setState (ex.: cada tecla na busca).
  String? _streamsChave;
  late Stream<List<AgendaPlanejada>> _agenda$;
  late Stream<List<Visita>> _visitasDia$;

  void _prepararStreams(String chave) {
    if (chave == _streamsChave) return;
    _streamsChave = chave;
    _agenda$ = _agendaService.listarPorDataGuarnicao(
      _dataSelecionada,
      _guarnicaoSelecionada,
    );
    _visitasDia$ = _visitaService.listarPorDiaGuarnicao(
      _dataSelecionada,
      _guarnicaoSelecionada,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chave = _chaveAtual();
    _prepararStreams(chave);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planejamento futuro'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormNovoPonto,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar ponto'),
      ),
      body: Column(
        children: [
          // Data + Guarnição
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selecionarData,
                    icon: const Icon(Icons.calendar_today),
                    label: Text('Data: ${_formatarData(_dataSelecionada)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _guarnicaoSelecionada,
                    decoration: const InputDecoration(
                      labelText: 'Guarnição',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: _guarnicoes
                        .map((g) => DropdownMenuItem<String>(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _guarnicaoSelecionada = value;
                        _overridePontos = null;
                        _overrideChave = null;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          // Busca
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Buscar por nome, bairro ou nº do processo',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _busca = v),
            ),
          ),

          // Filtros de risco
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: _filtroRisco == null,
                  onSelected: (_) => setState(() => _filtroRisco = null),
                ),
                ChoiceChip(
                  label: const Text('Baixo'),
                  selected: _norm(_filtroRisco) == 'baixo',
                  onSelected: (_) => setState(() => _filtroRisco = 'Baixo'),
                ),
                ChoiceChip(
                  label: const Text('Médio'),
                  selected: _norm(_filtroRisco) == 'medio',
                  onSelected: (_) => setState(() => _filtroRisco = 'Médio'),
                ),
                ChoiceChip(
                  label: const Text('Alto'),
                  selected: _norm(_filtroRisco) == 'alto',
                  onSelected: (_) => setState(() => _filtroRisco = 'Alto'),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar assistidas inativas'),
              value: _mostrarInativas,
              onChanged: (v) => setState(() => _mostrarInativas = v),
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: StreamBuilder<List<AgendaPlanejada>>(
              stream: _agenda$,
              builder: (context, agendaSnapshot) {
                if (agendaSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (agendaSnapshot.hasError) {
                  return Center(child: Text('Erro ao carregar agenda: ${agendaSnapshot.error}'));
                }

                final pontosDb = (agendaSnapshot.data ?? []).toList();

                if (pontosDb.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Nenhum ponto planejado para\n'
                        '$_guarnicaoSelecionada na data ${_formatarData(_dataSelecionada)}.\n\n'
                        'Use o botão "Adicionar ponto" para montar a agenda.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                _precarregarAssistidas(pontosDb);

                // override de reordenação
                List<AgendaPlanejada> pontosVisiveis = pontosDb;
                if (_overridePontos != null && _overrideChave == chave) {
                  pontosVisiveis = _overridePontos!;
                }

                // limpa override se DB já refletiu
                if (_overridePontos != null && _overrideChave == chave) {
                  final sameOrder = pontosDb.length == _overridePontos!.length &&
                      List.generate(pontosDb.length, (i) => pontosDb[i].id == _overridePontos![i].id)
                          .every((v) => v == true);

                  if (sameOrder) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      setState(() {
                        _overridePontos = null;
                        _overrideChave = null;
                      });
                    });
                  }
                }

                return StreamBuilder<List<Visita>>(
                  stream: _visitasDia$,
                  builder: (context, visitaSnapshot) {
                    final visitas = visitaSnapshot.data ?? [];

                    final Set<String> assistidasCumpridas = {};
                    final Set<String> assistidasComDesc = {};
                    final Map<String, DateTime> ultimaVisita = {};

                    for (final v in visitas) {
                      assistidasCumpridas.add(v.idAssistida);
                      if (v.houveDescumprimento) {
                        assistidasComDesc.add(v.idAssistida);
                      }
                      final atual = ultimaVisita[v.idAssistida];
                      if (atual == null || v.dataHora.isAfter(atual)) {
                        ultimaVisita[v.idAssistida] = v.dataHora;
                      }
                    }

                    // filtros (busca/risco/inativas)
                    final filtrados = <AgendaPlanejada>[];
                    for (final p in pontosVisiveis) {
                      final a = _assistidaCache[p.idAssistida];
                      final aindaCarregando = _assistidasCarregando.contains(p.idAssistida);

                      if (a == null && aindaCarregando) {
                        if (_busca.trim().isEmpty && _filtroRisco == null && !_mostrarInativas) {
                          filtrados.add(p);
                          continue;
                        }
                      }

                      if (a != null) {
                        final isInativa = a.ativa == false;
                        if (!_mostrarInativas && isInativa) continue;

                        if (!_matchBusca(a)) continue;
                        if (!_matchRisco(a)) continue;

                        filtrados.add(p);
                      } else {
                        if (_busca.trim().isEmpty && _filtroRisco == null) {
                          filtrados.add(p);
                        }
                      }
                    }

                    // alertas MPU (na lista filtrada)
                    int vencidas = 0;
                    int venceHoje = 0;
                    int vence7 = 0;

                    for (final p in filtrados) {
                      final a = _assistidaCache[p.idAssistida];
                      final al = _mpuAlerta(a?.dataValidadeMedida);
                      if (al == _MpuAlerta.vencida) vencidas++;
                      if (al == _MpuAlerta.venceHoje) venceHoje++;
                      if (al == _MpuAlerta.venceEm7Dias) vence7++;
                    }

                    // execução (na lista filtrada)
                    final total = filtrados.length;
                    final cumpridos = filtrados.where((p) => assistidasCumpridas.contains(p.idAssistida)).length;
                    final desc = filtrados.where((p) => assistidasComDesc.contains(p.idAssistida)).length;
                    final pendentes = total - cumpridos;

                    final bool tudoCarregado = filtrados.every((p) =>
                        _assistidaCache.containsKey(p.idAssistida) &&
                        !_assistidasCarregando.contains(p.idAssistida));

                    return Column(
                      children: [
                        if (_salvandoOrdem) const LinearProgressIndicator(minHeight: 2),

                        if (vencidas > 0)
                          _bannerTopo(
                            context,
                            icon: Icons.error_outline,
                            texto: 'Atenção: $vencidas assistida(s) com MPU vencida na lista atual.',
                            cor: Colors.red,
                          ),
                        if (venceHoje > 0)
                          _bannerTopo(
                            context,
                            icon: Icons.today,
                            texto: 'Alerta: $venceHoje assistida(s) com MPU vencendo hoje na lista atual.',
                            cor: Colors.deepOrange,
                          ),
                        if (vence7 > 0)
                          _bannerTopo(
                            context,
                            icon: Icons.schedule,
                            texto: 'Aviso: $vence7 assistida(s) com MPU vencendo em até 7 dias na lista atual.',
                            cor: Colors.amber,
                          ),

                        // Header operacional
                        Container(
                          margin: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Execução do dia – $_guarnicaoSelecionada (${_formatarData(_dataSelecionada)})',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                children: [
                                  Chip(label: Text('Total: $total'), visualDensity: VisualDensity.compact),
                                  Chip(label: Text('Cumpridos: $cumpridos'), visualDensity: VisualDensity.compact),
                                  Chip(label: Text('Pendentes: $pendentes'), visualDensity: VisualDensity.compact),
                                  Chip(label: Text('Descumpr.: $desc'), visualDensity: VisualDensity.compact),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: tudoCarregado
                                      ? () {
                                          final texto = _gerarResumoDoDia(
                                            data: _dataSelecionada,
                                            guarnicao: _guarnicaoSelecionada,
                                            pontos: filtrados, // resumo do que está na lista atual (com filtros)
                                            cumpridas: assistidasCumpridas,
                                            descumprimentos: assistidasComDesc,
                                            ultimaVisitaPorAssistida: ultimaVisita,
                                          );
                                          _copiarResumo(texto);
                                        }
                                      : null,
                                  icon: const Icon(Icons.summarize),
                                  label: Text(
                                    tudoCarregado
                                        ? 'Gerar resumo do dia (copiar)'
                                        : 'Carregando dados…',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: filtrados.isEmpty
                              ? const Center(child: Text('Nenhum ponto encontrado com os filtros atuais.'))
                              : ReorderableListView.builder(
                                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                                  itemCount: filtrados.length,
                                  onReorder: (oldIndex, newIndex) =>
                                      _onReorder(filtrados, oldIndex, newIndex),
                                  itemBuilder: (context, index) {
                                    final p = filtrados[index];
                                    final numero = index + 1;

                                    final assistida = _assistidaCache[p.idAssistida];
                                    final carregando = _assistidasCarregando.contains(p.idAssistida);

                                    final nomeAssistida = carregando
                                        ? 'Carregando assistida...'
                                        : (assistida?.nomeCompleto ?? 'Assistida não encontrada');

                                    final inativa = assistida?.ativa == false;

                                    final cumpridoHoje = assistidasCumpridas.contains(p.idAssistida);
                                    final descHoje = assistidasComDesc.contains(p.idAssistida);
                                    final ultima = ultimaVisita[p.idAssistida];

                                    final linhas = <String>[];
                                    if ((assistida?.bairro ?? '').isNotEmpty || (assistida?.cidade ?? '').isNotEmpty) {
                                      linhas.add([
                                        if ((assistida?.bairro ?? '').isNotEmpty) 'Bairro: ${assistida!.bairro}',
                                        if ((assistida?.cidade ?? '').isNotEmpty) 'Cidade: ${assistida!.cidade}',
                                      ].join(' • '));
                                    }
                                    if ((assistida?.numeroProcesso ?? '').isNotEmpty) {
                                      linhas.add('Processo: ${assistida!.numeroProcesso}');
                                    }
                                    if ((p.observacoes ?? '').isNotEmpty) {
                                      linhas.add('Obs.: ${p.observacoes!}');
                                    }

                                    final subtitulo = linhas.isEmpty ? null : linhas.join('  |  ');

                                    final corBase = inativa
                                        ? Theme.of(context).colorScheme.outline
                                        : _riscoBaseColor(assistida?.grauRisco);

                                    final bg = inativa
                                        ? Theme.of(context).colorScheme.surfaceVariant
                                        : _riscoBgColor(context, assistida?.grauRisco);

                                    return Card(
                                      key: ValueKey(p.id ?? '${p.idAssistida}-$index'),
                                      elevation: 0,
                                      margin: const EdgeInsets.symmetric(vertical: 6),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border(
                                            left: BorderSide(color: corBase, width: 6),
                                          ),
                                        ),
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          leading: CircleAvatar(child: Text(numero.toString())),
                                          title: Text(
                                            nomeAssistida,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: inativa
                                                ? TextStyle(color: Theme.of(context).disabledColor)
                                                : null,
                                          ),
                                          subtitle: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              if (subtitulo != null) ...[
                                                const SizedBox(height: 4),
                                                Text(
                                                  subtitulo,
                                                  maxLines: 3,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 6,
                                                children: [
                                                  if (!carregando)
                                                    _chipExecucao(
                                                      context,
                                                      cumpridoHoje: cumpridoHoje,
                                                      descumprimentoHoje: descHoje,
                                                      ultimaVisitaHoje: ultima,
                                                    ),
                                                  if (!carregando) _chipRisco(context, assistida?.grauRisco),
                                                  if (!carregando) _chipMpu(context, assistida?.dataValidadeMedida),
                                                  if (inativa)
                                                    const Chip(
                                                      label: Text('INATIVA'),
                                                      visualDensity: VisualDensity.compact,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              PopupMenuButton<String>(
                                                tooltip: 'Ações',
                                                onSelected: (value) async {
                                                  if (assistida == null || carregando) return;

                                                  if (value == 'detalhe') {
                                                    Navigator.of(context).push(
                                                      MaterialPageRoute(
                                                        builder: (_) => AssistidaDetailPage(assistida: assistida),
                                                      ),
                                                    );
                                                  }

                                                  if (value == 'visita') {
                                                    await _abrirVisita(
                                                      assistida,
                                                      jaCumpridoHoje: cumpridoHoje,
                                                      inativa: inativa,
                                                    );
                                                  }

                                                  if (value == 'remover') {
                                                    await _confirmarExclusao(p);
                                                  }
                                                },
                                                itemBuilder: (_) => [
                                                  const PopupMenuItem(
                                                    value: 'detalhe',
                                                    child: ListTile(
                                                      dense: true,
                                                      leading: Icon(Icons.open_in_new),
                                                      title: Text('Abrir assistida'),
                                                    ),
                                                  ),
                                                  const PopupMenuItem(
                                                    value: 'visita',
                                                    child: ListTile(
                                                      dense: true,
                                                      leading: Icon(Icons.add_task),
                                                      title: Text('Registrar visita'),
                                                    ),
                                                  ),
                                                  const PopupMenuDivider(),
                                                  const PopupMenuItem(
                                                    value: 'remover',
                                                    child: ListTile(
                                                      dense: true,
                                                      leading: Icon(Icons.delete, color: Colors.red),
                                                      title: Text('Remover ponto'),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              ReorderableDragStartListener(
                                                index: index,
                                                child: const Icon(Icons.drag_handle),
                                              ),
                                            ],
                                          ),
                                          onTap: (assistida == null || carregando)
                                              ? null
                                              : () {
                                                  Navigator.of(context).push(
                                                    MaterialPageRoute(
                                                      builder: (_) => AssistidaDetailPage(assistida: assistida),
                                                    ),
                                                  );
                                                },
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
