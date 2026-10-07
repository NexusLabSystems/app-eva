import 'package:flutter/material.dart';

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

class _RelatorioServicoDiaFormPageState extends State<RelatorioServicoDiaFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _relService = RelatorioServicoDiaService();
  final _visitaService = VisitaService();
  final _agendaService = AgendaPlanejadaService();

  // Streams do resumo, recriados só quando data/guarnição mudam (criá-los
  // no build() refazia os listeners a cada rebuild do formulário).
  String? _resumoChave;
  Stream<List<Visita>>? _visitasDia$;
  Stream<List<AgendaPlanejada>>? _agendaDia$;

  void _prepararStreamsResumo(DateTime dataNorm, String gu) {
    final chave = '${dataNorm.millisecondsSinceEpoch}|$gu';
    if (chave == _resumoChave) return;
    _resumoChave = chave;
    // Só as visitas do dia (antes: a coleção inteira). A guarnição continua
    // sendo comparada localmente porque o campo tem grafias variadas.
    _visitasDia$ = _visitaService.listarPorDiaGuarnicao(dataNorm, '');
    _agendaDia$ = _agendaService.listarPorDataGuarnicao(dataNorm, gu);
  }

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
      _dataServico =
          DateTime.fromMillisecondsSinceEpoch(ex.dataServico);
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
        final d = _acoes[a.tipo];
        if (d != null) {
          d.selected = true;
          d.qtdCtrl.text = a.quantidade?.toString() ?? '';
          d.detCtrl.text = a.detalhe ?? '';
        }
      }

      for (final e in ex.eventos) {
        _eventos.add(_EventoDraft.fromModel(e));
      }
    }
  }

  @override
  void dispose() {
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
    if (selected.length == 1 &&
        selected.first.key == 'Serviço Normal / Sem alterações') {
      return true;
    }
    // se marcou “sem alterações” junto com outras, remove a contradição
    if (_acoes['Serviço Normal / Sem alterações']!.selected &&
        selected.length > 1) {
      return true; // ainda deixa salvar; você pode preferir bloquear
    }
    return true;
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_visitasLoaded || !_agendaLoaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aguarde carregar o resumo automático antes de salvar.')),
      );
      return;
    }

    if (!_acoesValidas()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos uma ação do serviço.')),
      );
      return;
    }

    if (!_resumoConfere && _justDivergenciaCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe a justificativa para divergência do resumo.')),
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

      final acoes = _acoes.entries
          .where((e) => e.value.selected)
          .map((e) {
            final qtd = int.tryParse(e.value.qtdCtrl.text.trim());
            final det = e.value.detCtrl.text.trim();
            return AcaoServico(
              tipo: e.key,
              quantidade: qtd,
              detalhe: det.isEmpty ? null : det,
            );
          })
          .toList();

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
        efetivo: _efetivoCtrl.text.trim().isEmpty ? null : _efetivoCtrl.text.trim(),
        observacoesGerais:
            _obsGeralCtrl.text.trim().isEmpty ? null : _obsGeralCtrl.text.trim(),
        pendenciasProximoServico:
            _pendenciasCtrl.text.trim().isEmpty ? null : _pendenciasCtrl.text.trim(),
        problemasOperacionais:
            _problemasCtrl.text.trim().isEmpty ? null : _problemasCtrl.text.trim(),
        resumoAuto: resumo,
        resumoConfere: _resumoConfere,
        justificativaDivergencia:
            _resumoConfere ? null : _justDivergenciaCtrl.text.trim(),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao salvar: $e')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _buildStep1() {
    final editing = widget.existing != null;

    return Column(
      children: [
        InkWell(
          onTap: editing ? null : _pickData,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'Data do serviço *',
              border: const OutlineInputBorder(),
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
            border: const OutlineInputBorder(),
            enabled: !editing,
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Selecione.' : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _comandanteCtrl,
          decoration: const InputDecoration(
            labelText: 'Comandante da guarnição *',
            border: OutlineInputBorder(),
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
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe.' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _placaCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Placa *',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe.' : null,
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
                decoration: const InputDecoration(
                  labelText: 'KM inicial',
                  border: OutlineInputBorder(),
                ),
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
                decoration: const InputDecoration(
                  labelText: 'KM final',
                  border: OutlineInputBorder(),
                ),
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
          decoration: const InputDecoration(
            labelText: 'Efetivo (opcional)',
            border: OutlineInputBorder(),
          ),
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
      return const Text('Selecione a guarnição na etapa 1 para carregar o resumo.');
    }

    _prepararStreamsResumo(dataNorm, gu);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Visitas do dia (filtro de guarnição local)
        StreamBuilder<List<Visita>>(
          stream: _visitasDia$,
          builder: (context, snap) {
            final all = snap.data ?? [];

            final visitas = all.where((v) {
              final sameDay = _sameDay(v.dataHora, dataNorm);
              final vKey = RelatorioServicoDia.normalizeGuarnicaoKeyFromAny(v.guarnicao);
              return sameDay && vKey == guKey;
            }).toList();

            _visitasFiltradas = visitas;
            _visitasLoaded = snap.hasData;

            final resumoParcial = _agendaLoaded ? _buildResumoAuto() : null;

            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Resumo automático (app)'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _chip('Visitas', visitas.length.toString()),
                        _chip(
                          'Assistidas únicas',
                          visitas.map((e) => e.idAssistida).toSet().length.toString(),
                        ),
                        _chip(
                          'Descumprimentos',
                          visitas.where((e) => e.houveDescumprimento).length.toString(),
                        ),
                        if (resumoParcial != null) ...[
                          _chip('Agenda planejada', resumoParcial.agendaPlanejada.toString()),
                          _chip('Agenda realizada', resumoParcial.agendaRealizada.toString()),
                          _chip('Agenda não realizada', resumoParcial.agendaNaoRealizada.toString()),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Data: ${_fmtData(dataNorm)} • Guarnição: $gu',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 12),

        // Agenda (stream já filtrado por dia/gu)
        StreamBuilder<List<AgendaPlanejada>>(
          stream: _agendaDia$,
          builder: (context, snap) {
            _agendaFiltrada = snap.data ?? [];
            _agendaLoaded = snap.hasData;

            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.event_note),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        snap.hasData
                            ? 'Agenda carregada: ${_agendaFiltrada.length} ponto(s) planejado(s).'
                            : 'Carregando agenda...',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  static Widget _chip(String label, String value) {
    return Chip(label: Text('$label: $value'));
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildResumoSection(),
        const SizedBox(height: 12),

        SwitchListTile(
          value: _resumoConfere,
          onChanged: (v) => setState(() => _resumoConfere = v),
          title: const Text('Resumo confere com o serviço?'),
          subtitle: const Text('Se não conferir, informe a justificativa.'),
        ),
        if (!_resumoConfere) ...[
          const SizedBox(height: 8),
          TextFormField(
            controller: _justDivergenciaCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Justificativa da divergência *',
              border: OutlineInputBorder(),
            ),
          ),
        ],

        const SizedBox(height: 16),
        const Text('Ações/alterações do serviço (marque e detalhe se necessário)'),
        const SizedBox(height: 8),

        for (final tipo in kAcoes) _acaoTile(tipo),
      ],
    );
  }

  Widget _acaoTile(String tipo) {
    final d = _acoes[tipo]!;
    final enabledDetail = d.selected;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            CheckboxListTile(
              value: d.selected,
              onChanged: (v) {
                setState(() {
                  d.selected = v == true;
                  if (!d.selected) {
                    d.qtdCtrl.clear();
                    d.detCtrl.clear();
                  } else {
                    // se marcou outra ação e “sem alterações” estava selecionada, você pode desmarcar:
                    if (tipo != 'SERVIÇO NORMAL / SEM ALTERAÇÕES RELEVANTES' &&
                        _acoes['SERVIÇO NORMAL / SEM ALTERAÇÕES RELEVANTES']!.selected) {
                      _acoes['SERVIÇO NORMAL / SEM ALTERAÇÕES RELEVANTES']!.selected = false;
                    }
                  }
                });
              },
              title: Text(tipo),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: d.qtdCtrl,
                    enabled: enabledDetail,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Qtd (opcional)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (!enabledDetail) return null;
                      if (v == null || v.trim().isEmpty) return null;
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 0) return 'Inválido.';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: TextFormField(
                    controller: d.detCtrl,
                    enabled: enabledDetail,
                    decoration: const InputDecoration(
                      labelText: 'Detalhe (opcional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
        Row(
          children: [
            const Expanded(child: Text('Eventos excepcionais (opcional)')),
            TextButton.icon(
              onPressed: _addEvento,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (_eventos.isEmpty)
          const Text('Nenhum evento adicionado.'),

        for (int i = 0; i < _eventos.length; i++)
          Card(
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Theme.of(context).dividerColor),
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
                          items: kTiposEvento
                              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                              .toList(),
                          onChanged: (v) => setState(() => _eventos[i].tipo = v),
                          decoration: const InputDecoration(
                            labelText: 'Tipo',
                            border: OutlineInputBorder(),
                          ),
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
                            final t = await _pickTime(_eventos[i].inicio ?? TimeOfDay.now());
                            if (t != null) setState(() => _eventos[i].inicio = t);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Início (opcional)',
                              border: OutlineInputBorder(),
                            ),
                            child: Text(_eventos[i].inicioText),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final t = await _pickTime(_eventos[i].fim ?? TimeOfDay.now());
                            if (t != null) setState(() => _eventos[i].fim = t);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Fim (opcional)',
                              border: OutlineInputBorder(),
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
                    decoration: const InputDecoration(
                      labelText: 'Descrição',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _obsGeralCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Observações gerais (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _pendenciasCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Pendências para o próximo serviço (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _problemasCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Problemas operacionais (opcional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  void _continue() {
    if (_step < 2) {
      if (!_formKey.currentState!.validate()) return;
      setState(() => _step += 1);
      return;
    }
    _salvar();
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step -= 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null
            ? 'Relatório do dia'
            : 'Editar relatório'),
      ),
      body: Form(
        key: _formKey,
        child: AbsorbPointer(
          absorbing: _salvando,
          child: Stepper(
            currentStep: _step,
            onStepContinue: _continue,
            onStepCancel: _back,
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: details.onStepContinue,
                        icon: _salvando
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(_step < 2 ? Icons.arrow_forward : Icons.save_outlined),
                        label: Text(_step < 2 ? 'Continuar' : 'Salvar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: details.onStepCancel,
                          child: const Text('Voltar'),
                        ),
                      ),
                  ],
                ),
              );
            },
            steps: [
              Step(
                title: const Text('Serviço'),
                subtitle: const Text('Guarnição, viatura e efetivo'),
                isActive: _step >= 0,
                content: _buildStep1(),
              ),
              Step(
                title: const Text('Resumo e ações'),
                subtitle: const Text('Resumo automático + checklist'),
                isActive: _step >= 1,
                content: _buildStep2(),
              ),
              Step(
                title: const Text('Exceções e encerramento'),
                subtitle: const Text('Eventos, pendências e problemas'),
                isActive: _step >= 2,
                content: _buildStep3(),
              ),
            ],
          ),
        ),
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

    // inicio/fim virão como epoch; o form preenche via toModel (sem reverter aqui)
  }

  String get inicioText =>
      inicio == null ? '—' : '${inicio!.hour.toString().padLeft(2, '0')}:${inicio!.minute.toString().padLeft(2, '0')}';
  String get fimText =>
      fim == null ? '—' : '${fim!.hour.toString().padLeft(2, '0')}:${fim!.minute.toString().padLeft(2, '0')}';

  EventoServico toModel(DateTime dataNorm) {
    int? toEpoch(TimeOfDay? t) {
      if (t == null) return null;
      final dt = DateTime(dataNorm.year, dataNorm.month, dataNorm.day, t.hour, t.minute);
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
