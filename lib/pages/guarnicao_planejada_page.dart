import '../app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ui/eva_widgets.dart';
import '../models/agenda_planejada.dart';
import '../models/assistida.dart';
import '../models/tipo_visita.dart';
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
    final d = DateTime(
      _dataSelecionada.year,
      _dataSelecionada.month,
      _dataSelecionada.day,
    );
    final dataDia =
        '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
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
            child: const Text(
              'Remover',
              style: TextStyle(color: EvaColors.danger),
            ),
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

      _assistidaService
          .buscarPorId(idA)
          .then((assistida) {
            if (!mounted) return;
            setState(() {
              _assistidaCache[idA] =
                  assistida; // pode ser null (não encontrada)
              _assistidasCarregando.remove(idA);
            });
          })
          .catchError((_) {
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
        return EvaColors.success;
      case 'medio':
        return EvaColors.warning;
      case 'alto':
        return EvaColors.danger;
      default:
        return EvaColors.textMuted;
    }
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
  // Selos / UI helpers
  // ==========================
  Widget _chipRisco(BuildContext context, String? risco) {
    if ((risco ?? '').trim().isEmpty) return const SizedBox.shrink();
    return EvaBadge.risco(risco);
  }

  Widget _chipMpu(BuildContext context, DateTime? validade) {
    return switch (_mpuAlerta(validade)) {
      _MpuAlerta.vencida => const EvaBadge(
        'MPU vencida',
        tom: EvaTom.perigo,
        icone: Icons.warning_amber_rounded,
      ),
      _MpuAlerta.venceHoje => const EvaBadge(
        'MPU vence hoje',
        tom: EvaTom.perigo,
        icone: Icons.today,
      ),
      _MpuAlerta.venceEm7Dias => const EvaBadge(
        'MPU vence em ≤ 7 dias',
        tom: EvaTom.alerta,
        icone: Icons.schedule,
      ),
      _MpuAlerta.nenhuma => const SizedBox.shrink(),
    };
  }

  Widget _chipExecucao(
    BuildContext context, {
    required bool cumpridoHoje,
    required bool descumprimentoHoje,
    DateTime? ultimaVisitaHoje,
  }) {
    final hora = ultimaVisitaHoje == null
        ? ''
        : ' ${_formatarHora(ultimaVisitaHoje)}';
    if (descumprimentoHoje) {
      return EvaBadge(
        'Descumprimento$hora',
        tom: EvaTom.perigo,
        icone: Icons.warning_amber_rounded,
      );
    }
    if (cumpridoHoje) {
      return EvaBadge(
        'Cumprida$hora',
        tom: EvaTom.sucesso,
        icone: Icons.check_circle_outline,
      );
    }
    return const EvaBadge('Pendente', tom: EvaTom.alerta);
  }

  Widget _bannerTopo(
    BuildContext context, {
    required IconData icon,
    required String texto,
    required bool grave,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: grave ? EvaColors.dangerSoft : EvaColors.warningSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: grave ? EvaColors.danger : EvaColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: grave ? EvaColors.dangerText : EvaColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Streams guardados por chave (data|guarnição): mudar busca ou filtro
  // não refaz a consulta ao Firestore.
  String? _chaveStreams;
  late Stream<List<AgendaPlanejada>> _agendaStream;
  late Stream<List<Visita>> _visitasStream;

  void _garantirStreams() {
    final chave = _chaveAtual();
    if (_chaveStreams == chave) return;
    _chaveStreams = chave;
    _agendaStream = _agendaService.listarPorDataGuarnicao(
      _dataSelecionada,
      _guarnicaoSelecionada,
    );
    _visitasStream = _visitaService.listarPorDiaGuarnicao(
      _dataSelecionada,
      _guarnicaoSelecionada,
    );
  }

  void _mudarDia(int delta) {
    setState(() {
      _dataSelecionada = _dateOnly(_dataSelecionada.add(Duration(days: delta)));
      _overridePontos = null;
      _overrideChave = null;
    });
  }

  String _tituloData() {
    final hoje = _dateOnly(DateTime.now());
    final d = _dateOnly(_dataSelecionada);
    final dias = d.difference(hoje).inDays;
    final base = _formatarData(d);
    if (dias == 0) return 'Hoje, $base';
    if (dias == 1) return 'Amanhã, $base';
    if (dias == -1) return 'Ontem, $base';
    return base;
  }

  Future<void> _abrirFiltros() async {
    String? riscoTemp = _filtroRisco;
    bool inativasTemp = _mostrarInativas;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const EvaSectionTitle('Filtros'),
                const SizedBox(height: 14),
                const Text(
                  'Grau de risco',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: EvaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (rotulo, valor) in [
                      ('Todos', null),
                      ('Alto', 'Alto'),
                      ('Médio', 'Médio'),
                      ('Baixo', 'Baixo'),
                    ])
                      ChoiceChip(
                        label: Text(rotulo),
                        showCheckmark: false,
                        selected: _norm(riscoTemp) == _norm(valor),
                        onSelected: (_) => setModal(() => riscoTemp = valor),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mostrar assistidas inativas'),
                  value: inativasTemp,
                  onChanged: (v) => setModal(() => inativasTemp = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setModal(() {
                          riscoTemp = null;
                          inativasTemp = false;
                        }),
                        child: const Text('Limpar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          setState(() {
                            _filtroRisco = riscoTemp;
                            _mostrarInativas = inativasTemp;
                          });
                        },
                        child: const Text('Aplicar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _temFiltro => _filtroRisco != null || _mostrarInativas;

  Future<void> _onReorder(
    List<AgendaPlanejada> pontosVisiveis,
    int oldIndex,
    int newIndex,
  ) async {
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

    final hora = ultimaVisita != null
        ? ' (${_formatarHora(ultimaVisita)})'
        : '';

    final parts = <String>[
      '$ordem) [$status$hora] $nome',
      if (bairro.isNotEmpty) 'Bairro: $bairro',
      if (risco.isNotEmpty) 'Risco: $risco',
      if (proc.isNotEmpty) 'Proc: $proc',
      if ((p.observacoes ?? '').trim().isNotEmpty)
        'Obs: ${p.observacoes!.trim()}',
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

    final cumpridasNaRota = pontos
        .where((p) => cumpridas.contains(p.idAssistida))
        .length;
    final descNaRota = pontos
        .where((p) => descumprimentos.contains(p.idAssistida))
        .length;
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
    sb.writeln(
      '- Pontos planejados: $total (ativas: $ativasNaRota | inativas: $inativasNaRota)',
    );
    sb.writeln('- Cumpridos hoje: $cumpridasNaRota');
    sb.writeln('- Pendentes: $pendentes');
    sb.writeln('- Descumprimentos (hoje): $descNaRota');
    sb.writeln(
      '- Alertas MPU: vencida=$mpuVencida | vence hoje=$mpuHoje | vence ≤7 dias=$mpu7',
    );
    sb.writeln('');
    sb.writeln('Detalhamento da rota:');

    for (int i = 0; i < pontos.length; i++) {
      final p = pontos[i];
      final a = _assistidaCache[p.idAssistida];

      final cumprido = cumpridas.contains(p.idAssistida);
      final desc = descumprimentos.contains(p.idAssistida);
      final ultima = ultimaVisitaPorAssistida[p.idAssistida];

      sb.writeln(
        _linhaAssistidaResumo(
          i + 1,
          a,
          p,
          cumprido: cumprido,
          descumprimento: desc,
          ultimaVisita: ultima,
        ),
      );
    }

    return sb.toString().trim();
  }

  Future<void> _copiarResumo(String texto) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Resumo copiado para a área de transferência.'),
      ),
    );
  }

  Future<void> _abrirVisita(
    Assistida assistida, {
    required bool jaCumpridoHoje,
    required bool inativa,
    TipoVisita? tipo,
  }) async {
    if (jaCumpridoHoje) {
      final confirma = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Já registrada hoje'),
          content: const Text(
            'Já existe registro hoje para esta assistida.\n'
            'Deseja fazer um novo registro mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Novo registro'),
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
            'Deseja registrar mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      );
      if (confirma != true) return;
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VisitaFormPage(
          assistida: assistida,
          tipoInicial: tipo ?? TipoVisita.presencial,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chave = _chaveAtual();
    _garantirStreams();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planejar escala'),
        actions: [
          IconButton(
            tooltip: 'Escolher data',
            onPressed: _selecionarData,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _abrirFormNovoPonto,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Adicionar ponto'),
      ),
      body: Column(
        children: [
          // Data com setas + guarnições
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Dia anterior',
                  onPressed: () => _mudarDia(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _selecionarData,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _tituloData(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontHeading,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: EvaColors.text,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Próximo dia',
                  onPressed: () => _mudarDia(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                for (final g in _guarnicoes)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(g.replaceFirst('PMP ', '')),
                      showCheckmark: false,
                      selected: g == _guarnicaoSelecionada,
                      onSelected: (_) => setState(() {
                        _guarnicaoSelecionada = g;
                        _overridePontos = null;
                        _overrideChave = null;
                      }),
                    ),
                  ),
              ],
            ),
          ),

          // Busca + filtros
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar nome, bairro ou processo',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  isLabelVisible: _temFiltro,
                  smallSize: 10,
                  backgroundColor: EvaColors.danger,
                  child: IconButton.outlined(
                    tooltip: 'Filtros',
                    onPressed: _abrirFiltros,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      side: const BorderSide(color: EvaColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.tune),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<List<AgendaPlanejada>>(
              stream: _agendaStream,
              builder: (context, agendaSnapshot) {
                if (agendaSnapshot.hasError) {
                  return EvaEmptyState(
                    icone: Icons.error_outline,
                    titulo: 'Erro ao carregar a agenda',
                    texto: '${agendaSnapshot.error}',
                  );
                }
                if (!agendaSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final pontosDb = agendaSnapshot.data!.toList();

                if (pontosDb.isEmpty) {
                  return EvaEmptyState(
                    icone: Icons.edit_calendar_outlined,
                    titulo: 'Nada planejado ainda',
                    texto:
                        '$_guarnicaoSelecionada · ${_formatarData(_dataSelecionada)}\n'
                        'Toque em "Adicionar ponto" para montar a rota.',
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
                  final sameOrder =
                      pontosDb.length == _overridePontos!.length &&
                      List.generate(
                        pontosDb.length,
                        (i) => pontosDb[i].id == _overridePontos![i].id,
                      ).every((v) => v == true);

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
                  stream: _visitasStream,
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
                      final aindaCarregando = _assistidasCarregando.contains(
                        p.idAssistida,
                      );

                      if (a == null && aindaCarregando) {
                        if (_busca.trim().isEmpty &&
                            _filtroRisco == null &&
                            !_mostrarInativas) {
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
                    final cumpridos = filtrados
                        .where(
                          (p) => assistidasCumpridas.contains(p.idAssistida),
                        )
                        .length;
                    final desc = filtrados
                        .where((p) => assistidasComDesc.contains(p.idAssistida))
                        .length;
                    final pendentes = total - cumpridos;

                    final bool tudoCarregado = filtrados.every(
                      (p) =>
                          _assistidaCache.containsKey(p.idAssistida) &&
                          !_assistidasCarregando.contains(p.idAssistida),
                    );

                    void copiar() {
                      final texto = _gerarResumoDoDia(
                        data: _dataSelecionada,
                        guarnicao: _guarnicaoSelecionada,
                        pontos: filtrados,
                        cumpridas: assistidasCumpridas,
                        descumprimentos: assistidasComDesc,
                        ultimaVisitaPorAssistida: ultimaVisita,
                      );
                      _copiarResumo(texto);
                    }

                    final cabecalho = <Widget>[
                      if (_salvandoOrdem)
                        const LinearProgressIndicator(minHeight: 2),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: _Numero(
                                valor: total,
                                rotulo: 'Na rota',
                                fundo: EvaColors.primarySoft,
                                cor: EvaColors.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Numero(
                                valor: pendentes,
                                rotulo: 'Pendentes',
                                fundo: EvaColors.warningSoft,
                                cor: EvaColors.warning,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Numero(
                                valor: cumpridos - desc,
                                rotulo: 'Cumpridas',
                                fundo: EvaColors.successSoft,
                                cor: EvaColors.success,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Numero(
                                valor: desc,
                                rotulo: 'Descumpr.',
                                fundo: EvaColors.dangerSoft,
                                cor: EvaColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (vencidas > 0)
                        _bannerTopo(
                          context,
                          icon: Icons.error_outline,
                          texto: '$vencidas com medida protetiva vencida',
                          grave: true,
                        ),
                      if (venceHoje > 0)
                        _bannerTopo(
                          context,
                          icon: Icons.today,
                          texto: '$venceHoje com medida vencendo hoje',
                          grave: true,
                        ),
                      if (vence7 > 0)
                        _bannerTopo(
                          context,
                          icon: Icons.schedule,
                          texto: '$vence7 com medida vencendo em até 7 dias',
                          grave: false,
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                        child: Row(
                          children: [
                            const Expanded(child: EvaSectionTitle('Rota')),
                            TextButton.icon(
                              onPressed: tudoCarregado ? copiar : null,
                              icon: const Icon(
                                Icons.copy_all_outlined,
                                size: 18,
                              ),
                              label: Text(
                                tudoCarregado ? 'Copiar resumo' : 'Carregando…',
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (filtrados.length > 1)
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
                          child: Row(
                            children: [
                              Icon(
                                Icons.drag_indicator,
                                size: 16,
                                color: EvaColors.textMuted,
                              ),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Segure e arraste para mudar a ordem.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: EvaColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ];

                    if (filtrados.isEmpty) {
                      return ListView(
                        children: [
                          ...cabecalho,
                          const EvaEmptyState(
                            icone: Icons.filter_alt_off_outlined,
                            titulo: 'Nenhum ponto com esses filtros',
                          ),
                        ],
                      );
                    }

                    return ReorderableListView.builder(
                      header: Column(children: cabecalho),
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: filtrados.length,
                      onReorder: (oldIndex, newIndex) =>
                          _onReorder(filtrados, oldIndex, newIndex),
                      itemBuilder: (context, index) {
                        final p = filtrados[index];
                        final assistida = _assistidaCache[p.idAssistida];
                        final carregando = _assistidasCarregando.contains(
                          p.idAssistida,
                        );
                        final cumpridoHoje = assistidasCumpridas.contains(
                          p.idAssistida,
                        );
                        final descHoje = assistidasComDesc.contains(
                          p.idAssistida,
                        );
                        final inativa = assistida?.ativa == false;

                        return Padding(
                          key: ValueKey(p.id ?? '${p.idAssistida}-$index'),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _cartaoPonto(
                            context,
                            index: index,
                            ponto: p,
                            assistida: assistida,
                            carregando: carregando,
                            cumpridoHoje: cumpridoHoje,
                            descHoje: descHoje,
                            inativa: inativa,
                            ultima: ultimaVisita[p.idAssistida],
                          ),
                        );
                      },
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

  Widget _cartaoPonto(
    BuildContext context, {
    required int index,
    required AgendaPlanejada ponto,
    required Assistida? assistida,
    required bool carregando,
    required bool cumpridoHoje,
    required bool descHoje,
    required bool inativa,
    required DateTime? ultima,
  }) {
    final nome = carregando
        ? 'Carregando assistida...'
        : (assistida?.nomeCompleto ?? 'Assistida não encontrada');
    final linha2 = [
      if ((assistida?.bairro ?? '').isNotEmpty) assistida!.bairro!,
      if ((assistida?.cidade ?? '').isNotEmpty) assistida!.cidade!,
    ].join(' · ');
    final proc = (assistida?.numeroProcesso ?? '').trim();
    final obs = (ponto.observacoes ?? '').trim();
    final feito = cumpridoHoje || descHoje;

    void abrirFicha() {
      if (assistida == null || carregando) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AssistidaDetailPage(assistida: assistida),
        ),
      );
    }

    return Material(
      color: inativa ? EvaColors.neutralSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EvaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: abrirFicha,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                color: inativa
                    ? EvaColors.border
                    : _riscoBaseColor(assistida?.grauRisco),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: feito
                              ? EvaColors.neutralSoft
                              : EvaColors.primary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontFamily: AppTheme.fontHeading,
                            fontWeight: FontWeight.w800,
                            color: feito ? EvaColors.textMuted : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nome,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: inativa
                                    ? EvaColors.textMuted
                                    : EvaColors.text,
                              ),
                            ),
                            if (linha2.isNotEmpty)
                              Text(
                                linha2,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: EvaColors.textMuted,
                                ),
                              ),
                            if (proc.isNotEmpty)
                              Text(
                                'Processo $proc',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: EvaColors.textMuted,
                                ),
                              ),
                            if (obs.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Obs.: $obs',
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            if (!carregando) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _chipExecucao(
                                    context,
                                    cumpridoHoje: cumpridoHoje,
                                    descumprimentoHoje: descHoje,
                                    ultimaVisitaHoje: ultima,
                                  ),
                                  _chipRisco(context, assistida?.grauRisco),
                                  _chipMpu(
                                    context,
                                    assistida?.dataValidadeMedida,
                                  ),
                                  if (inativa) const EvaBadge('Inativa'),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          PopupMenuButton<String>(
                            tooltip: 'Ações',
                            icon: const Icon(
                              Icons.more_vert,
                              color: EvaColors.textMuted,
                            ),
                            onSelected: (value) async {
                              if (value == 'remover') {
                                await _confirmarExclusao(ponto);
                                return;
                              }
                              if (assistida == null || carregando) return;
                              if (value == 'detalhe') abrirFicha();
                              if (value == 'visita') {
                                await _abrirVisita(
                                  assistida,
                                  jaCumpridoHoje: cumpridoHoje,
                                  inativa: inativa,
                                  tipo: ponto.tipo,
                                );
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'detalhe',
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(Icons.badge_outlined),
                                  title: Text('Ver ficha'),
                                ),
                              ),
                              PopupMenuItem(
                                value: 'visita',
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(Icons.add_task),
                                  title: Text('Registrar'),
                                ),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem(
                                value: 'remover',
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.delete_outline,
                                    color: EvaColors.danger,
                                  ),
                                  title: Text(
                                    'Remover da rota',
                                    style: TextStyle(color: EvaColors.danger),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ReorderableDragStartListener(
                            index: index,
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(
                                Icons.drag_indicator,
                                color: EvaColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Numero extends StatelessWidget {
  final int valor;
  final String rotulo;
  final Color fundo;
  final Color cor;

  const _Numero({
    required this.valor,
    required this.rotulo,
    required this.fundo,
    required this.cor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$valor',
            style: TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              rotulo,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: cor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
