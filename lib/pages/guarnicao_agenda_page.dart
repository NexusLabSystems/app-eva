import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';
import '../models/agenda_planejada.dart';
import '../models/assistida.dart';
import '../models/tipo_visita.dart';
import '../models/visita.dart';

import '../services/agenda_planejada_service.dart';
import '../services/assistida_service.dart';
import '../services/visita_service.dart';

import 'assistida_detail_page.dart';
import 'visita_form_page.dart';

class GuarnicaoAgendaPage extends StatefulWidget {
  const GuarnicaoAgendaPage({
    super.key,
    this.guarnicaoInicial,
    this.bloquearGuarnicao = false,
  });

  final String? guarnicaoInicial;
  final bool bloquearGuarnicao;

  /// Só para os testes de imagem: o Google Maps não roda fora do celular.
  @visibleForTesting
  static bool semMapaNativo = false;

  @override
  State<GuarnicaoAgendaPage> createState() => _GuarnicaoAgendaPageState();
}

enum _FiltroStatus { todos, pendentes, cumpridos, descumprimento }

class _StatusAssistida {
  final bool cumpridoHoje;
  final bool descumprimentoHoje;
  final DateTime? ultimaVisitaHoje;

  const _StatusAssistida({
    required this.cumpridoHoje,
    required this.descumprimentoHoje,
    required this.ultimaVisitaHoje,
  });

  static const pendente = _StatusAssistida(
    cumpridoHoje: false,
    descumprimentoHoje: false,
    ultimaVisitaHoje: null,
  );

  String get label {
    if (descumprimentoHoje) return 'DESCUMPRIMENTO';
    if (cumpridoHoje) return 'CUMPRIDO';
    return 'PENDENTE';
  }
}

class _GuarnicaoAgendaPageState extends State<GuarnicaoAgendaPage> {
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
  _FiltroStatus _filtroStatus = _FiltroStatus.todos;

  // Cache assistidas
  final Map<String, Assistida?> _assistidaCache = {};
  final Set<String> _assistidasCarregando = {};

  GoogleMapController? _mapController;
  bool _mostrarMapa = false;

  // Streams guardados: só são refeitos quando muda a data ou a guarnição.
  late Stream<List<AgendaPlanejada>> _agendaStream;
  late Stream<List<Visita>> _visitasStream;

  void _atualizarStreams() {
    final data = _dateOnly(_dataSelecionada);
    _agendaStream = _agendaService.listarPorDataGuarnicao(
      data,
      _guarnicaoSelecionada,
    );
    _visitasStream = _visitaService.listarPorDiaGuarnicao(
      data,
      _guarnicaoSelecionada,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.guarnicaoInicial != null &&
        _guarnicoes.contains(widget.guarnicaoInicial)) {
      _guarnicaoSelecionada = widget.guarnicaoInicial!;
    }
    _dataSelecionada = _dateOnly(DateTime.now());
    _atualizarStreams();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  String _formatarHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _selecionarData() async {
    final data = await showDatePicker(
      context: context,
      initialDate: _dateOnly(_dataSelecionada),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (data == null) return;

    setState(() {
      _dataSelecionada = _dateOnly(data);
      _atualizarStreams();
    });
  }

  void _precarregarAssistidas(List<AgendaPlanejada> pontos) {
    for (final p in pontos) {
      final idA = (p.idAssistida).trim();
      if (idA.isEmpty) continue;

      if (_assistidaCache.containsKey(idA)) continue;
      if (_assistidasCarregando.contains(idA)) continue;

      _assistidasCarregando.add(idA);

      _assistidaService
          .buscarPorId(idA)
          .then((assistida) {
            if (!mounted) return;
            setState(() {
              _assistidaCache[idA] = assistida;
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

  Map<String, _StatusAssistida> _statusPorAssistida(List<Visita> visitas) {
    final porId = <String, List<Visita>>{};
    for (final v in visitas) {
      final id = (v.idAssistida).trim();
      if (id.isEmpty) continue;
      porId.putIfAbsent(id, () => []).add(v);
    }

    final map = <String, _StatusAssistida>{};
    porId.forEach((id, lista) {
      lista.sort((a, b) => a.dataHora.compareTo(b.dataHora));
      final ultima = lista.isNotEmpty ? lista.last.dataHora : null;
      final temDesc = lista.any((v) => v.houveDescumprimento);

      map[id] = _StatusAssistida(
        cumpridoHoje: lista.isNotEmpty && !temDesc,
        descumprimentoHoje: temDesc,
        ultimaVisitaHoje: ultima,
      );
    });

    return map;
  }

  bool _passaFiltros({
    required AgendaPlanejada ponto,
    required Assistida? assistida,
    required _StatusAssistida status,
  }) {
    // status
    switch (_filtroStatus) {
      case _FiltroStatus.pendentes:
        if (status.cumpridoHoje || status.descumprimentoHoje) return false;
        break;
      case _FiltroStatus.cumpridos:
        if (!status.cumpridoHoje || status.descumprimentoHoje) return false;
        break;
      case _FiltroStatus.descumprimento:
        if (!status.descumprimentoHoje) return false;
        break;
      case _FiltroStatus.todos:
        break;
    }

    // se ainda não carregou assistida
    if (assistida == null) {
      if (_filtroRisco != null) return false;
      if (_busca.trim().isNotEmpty) return false;
      return true;
    }

    // inativas
    final inativa = assistida.ativa == false;
    if (!_mostrarInativas && inativa) return false;

    // risco
    if (_filtroRisco != null) {
      final r = (assistida.grauRisco ?? '').trim().toLowerCase();
      if (r != _filtroRisco!.toLowerCase()) return false;
    }

    // busca
    final q = _busca.trim().toLowerCase();
    if (q.isNotEmpty) {
      final nome = '${assistida.nomeCompleto} ${assistida.nomeSocial ?? ''}'
          .toLowerCase();
      final bairro = (assistida.bairro ?? '').toLowerCase();
      final cidade = (assistida.cidade ?? '').toLowerCase();
      final proc = (assistida.numeroProcesso ?? '').toLowerCase();

      final ok =
          nome.contains(q) ||
          bairro.contains(q) ||
          cidade.contains(q) ||
          proc.contains(q);

      if (!ok) return false;
    }

    return true;
  }

  void _abrirAssistida(Assistida assistida) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssistidaDetailPage(assistida: assistida),
      ),
    );
  }

  void _registrarVisita(Assistida assistida, TipoVisita? tipo) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VisitaFormPage(
          assistida: assistida,
          tipoInicial: tipo ?? TipoVisita.presencial,
        ),
      ),
    );
  }

  LatLngBounds _boundsFrom(List<LatLng> list) {
    double? minLat, maxLat, minLng, maxLng;
    for (final p in list) {
      minLat = minLat == null
          ? p.latitude
          : (p.latitude < minLat ? p.latitude : minLat);
      maxLat = maxLat == null
          ? p.latitude
          : (p.latitude > maxLat ? p.latitude : maxLat);
      minLng = minLng == null
          ? p.longitude
          : (p.longitude < minLng ? p.longitude : minLng);
      maxLng = maxLng == null
          ? p.longitude
          : (p.longitude > maxLng ? p.longitude : maxLng);
    }
    return LatLngBounds(
      southwest: LatLng(minLat ?? 0, minLng ?? 0),
      northeast: LatLng(maxLat ?? 0, maxLng ?? 0),
    );
  }

  // ===== UI: filtros em LISTA (modal) =====

  Future<void> _abrirFiltros() async {
    // snapshot local para só aplicar ao confirmar
    String? riscoTemp = _filtroRisco;
    _FiltroStatus statusTemp = _filtroStatus;
    bool inativasTemp = _mostrarInativas;

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filtros',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),

                      // RISCO (lista)
                      Text(
                        'Grau de risco',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      RadioListTile<String?>(
                        value: null,
                        groupValue: riscoTemp,
                        title: const Text('Todos'),
                        onChanged: (v) => setModal(() => riscoTemp = v),
                      ),
                      RadioListTile<String?>(
                        value: 'Baixo',
                        groupValue: riscoTemp,
                        title: const Text('Baixo'),
                        onChanged: (v) => setModal(() => riscoTemp = v),
                      ),
                      RadioListTile<String?>(
                        value: 'Médio',
                        groupValue: riscoTemp,
                        title: const Text('Médio'),
                        onChanged: (v) => setModal(() => riscoTemp = v),
                      ),
                      RadioListTile<String?>(
                        value: 'Alto',
                        groupValue: riscoTemp,
                        title: const Text('Alto'),
                        onChanged: (v) => setModal(() => riscoTemp = v),
                      ),
                      const Divider(height: 24),

                      // STATUS (lista)
                      Text(
                        'Status',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      RadioListTile<_FiltroStatus>(
                        value: _FiltroStatus.todos,
                        groupValue: statusTemp,
                        title: const Text('Todos'),
                        onChanged: (v) => setModal(() => statusTemp = v!),
                      ),
                      RadioListTile<_FiltroStatus>(
                        value: _FiltroStatus.pendentes,
                        groupValue: statusTemp,
                        title: const Text('Pendentes'),
                        onChanged: (v) => setModal(() => statusTemp = v!),
                      ),
                      RadioListTile<_FiltroStatus>(
                        value: _FiltroStatus.cumpridos,
                        groupValue: statusTemp,
                        title: const Text('Cumpridos'),
                        onChanged: (v) => setModal(() => statusTemp = v!),
                      ),
                      RadioListTile<_FiltroStatus>(
                        value: _FiltroStatus.descumprimento,
                        groupValue: statusTemp,
                        title: const Text('Descumprimento'),
                        onChanged: (v) => setModal(() => statusTemp = v!),
                      ),
                      const Divider(height: 24),

                      // INATIVAS (switch)
                      SwitchListTile(
                        value: inativasTemp,
                        onChanged: (v) => setModal(() => inativasTemp = v),
                        title: const Text('Mostrar assistidas inativas'),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                // limpar tudo
                                setModal(() {
                                  riscoTemp = null;
                                  statusTemp = _FiltroStatus.todos;
                                  inativasTemp = false;
                                });
                              },
                              child: const Text('Limpar'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                                setState(() {
                                  _filtroRisco = riscoTemp;
                                  _filtroStatus = statusTemp;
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
            );
          },
        );
      },
    );
  }

  void _trocarGuarnicao(String g) {
    if (g == _guarnicaoSelecionada) return;
    setState(() {
      _guarnicaoSelecionada = g;
      _atualizarStreams();
    });
  }

  void _alternarFiltroStatus(_FiltroStatus f) {
    setState(() {
      _filtroStatus = _filtroStatus == f ? _FiltroStatus.todos : f;
    });
  }

  bool get _temFiltroExtra => _filtroRisco != null || _mostrarInativas;

  String _tituloData() {
    final hoje = _dateOnly(DateTime.now());
    final d = _dateOnly(_dataSelecionada);
    if (d == hoje) return 'Hoje, ${_formatarData(d)}';
    if (d == hoje.subtract(const Duration(days: 1))) {
      return 'Ontem, ${_formatarData(d)}';
    }
    if (d == hoje.add(const Duration(days: 1))) {
      return 'Amanhã, ${_formatarData(d)}';
    }
    return _formatarData(d);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda do dia'),
        actions: [
          IconButton(
            tooltip: 'Selecionar data',
            onPressed: _selecionarData,
            icon: const Icon(Icons.calendar_month_outlined),
          ),
        ],
      ),
      body: StreamBuilder<List<AgendaPlanejada>>(
        stream: _agendaStream,
        builder: (context, agendaSnap) {
          if (agendaSnap.hasError) {
            return EvaEmptyState(
              icone: Icons.error_outline,
              titulo: 'Erro ao carregar a agenda',
              texto: '${agendaSnap.error}',
            );
          }
          if (!agendaSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final pontos = agendaSnap.data!;
          _precarregarAssistidas(pontos);

          return StreamBuilder<List<Visita>>(
            stream: _visitasStream,
            builder: (context, visitasSnap) {
              if (visitasSnap.hasError) {
                return EvaEmptyState(
                  icone: Icons.error_outline,
                  titulo: 'Erro ao carregar as visitas do dia',
                  texto: '${visitasSnap.error}',
                );
              }
              if (!visitasSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final visitasDia = visitasSnap.data!;
              final statusMap = _statusPorAssistida(visitasDia);

              // métricas
              int cumpridos = 0;
              int desc = 0;
              for (final p in pontos) {
                final st =
                    statusMap[p.idAssistida] ?? _StatusAssistida.pendente;
                if (st.descumprimentoHoje) desc++;
                if (st.cumpridoHoje) cumpridos++;
              }
              final pendentes = pontos.length - cumpridos - desc;

              // filtra
              final pontosVisiveis = <AgendaPlanejada>[];
              for (final p in pontos) {
                final a = _assistidaCache[p.idAssistida];
                final st =
                    statusMap[p.idAssistida] ?? _StatusAssistida.pendente;
                if (_passaFiltros(ponto: p, assistida: a, status: st)) {
                  pontosVisiveis.add(p);
                }
              }

              // mapa (rota planejada)
              final pontosRota = <LatLng>[];
              final markers = <Marker>{};

              for (int i = 0; i < pontos.length; i++) {
                final p = pontos[i];
                final a = _assistidaCache[p.idAssistida];
                if (a == null || !a.temLocalizacao) continue;

                final pos = LatLng(a.latitude!, a.longitude!);
                pontosRota.add(pos);

                markers.add(
                  Marker(
                    markerId: MarkerId('planejado_${p.idAssistida}_$i'),
                    position: pos,
                    infoWindow: InfoWindow(
                      title: '${a.nomeSocial ?? "Assistida"} (Ordem ${i + 1})',
                      snippet: [
                        if ((a.bairro ?? '').trim().isNotEmpty)
                          'Bairro: ${a.bairro}',
                        if ((a.cidade ?? '').trim().isNotEmpty)
                          'Cidade: ${a.cidade}',
                      ].join(' • '),
                    ),
                    onTap: () => _abrirAssistida(a),
                  ),
                );
              }

              final polylines = <Polyline>{};
              if (pontosRota.length >= 2) {
                polylines.add(
                  Polyline(
                    polylineId: const PolylineId('rota_planejada'),
                    points: pontosRota,
                    width: 4,
                    color: EvaColors.primary,
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // data
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _tituloData(),
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontHeading,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: EvaColors.text,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _selecionarData,
                                icon: const Icon(
                                  Icons.edit_calendar_outlined,
                                  size: 18,
                                ),
                                label: const Text('Trocar'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // guarnições
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final g in _guarnicoes)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(g.replaceFirst('PMP ', '')),
                                      selected: g == _guarnicaoSelecionada,
                                      showCheckmark: false,
                                      onSelected: widget.bloquearGuarnicao
                                          ? null
                                          : (_) => _trocarGuarnicao(g),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // resumo
                          Row(
                            children: [
                              Expanded(
                                child: _ResumoBox(
                                  valor: pendentes,
                                  rotulo: 'Pendentes',
                                  tom: EvaTom.alerta,
                                  ativo:
                                      _filtroStatus == _FiltroStatus.pendentes,
                                  onTap: () => _alternarFiltroStatus(
                                    _FiltroStatus.pendentes,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ResumoBox(
                                  valor: cumpridos,
                                  rotulo: 'Cumpridas',
                                  tom: EvaTom.sucesso,
                                  ativo:
                                      _filtroStatus == _FiltroStatus.cumpridos,
                                  onTap: () => _alternarFiltroStatus(
                                    _FiltroStatus.cumpridos,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ResumoBox(
                                  valor: desc,
                                  rotulo: 'Descumpr.',
                                  tom: EvaTom.perigo,
                                  ativo:
                                      _filtroStatus ==
                                      _FiltroStatus.descumprimento,
                                  onTap: () => _alternarFiltroStatus(
                                    _FiltroStatus.descumprimento,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // busca + filtros
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  onChanged: (v) => setState(() => _busca = v),
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.search),
                                    hintText: 'Buscar nome, bairro ou processo',
                                    isDense: true,
                                    suffixIcon: (_busca.trim().isEmpty)
                                        ? null
                                        : IconButton(
                                            tooltip: 'Limpar busca',
                                            onPressed: () =>
                                                setState(() => _busca = ''),
                                            icon: const Icon(Icons.close),
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Badge(
                                isLabelVisible: _temFiltroExtra,
                                smallSize: 10,
                                backgroundColor: EvaColors.danger,
                                child: IconButton.outlined(
                                  tooltip: 'Filtros',
                                  onPressed: _abrirFiltros,
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    side: const BorderSide(
                                      color: EvaColors.border,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(Icons.tune),
                                ),
                              ),
                            ],
                          ),

                          // mapa
                          if (pontosRota.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: EvaSectionTitle(
                                    'Rota (${pontosRota.length} pontos)',
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(
                                    () => _mostrarMapa = !_mostrarMapa,
                                  ),
                                  child: Text(
                                    _mostrarMapa ? 'Ocultar mapa' : 'Ver mapa',
                                  ),
                                ),
                              ],
                            ),
                            if (_mostrarMapa)
                              SizedBox(
                                height: 220,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: GuarnicaoAgendaPage.semMapaNativo
                                      ? const ColoredBox(
                                          color: EvaColors.surface,
                                          child: Center(
                                            child: Icon(
                                              Icons.map_outlined,
                                              size: 40,
                                              color: EvaColors.textMuted,
                                            ),
                                          ),
                                        )
                                      : GoogleMap(
                                          initialCameraPosition: CameraPosition(
                                            target: pontosRota.first,
                                            zoom: 13,
                                          ),
                                          markers: markers,
                                          polylines: polylines,
                                          onMapCreated: (controller) {
                                            _mapController = controller;
                                            if (pontosRota.length >= 2) {
                                              final b = _boundsFrom(pontosRota);
                                              Future.delayed(
                                                const Duration(
                                                  milliseconds: 250,
                                                ),
                                                () {
                                                  _mapController?.animateCamera(
                                                    CameraUpdate.newLatLngBounds(
                                                      b,
                                                      60,
                                                    ),
                                                  );
                                                },
                                              );
                                            }
                                          },
                                          zoomControlsEnabled: true,
                                          myLocationEnabled: false,
                                          myLocationButtonEnabled: false,
                                        ),
                                ),
                              ),
                          ],
                          const SizedBox(height: 14),
                          EvaSectionTitle(
                            _filtroStatus == _FiltroStatus.todos &&
                                    _busca.trim().isEmpty &&
                                    !_temFiltroExtra
                                ? 'Roteiro (${pontos.length})'
                                : 'Roteiro (${pontosVisiveis.length} de ${pontos.length})',
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (pontos.isEmpty)
                    SliverToBoxAdapter(
                      child: EvaEmptyState(
                        icone: Icons.event_busy_outlined,
                        titulo: 'Nada planejado',
                        texto:
                            'Nenhuma agenda para $_guarnicaoSelecionada '
                            'em ${_formatarData(_dataSelecionada)}.',
                      ),
                    )
                  else if (pontosVisiveis.isEmpty)
                    const SliverToBoxAdapter(
                      child: EvaEmptyState(
                        icone: Icons.filter_alt_off_outlined,
                        titulo: 'Nenhum item com esses filtros',
                      ),
                    ),

                  // lista planejada
                  SliverList.separated(
                    itemCount: pontosVisiveis.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final ponto = pontosVisiveis[index];
                      final assistida = _assistidaCache[ponto.idAssistida];
                      final st =
                          statusMap[ponto.idAssistida] ??
                          _StatusAssistida.pendente;
                      final carregando =
                          !_assistidaCache.containsKey(ponto.idAssistida) ||
                          _assistidasCarregando.contains(ponto.idAssistida);

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _CartaoAgenda(
                          ordem: pontos.indexOf(ponto) + 1,
                          ponto: ponto,
                          assistida: assistida,
                          status: st,
                          carregando: carregando,
                          hora: st.ultimaVisitaHoje == null
                              ? null
                              : _formatarHora(st.ultimaVisitaHoje!),
                          onAbrir: assistida == null
                              ? null
                              : () => _abrirAssistida(assistida),
                          onRegistrar: assistida == null
                              ? null
                              : () => _registrarVisita(assistida, ponto.tipo),
                        ),
                      );
                    },
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ResumoBox extends StatelessWidget {
  final int valor;
  final String rotulo;
  final EvaTom tom;
  final bool ativo;
  final VoidCallback onTap;

  const _ResumoBox({
    required this.valor,
    required this.rotulo,
    required this.tom,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (fundo, cor) = switch (tom) {
      EvaTom.sucesso => (EvaColors.successSoft, EvaColors.success),
      EvaTom.perigo => (EvaColors.dangerSoft, EvaColors.danger),
      _ => (EvaColors.warningSoft, EvaColors.warning),
    };
    return Semantics(
      button: true,
      selected: ativo,
      label: 'Filtrar $rotulo',
      child: Material(
        color: fundo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: ativo ? cor : Colors.transparent, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$valor',
                  style: TextStyle(
                    fontFamily: AppTheme.fontHeading,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: cor,
                  ),
                ),
                Text(
                  rotulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartaoAgenda extends StatelessWidget {
  final int ordem;
  final AgendaPlanejada ponto;
  final Assistida? assistida;
  final _StatusAssistida status;
  final bool carregando;
  final String? hora;
  final VoidCallback? onAbrir;
  final VoidCallback? onRegistrar;

  const _CartaoAgenda({
    required this.ordem,
    required this.ponto,
    required this.assistida,
    required this.status,
    required this.carregando,
    required this.hora,
    required this.onAbrir,
    required this.onRegistrar,
  });

  @override
  Widget build(BuildContext context) {
    final a = assistida;
    final titulo =
        (a?.nomeCompleto ??
                (carregando ? 'Carregando assistida...' : 'Assistida'))
            .trim();
    final endereco = [
      if ((a?.logradouro ?? '').trim().isNotEmpty)
        [
          a!.logradouro!.trim(),
          if ((a.numero ?? '').trim().isNotEmpty) a.numero!.trim(),
        ].join(', '),
      if ((a?.bairro ?? '').trim().isNotEmpty) a!.bairro!.trim(),
    ].join(' · ');
    final proc = (a?.numeroProcesso ?? '').trim();
    final obs = (ponto.observacoes ?? '').trim();

    final EvaBadge statusBadge;
    if (status.descumprimentoHoje) {
      statusBadge = const EvaBadge(
        'Descumprimento',
        tom: EvaTom.perigo,
        icone: Icons.warning_amber_rounded,
      );
    } else if (status.cumpridoHoje) {
      statusBadge = EvaBadge(
        hora == null ? 'Cumprida' : 'Cumprida $hora',
        tom: EvaTom.sucesso,
        icone: Icons.check_circle_outline,
      );
    } else {
      statusBadge = const EvaBadge('Pendente', tom: EvaTom.alerta);
    }

    final feito = status.cumpridoHoje || status.descumprimentoHoje;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EvaColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: feito ? EvaColors.neutralSoft : EvaColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$ordem',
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
                      titulo,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: EvaColors.text,
                      ),
                    ),
                    if (endereco.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        endereco,
                        style: const TextStyle(
                          fontSize: 13,
                          color: EvaColors.textMuted,
                        ),
                      ),
                    ],
                    if (proc.isNotEmpty)
                      Text(
                        'Processo $proc',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: EvaColors.textMuted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        statusBadge,
                        if (ponto.tipo != null)
                          EvaBadge(
                            ponto.tipo!.valor,
                            tom: EvaTom.roxo,
                            icone: ponto.tipo!.icone,
                          ),
                        if (!carregando && a != null)
                          EvaBadge.risco(a.grauRisco),
                        if (a?.ativa == false) const EvaBadge('Inativa'),
                      ],
                    ),
                    if (obs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Obs.: $obs',
                        style: const TextStyle(
                          fontSize: 13,
                          color: EvaColors.text,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onAbrir,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('Ver ficha'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: feito
                    ? OutlinedButton.icon(
                        onPressed: onRegistrar,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Novo registro'),
                      )
                    : FilledButton.icon(
                        onPressed: onRegistrar,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Registrar'),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
