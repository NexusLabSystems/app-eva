import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';
import '../models/assistida.dart';
import '../services/assistida_service.dart';
import 'assistida_detail_page.dart';

class MapaAssistidasPage extends StatefulWidget {
  const MapaAssistidasPage({super.key});

  /// Só para os testes de imagem: o Google Maps não roda fora do celular.
  @visibleForTesting
  static bool semMapaNativo = false;

  @override
  State<MapaAssistidasPage> createState() => _MapaAssistidasPageState();
}

enum _Risco { todos, alto, medio, baixo, semInfo }

class _MapaAssistidasPageState extends State<MapaAssistidasPage> {
  final _assistidaService = AssistidaService();

  // Guardado no estado: trocar filtro não refaz a consulta ao Firestore.
  late final Stream<List<Assistida>> _stream = _assistidaService
      .listarAssistidas();

  GoogleMapController? _mapController;
  String? _bairroSelecionado;
  _Risco _risco = _Risco.todos;
  bool _centralizou = false;

  // Posição inicial (Arapiraca/AL)
  static const LatLng _posicaoInicial = LatLng(-9.754, -36.661);

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  static String _norm(String? v) =>
      (v ?? '').trim().toLowerCase().replaceAll('é', 'e').replaceAll('ê', 'e');

  _Risco _riscoDe(Assistida a) {
    final r = _norm(a.grauRisco);
    if (r.isEmpty) return _Risco.semInfo;
    if (r.contains('alt') || r.contains('extrem')) return _Risco.alto;
    if (r.contains('medio')) return _Risco.medio;
    if (r.contains('baix')) return _Risco.baixo;
    return _Risco.semInfo;
  }

  double _hue(_Risco r) => switch (r) {
    _Risco.alto => BitmapDescriptor.hueRed,
    _Risco.medio => BitmapDescriptor.hueOrange,
    _Risco.baixo => BitmapDescriptor.hueGreen,
    _ => BitmapDescriptor.hueViolet,
  };

  LatLngBounds? _limites(List<Assistida> lista) {
    if (lista.isEmpty) return null;
    var minLat = lista.first.latitude!, maxLat = minLat;
    var minLng = lista.first.longitude!, maxLng = minLng;
    for (final a in lista) {
      if (a.latitude! < minLat) minLat = a.latitude!;
      if (a.latitude! > maxLat) maxLat = a.latitude!;
      if (a.longitude! < minLng) minLng = a.longitude!;
      if (a.longitude! > maxLng) maxLng = a.longitude!;
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  // Pontos próximos viram uma bolha com o número; tocar aproxima o zoom.
  static const _grupo = ClusterManagerId('assistidas');

  void _abrirGrupo(Cluster c) {
    final b = c.bounds;
    final mesmoLugar =
        b.northeast.latitude - b.southwest.latitude < 0.0005 &&
        b.northeast.longitude - b.southwest.longitude < 0.0005;
    _mapController?.animateCamera(
      mesmoLugar
          ? CameraUpdate.newLatLngZoom(c.position, 18)
          : CameraUpdate.newLatLngBounds(b, 64),
    );
  }

  void _enquadrar(List<Assistida> lista) {
    final b = _limites(lista);
    if (b == null || _mapController == null) return;
    if (lista.length == 1) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(b.southwest, 15),
      );
    } else {
      _mapController!.animateCamera(CameraUpdate.newLatLngBounds(b, 48));
    }
  }

  Future<void> _escolherBairro(List<String> bairros) async {
    final escolha = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: EvaSectionTitle('Bairro'),
              ),
              ListTile(
                leading: const Icon(Icons.all_inclusive),
                title: const Text('Todos os bairros'),
                selected: _bairroSelecionado == null,
                onTap: () => Navigator.pop(ctx, ''),
              ),
              for (final b in bairros)
                ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(b),
                  selected: _bairroSelecionado == b,
                  onTap: () => Navigator.pop(ctx, b),
                ),
            ],
          ),
        ),
      ),
    );
    if (escolha == null) return;
    setState(() {
      _bairroSelecionado = escolha.isEmpty ? null : escolha;
      _centralizou = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa das assistidas')),
      body: StreamBuilder<List<Assistida>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EvaEmptyState(
              icone: Icons.error_outline,
              titulo: 'Erro ao carregar assistidas',
              texto: '${snapshot.error}',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Só quem está em acompanhamento (inativas não vão para o mapa).
          final lista = snapshot.data!.where((a) => a.ativa != false).toList();
          final comLocal = lista.where((a) => a.temLocalizacao).toList();
          final semLocal = lista.length - comLocal.length;

          if (comLocal.isEmpty) {
            return const EvaEmptyState(
              icone: Icons.location_off_outlined,
              titulo: 'Nenhuma assistida com localização',
              texto:
                  'Cadastre a localização na ficha da assistida para '
                  'ela aparecer no mapa.',
            );
          }

          final bairros = <String>{
            for (final a in comLocal)
              if ((a.bairro ?? '').trim().isNotEmpty) a.bairro!.trim(),
          }.toList()..sort();

          final doBairro = _bairroSelecionado == null
              ? comLocal
              : comLocal
                    .where((a) => _norm(a.bairro) == _norm(_bairroSelecionado))
                    .toList();

          int conta(_Risco r) => doBairro.where((a) => _riscoDe(a) == r).length;

          final filtradas = _risco == _Risco.todos
              ? doBairro
              : doBairro.where((a) => _riscoDe(a) == _risco).toList();

          final markers = filtradas.map((a) {
            return Marker(
              markerId: MarkerId(a.id ?? a.nomeCompleto),
              clusterManagerId: _grupo,
              position: LatLng(a.latitude!, a.longitude!),
              icon: BitmapDescriptor.defaultMarkerWithHue(_hue(_riscoDe(a))),
              infoWindow: InfoWindow(
                title: a.nomeCompleto,
                snippet: [
                  if ((a.bairro ?? '').isNotEmpty) a.bairro!,
                  if ((a.grauRisco ?? '').isNotEmpty) 'Risco ${a.grauRisco}',
                  'Toque para abrir a ficha',
                ].join(' · '),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AssistidaDetailPage(assistida: a),
                    ),
                  );
                },
              ),
            );
          }).toSet();

          if (!_centralizou && _mapController != null) {
            _centralizou = true;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _enquadrar(filtradas),
            );
          }

          return Column(
            children: [
              // Filtros
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ChipRisco(
                            rotulo: 'Todas',
                            qtd: doBairro.length,
                            cor: EvaColors.primary,
                            ativo: _risco == _Risco.todos,
                            onTap: () => setState(() {
                              _risco = _Risco.todos;
                              _centralizou = false;
                            }),
                          ),
                          _ChipRisco(
                            rotulo: 'Alto',
                            qtd: conta(_Risco.alto),
                            cor: EvaColors.danger,
                            ativo: _risco == _Risco.alto,
                            onTap: () => setState(() {
                              _risco = _Risco.alto;
                              _centralizou = false;
                            }),
                          ),
                          _ChipRisco(
                            rotulo: 'Médio',
                            qtd: conta(_Risco.medio),
                            cor: EvaColors.warning,
                            ativo: _risco == _Risco.medio,
                            onTap: () => setState(() {
                              _risco = _Risco.medio;
                              _centralizou = false;
                            }),
                          ),
                          _ChipRisco(
                            rotulo: 'Baixo',
                            qtd: conta(_Risco.baixo),
                            cor: EvaColors.success,
                            ativo: _risco == _Risco.baixo,
                            onTap: () => setState(() {
                              _risco = _Risco.baixo;
                              _centralizou = false;
                            }),
                          ),
                          if (conta(_Risco.semInfo) > 0)
                            _ChipRisco(
                              rotulo: 'Sem risco',
                              qtd: conta(_Risco.semInfo),
                              cor: const Color(0xFF7C4DCC),
                              ativo: _risco == _Risco.semInfo,
                              onTap: () => setState(() {
                                _risco = _Risco.semInfo;
                                _centralizou = false;
                              }),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: bairros.isEmpty
                                ? null
                                : () => _escolherBairro(bairros),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            icon: const Icon(Icons.place_outlined, size: 20),
                            label: Text(
                              _bairroSelecionado ?? 'Todos os bairros',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_bairroSelecionado != null) ...[
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            tooltip: 'Limpar bairro',
                            style: IconButton.styleFrom(
                              side: const BorderSide(color: EvaColors.border),
                            ),
                            onPressed: () => setState(() {
                              _bairroSelecionado = null;
                              _centralizou = false;
                            }),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Mapa
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MapaAssistidasPage.semMapaNativo
                          ? const ColoredBox(
                              color: Color(0xFFE9E4EF),
                              child: Center(
                                child: Icon(
                                  Icons.map_outlined,
                                  size: 56,
                                  color: EvaColors.textMuted,
                                ),
                              ),
                            )
                          : GoogleMap(
                              initialCameraPosition: const CameraPosition(
                                target: _posicaoInicial,
                                zoom: 12,
                              ),
                              markers: markers,
                              clusterManagers: {
                                ClusterManager(
                                  clusterManagerId: _grupo,
                                  onClusterTap: _abrirGrupo,
                                ),
                              },
                              onMapCreated: (controller) {
                                _mapController = controller;
                                _centralizou = true;
                                Future.delayed(
                                  const Duration(milliseconds: 300),
                                  () => _enquadrar(filtradas),
                                );
                              },
                              myLocationEnabled: false,
                              myLocationButtonEnabled: false,
                              zoomControlsEnabled: false,
                              mapToolbarEnabled: true,
                            ),
                    ),
                    // Contador
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: EvaColors.border),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              offset: Offset(0, 3),
                              color: Color(0x1A000000),
                            ),
                          ],
                        ),
                        child: Text(
                          semLocal > 0
                              ? '${filtradas.length} no mapa · $semLocal sem localização'
                              : '${filtradas.length} no mapa',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: EvaColors.text,
                          ),
                        ),
                      ),
                    ),
                    // Enquadrar todas
                    Positioned(
                      right: 12,
                      bottom: 16,
                      child: FloatingActionButton.small(
                        heroTag: 'mapa_enquadrar',
                        tooltip: 'Ver todas no mapa',
                        backgroundColor: Colors.white,
                        foregroundColor: EvaColors.primary,
                        onPressed: () => _enquadrar(filtradas),
                        child: const Icon(Icons.zoom_out_map),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChipRisco extends StatelessWidget {
  final String rotulo;
  final int qtd;
  final Color cor;
  final bool ativo;
  final VoidCallback onTap;

  const _ChipRisco({
    required this.rotulo,
    required this.qtd,
    required this.cor,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: ativo,
        child: Material(
          color: ativo ? EvaColors.primarySoft : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(
              color: ativo ? EvaColors.primary : EvaColors.border,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: cor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '$rotulo $qtd',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: ativo ? EvaColors.primary : EvaColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
