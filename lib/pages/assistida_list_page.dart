import '../app_theme.dart';
import 'package:flutter/material.dart';
import 'mapa_assistidas_page.dart';
import '../models/assistida.dart';
import '../services/assistida_service.dart';
import '../ui/eva_widgets.dart';
import 'assistida_form_page.dart';
import 'assistida_detail_page.dart';

class AssistidaListPage extends StatefulWidget {
  const AssistidaListPage({super.key});

  @override
  State<AssistidaListPage> createState() => _AssistidaListPageState();
}

class _AssistidaListPageState extends State<AssistidaListPage> {
  final _service = AssistidaService();

  // Guardado no estado: digitar na busca não refaz a consulta ao Firestore.
  late final Stream<List<Assistida>> _stream = _service.listarAssistidas();

  String _filtroNome = '';
  String? _bairroSelecionado;
  String? _riscoSelecionado;

  String _digitsOnly(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistidas'),
        actions: [
          IconButton(
            tooltip: 'Mapa',
            icon: const Icon(Icons.map_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MapaAssistidasPage()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Campo de pesquisa por nome OU nº do processo
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar por nome ou nº do processo',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  _filtroNome = value.trim();
                });
              },
            ),
          ),
          // Stream com lista + filtros de guarnição / risco + lista final
          Expanded(
            child: StreamBuilder<List<Assistida>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erro ao carregar: ${snapshot.error}'),
                  );
                }

                final lista = snapshot.data ?? [];

                // Guarnições (PMP) e riscos disponíveis (extraídos da própria lista)
                final bairrosDisponiveis = <String>{
                  for (final a in lista)
                    if ((a.guarnicaoPmp ?? '').trim().isNotEmpty)
                      a.guarnicaoPmp!.trim(),
                }.toList()..sort();

                final riscosDisponiveis = <String>{
                  for (final a in lista)
                    if ((a.grauRisco ?? '').trim().isNotEmpty)
                      a.grauRisco!.trim(),
                }.toList()..sort();

                final termo = _filtroNome.trim();
                final termoLower = termo.toLowerCase();
                final termoDigits = _digitsOnly(termo);

                final filtradas = lista.where((a) {
                  // Nome
                  final nomeOk = termo.isEmpty
                      ? true
                      : a.nomeCompleto.toLowerCase().contains(termoLower);

                  // Processo (comparando só dígitos)
                  final processoDigits = _digitsOnly(a.numeroProcesso ?? '');
                  final procOk = termoDigits.isEmpty
                      ? false
                      : processoDigits.contains(termoDigits);

                  // Busca unificada: nome OU processo (quando há termo)
                  final buscaOk = termo.isEmpty ? true : (nomeOk || procOk);

                  final bairroOk = _bairroSelecionado == null
                      ? true
                      : (a.guarnicaoPmp ?? '').toLowerCase() ==
                            _bairroSelecionado!.toLowerCase();

                  final riscoOk = _riscoSelecionado == null
                      ? true
                      : (a.grauRisco ?? '').toLowerCase() ==
                            _riscoSelecionado!.toLowerCase();

                  return buscaOk && bairroOk && riscoOk;
                }).toList();

                if (filtradas.isEmpty) {
                  return Column(
                    children: [
                      // Ainda mostrar filtros para o usuário ajustar
                      if (bairrosDisponiveis.isNotEmpty ||
                          riscosDisponiveis.isNotEmpty)
                        _buildFiltrosBairroRisco(
                          bairrosDisponiveis,
                          riscosDisponiveis,
                        ),
                      const Expanded(
                        child: EvaEmptyState(
                          icone: Icons.search_off,
                          titulo: 'Nenhuma assistida encontrada',
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  children: [
                    // Filtros de bairro / risco
                    if (bairrosDisponiveis.isNotEmpty ||
                        riscosDisponiveis.isNotEmpty)
                      _buildFiltrosBairroRisco(
                        bairrosDisponiveis,
                        riscosDisponiveis,
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          filtradas.length == lista.length
                              ? '${lista.length} assistidas'
                              : '${filtradas.length} de ${lista.length} assistidas',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: EvaColors.textMuted,
                          ),
                        ),
                      ),
                    ),

                    // Lista filtrada
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                        itemCount: filtradas.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final a = filtradas[index];

                          final termoDigitsLocal = _digitsOnly(_filtroNome);
                          final processoDigits = _digitsOnly(
                            a.numeroProcesso ?? '',
                          );
                          final procMatch =
                              termoDigitsLocal.isNotEmpty &&
                              processoDigits.contains(termoDigitsLocal);

                          final linha2 = [
                            if ((a.bairro ?? '').isNotEmpty) a.bairro!,
                            if ((a.guarnicaoPmp ?? '').isNotEmpty)
                              a.guarnicaoPmp!,
                          ].join(' · ');

                          return Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: EvaColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AssistidaDetailPage(assistida: a),
                                  ),
                                );
                              },
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      width: 5,
                                      color: _riscoBaseColor(a.grauRisco),
                                    ),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          12,
                                          12,
                                          8,
                                          12,
                                        ),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 22,
                                              backgroundColor:
                                                  EvaColors.primarySoft,
                                              backgroundImage: a.fotoUrl != null
                                                  ? NetworkImage(a.fotoUrl!)
                                                  : null,
                                              child: a.fotoUrl == null
                                                  ? const Icon(
                                                      Icons.person,
                                                      color: EvaColors.primary,
                                                    )
                                                  : null,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    a.nomeCompleto,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  if (linha2.isNotEmpty)
                                                    Text(
                                                      linha2,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            EvaColors.textMuted,
                                                      ),
                                                    ),
                                                  if (procMatch &&
                                                      (a.numeroProcesso ?? '')
                                                          .trim()
                                                          .isNotEmpty)
                                                    Text(
                                                      'Proc. ${a.numeroProcesso}',
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        color:
                                                            EvaColors.textMuted,
                                                      ),
                                                    ),
                                                  const SizedBox(height: 6),
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    children: [
                                                      EvaBadge.risco(
                                                        a.grauRisco,
                                                      ),
                                                      if (a.ativa == false)
                                                        const EvaBadge(
                                                          'Inativa',
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right,
                                              color: EvaColors.textMuted,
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
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AssistidaFormPage()));
        },
        tooltip: 'Nova assistida',
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }

  /// Constrói a faixa de filtros para Bairro e Grau de Risco.
  Widget _buildFiltrosBairroRisco(
    List<String> bairrosDisponiveis,
    List<String> riscosDisponiveis,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _bairroSelecionado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Guarnição',
                    isDense: true,
                  ),
                  items: bairrosDisponiveis
                      .map(
                        (b) =>
                            DropdownMenuItem<String>(value: b, child: Text(b)),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _bairroSelecionado = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _riscoSelecionado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Risco',
                    isDense: true,
                  ),
                  items: riscosDisponiveis
                      .map(
                        (r) =>
                            DropdownMenuItem<String>(value: r, child: Text(r)),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _riscoSelecionado = value;
                    });
                  },
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                setState(() {
                  _bairroSelecionado = null;
                  _riscoSelecionado = null;
                });
              },
              child: const Text('Limpar filtros'),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================
  // Helpers de cor por risco
  // ==========================

  String _normRisco(String? v) {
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
    switch (_normRisco(grauRisco)) {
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
}
