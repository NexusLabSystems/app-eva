import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';

import '../models/agenda_planejada.dart';
import '../models/visita.dart';
import '../models/relatorio_servico_dia.dart';

import '../services/agenda_planejada_service.dart';
import '../services/visita_service.dart';
import '../services/relatorio_servico_dia_service.dart';

class RelatorioServicoDiaFormPage extends StatefulWidget {
  final RelatorioServicoDia? existing;

  const RelatorioServicoDiaFormPage({super.key, this.existing});

  @override
  State<RelatorioServicoDiaFormPage> createState() =>
      _RelatorioServicoDiaFormPageState();
}

class _RelatorioServicoDiaFormPageState
    extends State<RelatorioServicoDiaFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _relService = RelatorioServicoDiaService();
  final _visitaService = VisitaService();

  // Visitas só do dia do relatório (antes baixava todas as visitas).
  // O stream é reaproveitado enquanto o dia não muda.
  DateTime? _diaDoStream;
  Stream<List<Visita>>? _visitasDoDiaStream;

  Stream<List<Visita>> _streamVisitasDoDia(DateTime data) {
    final dia = DateTime(data.year, data.month, data.day);
    if (_diaDoStream != dia || _visitasDoDiaStream == null) {
      _diaDoStream = dia;
      _visitasDoDiaStream = _visitaService.listarPorDia(dia);
    }
    return _visitasDoDiaStream!;
  }

  final _agendaService = AgendaPlanejadaService();

  // Agenda do dia/guarnição: só consulta de novo se dia ou guarnição mudar.
  String? _chaveAgenda;
  Stream<List<AgendaPlanejada>>? _agendaStream;

  Stream<List<AgendaPlanejada>> _streamAgenda(DateTime dia, String gu) {
    final chave = '${dia.toIso8601String()}|$gu';
    if (_chaveAgenda != chave || _agendaStream == null) {
      _chaveAgenda = chave;
      _agendaStream = _agendaService.listarPorDataGuarnicao(dia, gu);
    }
    return _agendaStream!;
  }

  final _scroll = ScrollController();

  int _step = 0;
  bool _salvando = false;

  // Etapa 1
  DateTime _dataServico = DateTime.now();
  String? _guarnicao; // PMP Alfa...
  final _comandanteCtrl = TextEditingController();
  final _prefixoCtrl = TextEditingController();
  final _placaCtrl = TextEditingController();
  final _kmIniCtrl = TextEditingController();
  final _kmFimCtrl = TextEditingController();
  final _efetivoCtrl = TextEditingController();

  // Etapa 2
  bool _resumoConfere = true;
  final _justDivergenciaCtrl = TextEditingController();

  final Map<String, _AcaoDraft> _acoes = {}; // tipo -> draft

  // Etapa 3
  final List<_EventoDraft> _eventos = [];
  final _obsGeralCtrl = TextEditingController();
  final _pendenciasCtrl = TextEditingController();
  final _problemasCtrl = TextEditingController();

  // Cache para cálculo do resumo
  List<Visita> _visitasFiltradas = [];
  List<AgendaPlanejada> _agendaFiltrada = [];
  bool _visitasLoaded = false;
  bool _agendaLoaded = false;

  static const String kSemAlteracoes = 'Serviço Normal / Sem alterações';

  static const List<String> kGuarnicoes = [
    'PMP Alfa',
    'PMP Bravo',
    'PMP Charlie',
    'PMP Delta',
  ];

  // Ações (incluí uma opção “Sem alterações” para não travar a GU)
  static const List<String> kAcoes = [
    'Serviço Normal / Sem alterações',
    'Assinatura',
    'Rondas',
    'Contato Telefônico',
    'Descumprimento (Todo e Qualquer tipo de descumprimento)',
    'Fato Novo / Novas Informações (Não mencionar descumprimentos)',
    '1º Contato Fiscalizatório (Ativação/Reinserção)',
    'Pessoa ou Endereço Não Localizado',
    'Recusa no 1º Contato',
    'Retorno no 1º Contato',
    'Encerramento de Ativas (Mpu expirou, Desistiu, Retornou, Mudou, Óbito, etc.)',
    'Desistiu da Ação nos Autos do Processo',
    'Averiguação de 181 181',
    'Apoio ao ADM PMP',
    'Apoio ao COPOM',
    'Manutenção de VTR',
    'Palestras',
    'Planejamento de Serviço (SALA DO ADM)',
  ];

  static const List<String> kTiposEvento = [
    'Apoio ao COPOM',
    'Apoio ao ADM da PMP',
    'Manutenção de VTR',
    'Palestras / Capacitação',
    'Outras Ocorrências',
  ];

  @override
  void initState() {
    super.initState();

    for (final t in kAcoes) {
      _acoes[t] = _AcaoDraft();
    }

    final ex = widget.existing;
    if (ex != null) {
      _dataServico = DateTime.fromMillisecondsSinceEpoch(ex.dataServico);
      _guarnicao = ex.guarnicao;

      _comandanteCtrl.text = ex.comandanteGuarnicao;
      _prefixoCtrl.text = ex.prefixoViatura;
      _placaCtrl.text = ex.placaViatura;
      _kmIniCtrl.text = ex.kmInicial?.toString() ?? '';
      _kmFimCtrl.text = ex.kmFinal?.toString() ?? '';
      _efetivoCtrl.text = ex.efetivo ?? '';

      _obsGeralCtrl.text = ex.observacoesGerais ?? '';
      _pendenciasCtrl.text = ex.pendenciasProximoServico ?? '';
      _problemasCtrl.text = ex.problemasOperacionais ?? '';

      _resumoConfere = ex.resumoConfere ?? true;
      _justDivergenciaCtrl.text = ex.justificativaDivergencia ?? '';

      for (final a in ex.acoes) {
        // Aceita nomes gravados com outra grafia (ex.: em maiúsculas) e
        // mantém ações que não estão mais na lista, para não perdê-las.
        final chave = _acoes.keys.firstWhere(
          (k) => k.toLowerCase() == a.tipo.trim().toLowerCase(),
          orElse: () => a.tipo,
        );
        final d = _acoes.putIfAbsent(chave, _AcaoDraft.new);
        d.selected = true;
        d.qtdCtrl.text = a.quantidade?.toString() ?? '';
        d.detCtrl.text = a.detalhe ?? '';
      }

      for (final e in ex.eventos) {
        _eventos.add(_EventoDraft.fromModel(e));
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _comandanteCtrl.dispose();
    _prefixoCtrl.dispose();
    _placaCtrl.dispose();
    _kmIniCtrl.dispose();
    _kmFimCtrl.dispose();
    _efetivoCtrl.dispose();
    _justDivergenciaCtrl.dispose();
    _obsGeralCtrl.dispose();
    _pendenciasCtrl.dispose();
    _problemasCtrl.dispose();
    for (final d in _acoes.values) {
      d.dispose();
    }
    for (final e in _eventos) {
      e.dispose();
    }
    super.dispose();
  }

  DateTime _normalize(DateTime d) => DateTime(d.year, d.month, d.day);

  String _fmtData(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _pickData() async {
    final hoje = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataServico,
      firstDate: DateTime(hoje.year - 2),
      lastDate: DateTime(hoje.year + 2),
      helpText: 'Data do serviço',
    );
    if (picked != null) setState(() => _dataServico = picked);
  }

  ResumoAuto _buildResumoAuto() {
    final setAssistidas = _visitasFiltradas.map((v) => v.idAssistida).toSet();
    final desc = _visitasFiltradas.where((v) => v.houveDescumprimento).length;

    final planned = _agendaFiltrada.length;
    final realized = _agendaFiltrada
        .where((a) => setAssistidas.contains(a.idAssistida))
        .length;

    return ResumoAuto(
      visitasTotal: _visitasFiltradas.length,
      assistidasUnicas: setAssistidas.length,
      descumprimentos: desc,
      agendaPlanejada: planned,
      agendaRealizada: realized,
      agendaNaoRealizada: (planned - realized) < 0 ? 0 : (planned - realized),
    );
  }

  bool _acoesValidas() {
    final selected = _acoes.entries.where((e) => e.value.selected).toList();
    if (selected.isEmpty) return false;
    if (selected.length == 1 && selected.first.key == kSemAlteracoes) {
      return true;
    }
    // se marcou “sem alterações” junto com outras, remove a contradição
    if (_acoes[kSemAlteracoes]!.selected && selected.length > 1) {
      return true; // ainda deixa salvar; você pode preferir bloquear
    }
    return true;
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_visitasLoaded || !_agendaLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aguarde carregar o resumo automático antes de salvar.',
          ),
        ),
      );
      return;
    }

    if (!_acoesValidas()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione pelo menos uma ação do serviço.'),
        ),
      );
      return;
    }

    if (!_resumoConfere && _justDivergenciaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe a justificativa para divergência do resumo.'),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final dataNorm = _normalize(_dataServico);
      final dataDia = RelatorioServicoDia.formatDia(dataNorm);

      final gu = (_guarnicao ?? '').trim();
      final guKey = RelatorioServicoDia.normalizeGuarnicaoKey(gu);

      final id = '$dataDia|$guKey';
      final now = DateTime.now().millisecondsSinceEpoch;

      final resumo = _buildResumoAuto();

      final acoes = _acoes.entries.where((e) => e.value.selected).map((e) {
        final qtd = int.tryParse(e.value.qtdCtrl.text.trim());
        final det = e.value.detCtrl.text.trim();
        return AcaoServico(
          tipo: e.key,
          quantidade: qtd,
          detalhe: det.isEmpty ? null : det,
        );
      }).toList();

      final eventos = _eventos
          .map((d) => d.toModel(dataNorm))
          .where((e) => e.descricao.trim().isNotEmpty)
          .toList();

      final rel = RelatorioServicoDia(
        id: id,
        criadoEm: now,
        atualizadoEm: now,
        dataServico: dataNorm.millisecondsSinceEpoch,
        dataDia: dataDia,
        guarnicao: gu,
        guarnicaoKey: guKey,
        comandanteGuarnicao: _comandanteCtrl.text.trim(),
        prefixoViatura: _prefixoCtrl.text.trim(),
        placaViatura: _placaCtrl.text.trim().toUpperCase(),
        kmInicial: int.tryParse(_kmIniCtrl.text.trim()),
        kmFinal: int.tryParse(_kmFimCtrl.text.trim()),
        efetivo: _efetivoCtrl.text.trim().isEmpty
            ? null
            : _efetivoCtrl.text.trim(),
        observacoesGerais: _obsGeralCtrl.text.trim().isEmpty
            ? null
            : _obsGeralCtrl.text.trim(),
        pendenciasProximoServico: _pendenciasCtrl.text.trim().isEmpty
            ? null
            : _pendenciasCtrl.text.trim(),
        problemasOperacionais: _problemasCtrl.text.trim().isEmpty
            ? null
            : _problemasCtrl.text.trim(),
        resumoAuto: resumo,
        resumoConfere: _resumoConfere,
        justificativaDivergencia: _resumoConfere
            ? null
            : _justDivergenciaCtrl.text.trim(),
        acoes: acoes,
        eventos: eventos,
      );

      await _relService.salvar(rel);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relatório salvo com sucesso.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Falha ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _buildStep1() {
    final editing = widget.existing != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: editing ? null : _pickData,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Data do serviço *',
              enabled: !editing,
            ),
            child: Text(_fmtData(_dataServico)),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _guarnicao,
          items: kGuarnicoes
              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
              .toList(),
          onChanged: editing ? null : (v) => setState(() => _guarnicao = v),
          decoration: InputDecoration(
            labelText: 'Guarnição *',
            enabled: !editing,
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Selecione.' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _comandanteCtrl,
          decoration: const InputDecoration(
            labelText: 'Comandante da guarnição *',
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe.' : null,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _prefixoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Prefixo da viatura *',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe.' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _placaCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Placa *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe.' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _kmIniCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'KM inicial'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = int.tryParse(v.trim());
                  if (n == null) return 'Inválido.';
                  if (n < 0) return 'Inválido.';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _kmFimCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'KM final'),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = int.tryParse(v.trim());
                  if (n == null) return 'Inválido.';
                  if (n < 0) return 'Inválido.';
                  final ini = int.tryParse(_kmIniCtrl.text.trim());
                  if (ini != null && n < ini) return 'KM final < inicial.';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _efetivoCtrl,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Efetivo (opcional)'),
        ),
      ],
    );
  }

  Widget _buildResumoSection() {
    final dataNorm = _normalize(_dataServico);
    final gu = (_guarnicao ?? '').trim();
    final guKey = RelatorioServicoDia.normalizeGuarnicaoKey(gu);

    if (gu.isEmpty) {
      _visitasLoaded = false;
      _agendaLoaded = false;
      return const Text(
        'Selecione a guarnição na etapa 1 para carregar o resumo.',
        style: TextStyle(color: EvaColors.textMuted),
      );
    }

    // Agenda primeiro (stream já filtrado por dia/gu); visitas por dentro.
    return StreamBuilder<List<AgendaPlanejada>>(
      stream: _streamAgenda(dataNorm, gu),
      builder: (context, agendaSnap) {
        _agendaFiltrada = agendaSnap.data ?? [];
        _agendaLoaded = agendaSnap.hasData;

        return StreamBuilder<List<Visita>>(
          stream: _streamVisitasDoDia(dataNorm),
          builder: (context, snap) {
            final all = snap.data ?? [];
            _visitasFiltradas = all.where((v) {
              final vKey = RelatorioServicoDia.normalizeGuarnicaoKeyFromAny(
                v.guarnicao,
              );
              return _sameDay(v.dataHora, dataNorm) && vKey == guKey;
            }).toList();
            _visitasLoaded = snap.hasData;

            if (!_visitasLoaded || !_agendaLoaded) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final r = _buildResumoAuto();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Numero(
                        valor: '${r.visitasTotal}',
                        rotulo: 'Visitas',
                        fundo: EvaColors.primarySoft,
                        cor: EvaColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Numero(
                        valor: '${r.descumprimentos}',
                        rotulo: 'Descumpr.',
                        fundo: r.descumprimentos > 0
                            ? EvaColors.dangerSoft
                            : EvaColors.neutralSoft,
                        cor: r.descumprimentos > 0
                            ? EvaColors.danger
                            : EvaColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _Numero(
                        valor: '${r.agendaRealizada}/${r.agendaPlanejada}',
                        rotulo: 'Agenda',
                        fundo: EvaColors.successSoft,
                        cor: EvaColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${r.assistidasUnicas} assistidas atendidas · '
                  '${r.agendaNaoRealizada} ponto(s) da agenda não realizado(s)',
                  style: const TextStyle(
                    fontSize: 13,
                    color: EvaColors.textMuted,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStep2() {
    final marcadas = _acoes.values.where((d) => d.selected).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EvaSectionCard(
          titulo: 'Resumo automático',
          icone: Icons.insights_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildResumoSection(),
              const SizedBox(height: 8),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _resumoConfere,
                  onChanged: (v) => setState(() => _resumoConfere = v),
                  title: const Text(
                    'O resumo confere com o serviço?',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Se não conferir, explique a diferença.',
                  ),
                ),
              ),
              if (!_resumoConfere)
                TextFormField(
                  controller: _justDivergenciaCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Justificativa da divergência *',
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        EvaSectionTitle(
          'Ações do serviço',
          trailing: EvaBadge(
            '$marcadas marcada${marcadas == 1 ? '' : 's'}',
            tom: marcadas > 0 ? EvaTom.roxo : EvaTom.neutro,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Marque o que foi feito. Quantidade e detalhe são opcionais.',
          style: TextStyle(fontSize: 13, color: EvaColors.textMuted),
        ),
        const SizedBox(height: 8),
        for (final tipo in _acoes.keys.toList()) _acaoTile(tipo),
      ],
    );
  }

  Widget _acaoTile(String tipo) {
    final d = _acoes[tipo]!;
    final marcada = d.selected;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: marcada ? EvaColors.primarySoft : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: marcada ? EvaColors.primary : EvaColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            CheckboxListTile(
              value: marcada,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.only(left: 4, right: 12),
              title: Text(
                tipo,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: marcada ? FontWeight.w700 : FontWeight.w500,
                  color: EvaColors.text,
                ),
              ),
              onChanged: (v) {
                setState(() {
                  d.selected = v == true;
                  if (!d.selected) {
                    d.qtdCtrl.clear();
                    d.detCtrl.clear();
                  } else if (tipo != kSemAlteracoes) {
                    // Marcou outra ação: "sem alterações" deixa de valer.
                    _acoes[kSemAlteracoes]?.selected = false;
                  }
                });
              },
            ),
            if (marcada)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 90,
                      child: TextFormField(
                        controller: d.qtdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qtd',
                          isDense: true,
                          fillColor: Colors.white,
                        ),
                        validator: (v) {
                          if (!d.selected) return null;
                          if (v == null || v.trim().isEmpty) return null;
                          final n = int.tryParse(v.trim());
                          if (n == null || n < 0) return 'Inválido.';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: d.detCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Detalhe',
                          isDense: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Lista de tipos incluindo o valor atual, se ele vier de um relatório
  /// antigo com outra grafia (evita erro ao abrir para edição).
  List<String> _tiposEventoCom(String? atual) {
    if (atual == null || kTiposEvento.contains(atual)) return kTiposEvento;
    return [...kTiposEvento, atual];
  }

  void _addEvento() {
    setState(() => _eventos.add(_EventoDraft()));
  }

  void _removeEvento(int idx) {
    final e = _eventos.removeAt(idx);
    e.dispose();
    setState(() {});
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Selecione o horário',
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EvaSectionTitle(
          'Eventos excepcionais',
          trailing: TextButton.icon(
            onPressed: _addEvento,
            icon: const Icon(Icons.add),
            label: const Text('Adicionar'),
          ),
        ),
        const SizedBox(height: 4),
        if (_eventos.isEmpty)
          const Text(
            'Apoio ao COPOM, manutenção de viatura, palestra... (opcional)',
            style: TextStyle(fontSize: 13, color: EvaColors.textMuted),
          ),

        for (int i = 0; i < _eventos.length; i++)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EvaColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _eventos[i].tipo,
                          items: _tiposEventoCom(_eventos[i].tipo)
                              .map(
                                (t) =>
                                    DropdownMenuItem(value: t, child: Text(t)),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _eventos[i].tipo = v),
                          decoration: const InputDecoration(labelText: 'Tipo'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        onPressed: () => _removeEvento(i),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remover',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final t = await _pickTime(
                              _eventos[i].inicio ?? TimeOfDay.now(),
                            );
                            if (t != null)
                              setState(() => _eventos[i].inicio = t);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Início (opcional)',
                            ),
                            child: Text(_eventos[i].inicioText),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final t = await _pickTime(
                              _eventos[i].fim ?? TimeOfDay.now(),
                            );
                            if (t != null) setState(() => _eventos[i].fim = t);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fim (opcional)',
                            ),
                            child: Text(_eventos[i].fimText),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _eventos[i].descCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 20),
        const EvaSectionTitle('Observações finais'),
        const SizedBox(height: 10),
        TextFormField(
          controller: _obsGeralCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Observações gerais (opcional)',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _pendenciasCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Pendências para o próximo serviço (opcional)',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _problemasCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Problemas operacionais (opcional)',
          ),
        ),
      ],
    );
  }

  void _continue() {
    if (_step < 2) {
      if (!_formKey.currentState!.validate()) return;
      setState(() => _step += 1);
      _irParaTopo();
      return;
    }
    _salvar();
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step -= 1);
    _irParaTopo();
  }

  void _irParaTopo() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  static const _etapas = [
    ('Serviço', 'Guarnição, viatura e efetivo'),
    ('Resumo e ações', 'Confira o resumo e marque as ações'),
    ('Encerramento', 'Eventos, pendências e problemas'),
  ];

  @override
  Widget build(BuildContext context) {
    final (titulo, subtitulo) = _etapas[_step];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Relatório do dia' : 'Editar relatório',
        ),
      ),
      body: Form(
        key: _formKey,
        child: AbsorbPointer(
          absorbing: _salvando,
          child: Column(
            children: [
              // Progresso das etapas
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    for (var i = 0; i < _etapas.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 6,
                          decoration: BoxDecoration(
                            color: i <= _step
                                ? EvaColors.primary
                                : EvaColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titulo,
                            style: const TextStyle(
                              fontFamily: AppTheme.fontHeading,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: EvaColors.text,
                            ),
                          ),
                          Text(
                            subtitulo,
                            style: const TextStyle(
                              fontSize: 13,
                              color: EvaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    EvaBadge('Etapa ${_step + 1} de 3', tom: EvaTom.roxo),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  // As três etapas ficam montadas (como no Stepper antigo),
                  // para a validação e o resumo continuarem funcionando.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Offstage(offstage: _step != 0, child: _buildStep1()),
                      Offstage(offstage: _step != 1, child: _buildStep2()),
                      Offstage(offstage: _step != 2, child: _buildStep3()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: EvaColors.border)),
          ),
          child: Row(
            children: [
              if (_step > 0) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _salvando ? null : _back,
                    child: const Text('Voltar'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _salvando ? null : _continue,
                  icon: _salvando
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _step < 2 ? Icons.arrow_forward : Icons.save_outlined,
                        ),
                  label: Text(_step < 2 ? 'Continuar' : 'Salvar relatório'),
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
  final String valor;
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor,
            style: TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: cor,
            ),
          ),
          Text(
            rotulo,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cor,
            ),
          ),
        ],
      ),
    );
  }
}

class _AcaoDraft {
  bool selected = false;
  final qtdCtrl = TextEditingController();
  final detCtrl = TextEditingController();

  void dispose() {
    qtdCtrl.dispose();
    detCtrl.dispose();
  }
}

class _EventoDraft {
  String? tipo;
  TimeOfDay? inicio;
  TimeOfDay? fim;
  final descCtrl = TextEditingController();

  _EventoDraft();

  _EventoDraft.fromModel(EventoServico e) {
    tipo = e.tipo;
    descCtrl.text = e.descricao;
    // Recupera os horários gravados (antes se perdiam ao editar).
    TimeOfDay? hora(int? ms) => ms == null
        ? null
        : TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(ms));
    inicio = hora(e.inicio);
    fim = hora(e.fim);
  }

  String get inicioText => inicio == null
      ? '—'
      : '${inicio!.hour.toString().padLeft(2, '0')}:${inicio!.minute.toString().padLeft(2, '0')}';
  String get fimText => fim == null
      ? '—'
      : '${fim!.hour.toString().padLeft(2, '0')}:${fim!.minute.toString().padLeft(2, '0')}';

  EventoServico toModel(DateTime dataNorm) {
    int? toEpoch(TimeOfDay? t) {
      if (t == null) return null;
      final dt = DateTime(
        dataNorm.year,
        dataNorm.month,
        dataNorm.day,
        t.hour,
        t.minute,
      );
      return dt.millisecondsSinceEpoch;
    }

    return EventoServico(
      tipo: (tipo ?? 'OUTRAS OCORRÊNCIAS / EXCEÇÕES'),
      descricao: descCtrl.text.trim(),
      inicio: toEpoch(inicio),
      fim: toEpoch(fim),
    );
  }

  void dispose() {
    descCtrl.dispose();
  }
}
