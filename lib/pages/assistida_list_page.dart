import 'package:flutter/material.dart';
import 'mapa_assistidas_page.dart';
import '../models/assistida.dart';
import '../services/assistida_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'assistida_form_page.dart';
import 'assistida_detail_page.dart';

class AssistidaListPage extends StatefulWidget {
  const AssistidaListPage({super.key});

  @override
  State<AssistidaListPage> createState() => _AssistidaListPageState();
}

class _AssistidaListPageState extends State<AssistidaListPage> {
  final _service = AssistidaService();
  // Criado uma vez: recriar no build() refazia o listener a cada tecla.
  late final Stream<List<Assistida>> _assistidas$ = _service.listarAssistidas();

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
            icon: const Icon(Icons.map),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const MapaAssistidasPage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Campo de pesquisa por nome OU nº do processo
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Pesquisar por nome ou nº do processo (e-SAJ)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _filtroNome = value.trim();
                });
              },
            ),
          ),
          const Divider(height: 1),

          // Stream com lista + filtros de guarnição / risco + lista final
          Expanded(
            child: StreamBuilder<List<Assistida>>(
              stream: _assistidas$,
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
                }.toList()
                  ..sort();

                final riscosDisponiveis = <String>{
                  for (final a in lista)
                    if ((a.grauRisco ?? '').trim().isNotEmpty)
                      a.grauRisco!.trim(),
                }.toList()
                  ..sort();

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
                        child: Center(
                          child: Text('Nenhuma assistida encontrada.'),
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
                    const Divider(height: 1),

                    // Lista filtrada
                    Expanded(
                      child: ListView.separated(
                        itemCount: filtradas.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final a = filtradas[index];

                          final termoDigitsLocal = _digitsOnly(_filtroNome);
                          final processoDigits = _digitsOnly(a.numeroProcesso ?? '');
                          final procMatch = termoDigitsLocal.isNotEmpty &&
                              processoDigits.contains(termoDigitsLocal);

                          final infoSecundaria = <String>[];
                          if ((a.bairro ?? '').isNotEmpty) {
                            infoSecundaria.add('Bairro: ${a.bairro}');
                          }
                          if ((a.grauRisco ?? '').isNotEmpty) {
                            infoSecundaria.add('Risco: ${a.grauRisco}');
                          }
                          // Mostra o processo quando a busca bater no processo
                          if (procMatch && (a.numeroProcesso ?? '').trim().isNotEmpty) {
                            infoSecundaria.add('Proc: ${a.numeroProcesso}');
                          }

                          // ==== AJUSTE: cor da "caixa" conforme grau de risco ====
                          return Container(
                            decoration: BoxDecoration(
                              color: _riscoBgColor(context, a.grauRisco),
                              border: Border(
                                left: BorderSide(
                                  color: _riscoBaseColor(a.grauRisco),
                                  width: 6,
                                ),
                              ),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundImage: a.fotoUrl != null
                                    ? NetworkImage(a.fotoUrl!)
                                    : null,
                                child: a.fotoUrl == null
                                    ? const Icon(Icons.person)
                                    : null,
                              ),
                              title: Text(a.nomeCompleto),
                              subtitle: infoSecundaria.isEmpty
                                  ? null
                                  : Text(
                                      infoSecundaria.join(' • '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AssistidaDetailPage(assistida: a),
                                  ),
                                );
                              },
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
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AssistidaFormPage(),
            ),
          );
        },
        child: const Icon(Icons.add),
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
                    labelText: 'Filtrar por guarnição (PMP)',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: bairrosDisponiveis
                      .map(
                        (b) => DropdownMenuItem<String>(
                          value: b,
                          child: Text(b),
                        ),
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
                    labelText: 'Filtrar por risco',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: riscosDisponiveis
                      .map(
                        (r) => DropdownMenuItem<String>(
                          value: r,
                          child: Text(r),
                        ),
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
    // "tint" leve por risco, preservando compatibilidade com tema
    final base = _riscoBaseColor(grauRisco).withOpacity(0.14);
    final surface = Theme.of(context).colorScheme.surface;
    return Color.alphaBlend(base, surface);
  }
}
