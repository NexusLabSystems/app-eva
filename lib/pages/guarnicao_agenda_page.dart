import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/agenda_planejada.dart';
import '../models/assistida.dart';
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

  static const LatLng _posicaoInicial = LatLng(-9.754, -36.661); // Arapiraca/AL

  @override
  void initState() {
    super.initState();
    if (widget.guarnicaoInicial != null &&
        _guarnicoes.contains(widget.guarnicaoInicial)) {
      _guarnicaoSelecionada = widget.guarnicaoInicial!;
    }
    _dataSelecionada = _dateOnly(DateTime.now());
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
    });
  }

  void _precarregarAssistidas(List<AgendaPlanejada> pontos) {
    for (final p in pontos) {
      final idA = (p.idAssistida).trim();
      if (idA.isEmpty) continue;

      if (_assistidaCache.containsKey(idA)) continue;
      if (_assistidasCarregando.contains(idA)) continue;

      _assistidasCarregando.add(idA);

      _assistidaService.buscarPorId(idA).then((assistida) {
        if (!mounted) return;
        setState(() {
          _assistidaCache[idA] = assistida;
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
      final r = (assistida.grauRisco ?? '').trim();
      if (r != _filtroRisco) return false;
    }

    // busca
    final q = _busca.trim().toLowerCase();
    if (q.isNotEmpty) {
      final nome = (assistida.nomeSocial ?? '').toLowerCase();
      final bairro = (assistida.bairro ?? '').toLowerCase();
      final cidade = (assistida.cidade ?? '').toLowerCase();
      final proc = (assistida.numeroProcesso ?? '').toLowerCase();

      final ok = nome.contains(q) ||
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

  void _registrarVisita(Assistida assistida) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VisitaFormPage(assistida: assistida),
      ),
    );
  }

  LatLngBounds _boundsFrom(List<LatLng> list) {
    double? minLat, maxLat, minLng, maxLng;
    for (final p in list) {
      minLat = minLat == null ? p.latitude : (p.latitude < minLat ? p.latitude : minLat);
      maxLat = maxLat == null ? p.latitude : (p.latitude > maxLat ? p.latitude : maxLat);
      minLng = minLng == null ? p.longitude : (p.longitude < minLng ? p.longitude : minLng);
      maxLng = maxLng == null ? p.longitude : (p.longitude > maxLng ? p.longitude : maxLng);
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

  // Status chip com "CUMPRIDO = VERDE"
  Widget _statusChip(_StatusAssistida st) {
    final cs = Theme.of(context).colorScheme;

    late final Color bg;
    late final Color fg;

    if (st.descumprimentoHoje) {
      bg = cs.errorContainer;
      fg = cs.onErrorContainer;
    } else if (st.cumpridoHoje) {
      // pedido: verde quando cumprido
      bg = Colors.green.withOpacity(0.18);
      fg = Colors.green.shade700;
    } else {
      bg = cs.surfaceVariant;
      fg = cs.onSurfaceVariant;
    }

    return Chip(
      label: Text(st.label),
      backgroundColor: bg,
      labelStyle: TextStyle(
        color: fg,
        fontWeight: FontWeight.w800,
        fontSize: 12,
      ),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: cs.outlineVariant),
    );
  }

  // Streams recriados só quando data/guarnição mudam; criá-los no build()
  // refazia os listeners a cada setState.
  String? _streamsChave;
  late Stream<List<AgendaPlanejada>> _agenda$;
  late Stream<List<Visita>> _visitasDia$;

  void _prepararStreams(DateTime data) {
    final chave = '${data.millisecondsSinceEpoch}|$_guarnicaoSelecionada';
    if (chave == _streamsChave) return;
    _streamsChave = chave;
    _agenda$ =
        _agendaService.listarPorDataGuarnicao(data, _guarnicaoSelecionada);
    _visitasDia$ =
        _visitaService.listarPorDiaGuarnicao(data, _guarnicaoSelecionada);
  }

  @override
  Widget build(BuildContext context) {
    final data = _dateOnly(_dataSelecionada);
    _prepararStreams(data);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda da Guarnição'),
        actions: [
          IconButton(
            tooltip: 'Filtros',
            onPressed: _abrirFiltros,
            icon: const Icon(Icons.tune),
          ),
          IconButton(
            tooltip: 'Selecionar data',
            onPressed: _selecionarData,
            icon: const Icon(Icons.calendar_month),
          ),
        ],
      ),
      body: StreamBuilder<List<AgendaPlanejada>>(
        stream: _agenda$,
        builder: (context, agendaSnap) {
          if (agendaSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (agendaSnap.hasError) {
            return Center(
              child: Text('Erro ao carregar agenda planejada: ${agendaSnap.error}'),
            );
          }

          final pontos = agendaSnap.data ?? [];
          _precarregarAssistidas(pontos);

          return StreamBuilder<List<Visita>>(
            stream: _visitasDia$,
            builder: (context, visitasSnap) {
              if (visitasSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (visitasSnap.hasError) {
                return Center(
                  child: Text('Erro ao carregar visitas do dia: ${visitasSnap.error}'),
                );
              }

              final visitasDia = visitasSnap.data ?? [];
              final statusMap = _statusPorAssistida(visitasDia);

              // métricas
              int cumpridos = 0;
              int desc = 0;
              for (final p in pontos) {
                final st = statusMap[p.idAssistida] ?? _StatusAssistida.pendente;
                if (st.descumprimentoHoje) desc++;
                if (st.cumpridoHoje) cumpridos++;
              }
              final pendentes = pontos.length - cumpridos - desc;

              // filtra
              final pontosVisiveis = <AgendaPlanejada>[];
              for (final p in pontos) {
                final a = _assistidaCache[p.idAssistida];
                final st = statusMap[p.idAssistida] ?? _StatusAssistida.pendente;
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
                if (a?.latitude == null || a?.longitude == null) continue;

                final pos = LatLng(a!.latitude!, a.longitude!);
                pontosRota.add(pos);

                markers.add(
                  Marker(
                    markerId: MarkerId('planejado_${p.idAssistida}_$i'),
                    position: pos,
                    infoWindow: InfoWindow(
                      title: '${a.nomeSocial ?? "Assistida"} (Ordem ${i + 1})',
                      snippet: [
                        if ((a.bairro ?? '').trim().isNotEmpty) 'Bairro: ${a.bairro}',
                        if ((a.cidade ?? '').trim().isNotEmpty) 'Cidade: ${a.cidade}',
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
                  ),
                );
              }

              final cs = Theme.of(context).colorScheme;

              return SafeArea(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // data + guarnição
                            Row(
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
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    items: _guarnicoes
                                        .map(
                                          (g) => DropdownMenuItem<String>(
                                            value: g,
                                            child: Text(g),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: widget.bloquearGuarnicao
                                        ? null
                                        : (value) {
                                            if (value == null) return;
                                            setState(() => _guarnicaoSelecionada = value);
                                          },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // busca
                            TextField(
                              onChanged: (v) => setState(() => _busca = v),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search),
                                labelText: 'Buscar (nome, bairro, cidade ou processo)',
                                border: const OutlineInputBorder(),
                                isDense: true,
                                suffixIcon: (_busca.trim().isEmpty)
                                    ? null
                                    : IconButton(
                                        tooltip: 'Limpar busca',
                                        onPressed: () => setState(() => _busca = ''),
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // resumo
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Resumo do dia',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Text('Guarnição: $_guarnicaoSelecionada'),
                                    Text('Data: ${_formatarData(_dataSelecionada)}'),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Planejado: ${pontos.length}',
                                            style: const TextStyle(fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'Pendentes: $pendentes',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: pendentes > 0 ? cs.tertiary : cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Cumpridos: $cumpridos',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: Colors.green.shade700,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'Descumprimento: $desc',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: desc > 0 ? cs.error : cs.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Visível na lista: ${pontosVisiveis.length}/${pontos.length}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: cs.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),

                            // mapa
                            if (pontos.isNotEmpty)
                              (pontosRota.isEmpty)
                                  ? Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Text(
                                          'Sem coordenadas cadastradas para as assistidas desse planejamento.',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                      ),
                                    )
                                  : SizedBox(
                                      height: 260,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: GoogleMap(
                                          initialCameraPosition: CameraPosition(
                                            target: pontosRota.isNotEmpty
                                                ? pontosRota.first
                                                : _posicaoInicial,
                                            zoom: pontosRota.isNotEmpty ? 13 : 12,
                                          ),
                                          markers: markers,
                                          polylines: polylines,
                                          onMapCreated: (controller) {
                                            _mapController = controller;
                                            if (pontosRota.length >= 2) {
                                              final b = _boundsFrom(pontosRota);
                                              Future.delayed(const Duration(milliseconds: 250), () {
                                                _mapController?.animateCamera(
                                                  CameraUpdate.newLatLngBounds(b, 60),
                                                );
                                              });
                                            }
                                          },
                                          zoomControlsEnabled: true,
                                          myLocationEnabled: false,
                                          myLocationButtonEnabled: false,
                                        ),
                                      ),
                                    ),

                            if (pontos.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  'Nenhuma agenda planejada para ${_guarnicaoSelecionada} em ${_formatarData(_dataSelecionada)}.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // lista planejada
                    SliverList.separated(
                      itemCount: pontosVisiveis.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final ponto = pontosVisiveis[index];
                        final assistida = _assistidaCache[ponto.idAssistida];
                        final st = statusMap[ponto.idAssistida] ?? _StatusAssistida.pendente;

                        final carregando =
                            !_assistidaCache.containsKey(ponto.idAssistida) ||
                                _assistidasCarregando.contains(ponto.idAssistida);

                        final titulo = (assistida?.nomeCompleto ??
                                (carregando ? 'Carregando assistida...' : 'Assistida'))
                            .trim();

                        final proc = (assistida?.numeroProcesso ?? '').trim();
                        final bairro = (assistida?.bairro ?? '').trim();
                        final cidade = (assistida?.cidade ?? '').trim();
                        final risco = (assistida?.grauRisco ?? '').trim();
                        final inativa = assistida?.ativa == false;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    titulo,
                                                    style: Theme.of(context).textTheme.titleMedium,
                                                  ),
                                                ),
                                                _statusChip(st),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            if (proc.isNotEmpty)
                                              Text(
                                                'Processo: $proc',
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                            if (bairro.isNotEmpty || cidade.isNotEmpty)
                                              Text(
                                                [
                                                  if (bairro.isNotEmpty) bairro,
                                                  if (cidade.isNotEmpty) cidade,
                                                ].join(' • '),
                                                style: Theme.of(context).textTheme.bodySmall,
                                              ),
                                            if (st.ultimaVisitaHoje != null)
                                              Text(
                                                'Última visita hoje: ${_formatarHora(st.ultimaVisitaHoje!)}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      if (!carregando && risco.isNotEmpty)
                                        Chip(
                                          label: Text('Risco: $risco'),
                                          visualDensity: VisualDensity.compact,
                                          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                                        ),
                                      if (inativa)
                                        const Chip(
                                          label: Text('INATIVA'),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      if ((ponto.observacoes ?? '').trim().isNotEmpty)
                                        Chip(
                                          label: Text('Obs: ${(ponto.observacoes ?? '').trim()}'),
                                          visualDensity: VisualDensity.compact,
                                          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                                        ),
                                    ],
                                  ),

                                  const SizedBox(height: 10),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: assistida == null ? null : () => _abrirAssistida(assistida),
                                          icon: const Icon(Icons.open_in_new),
                                          label: const Text('Abrir assistida'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: FilledButton.icon(
                                          onPressed: assistida == null ? null : () => _registrarVisita(assistida),
                                          icon: const Icon(Icons.check_circle_outline),
                                          label: const Text('Registrar visita'),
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
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
