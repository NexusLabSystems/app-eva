// lib/pages/agenda_planejada_form_page.dart

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';

import '../models/agenda_planejada.dart';
import '../models/assistida.dart';
import '../services/agenda_planejada_service.dart';
import '../services/assistida_service.dart';

class AgendaPlanejadaFormPage extends StatefulWidget {
  final String guarnicao;
  final DateTime data;

  const AgendaPlanejadaFormPage({
    super.key,
    required this.guarnicao,
    required this.data,
  });

  @override
  State<AgendaPlanejadaFormPage> createState() =>
      _AgendaPlanejadaFormPageState();
}

class _AgendaPlanejadaFormPageState extends State<AgendaPlanejadaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _agendaService = AgendaPlanejadaService();
  final _assistidaService = AssistidaService();

  String? _assistidaIdSelecionada;
  String? _observacoes;
  bool _salvando = false;

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_assistidaIdSelecionada == null) return;

    setState(() {
      _salvando = true;
    });

    try {
      final ponto = AgendaPlanejada(
        guarnicao: widget.guarnicao,
        data: DateTime(widget.data.year, widget.data.month, widget.data.day),
        idAssistida: _assistidaIdSelecionada!,
        ordem: DateTime.now().millisecondsSinceEpoch,
        observacoes: _observacoes,
      );

      await _agendaService.criarPonto(ponto);

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar ponto: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  // Uma consulta só: antes, cada escolha baixava de novo todas as assistidas.
  late final Stream<List<Assistida>> _stream = _assistidaService
      .listarAssistidas();
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adicionar ponto')),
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

          final assistidas = snapshot.data!.where((a) => a.id != null).toList()
            ..sort((a, b) {
              final ia = a.ativa == false ? 1 : 0;
              final ib = b.ativa == false ? 1 : 0;
              if (ia != ib) return ia - ib;
              return a.nomeCompleto.toLowerCase().compareTo(
                b.nomeCompleto.toLowerCase(),
              );
            });

          if (assistidas.isEmpty) {
            return const EvaEmptyState(
              icone: Icons.person_off_outlined,
              titulo: 'Nenhuma assistida cadastrada',
              texto: 'Cadastre assistidas antes de planejar a rota.',
            );
          }

          final q = _busca.trim().toLowerCase();
          final filtradas = q.isEmpty
              ? assistidas
              : assistidas.where((a) {
                  return a.nomeCompleto.toLowerCase().contains(q) ||
                      (a.bairro ?? '').toLowerCase().contains(q) ||
                      (a.numeroProcesso ?? '').toLowerCase().contains(q);
                }).toList();
          final escolhida = assistidas
              .where((a) => a.id == _assistidaIdSelecionada)
              .firstOrNull;

          return Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      const EvaIconSquare(icone: Icons.edit_calendar_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.guarnicao,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontHeading,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: EvaColors.text,
                              ),
                            ),
                            Text(
                              'Rota de ${_formatarData(widget.data)}',
                              style: const TextStyle(
                                color: EvaColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar nome, bairro ou processo',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                ),
                Expanded(
                  child: filtradas.isEmpty
                      ? const EvaEmptyState(
                          icone: Icons.search_off,
                          titulo: 'Nenhuma assistida encontrada',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: filtradas.length,
                          itemBuilder: (context, i) {
                            final a = filtradas[i];
                            final sel = a.id == _assistidaIdSelecionada;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Material(
                                color: sel
                                    ? EvaColors.primarySoft
                                    : Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: sel
                                        ? EvaColors.primary
                                        : EvaColors.border,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => setState(
                                    () => _assistidaIdSelecionada = a.id,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      10,
                                      12,
                                      10,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          sel
                                              ? Icons.radio_button_checked
                                              : Icons.radio_button_off,
                                          color: sel
                                              ? EvaColors.primary
                                              : EvaColors.textMuted,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                a.nomeCompleto,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                  color: EvaColors.text,
                                                ),
                                              ),
                                              if ((a.bairro ?? '').isNotEmpty)
                                                Text(
                                                  a.bairro!,
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    color: EvaColors.textMuted,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (a.ativa == false)
                                          const EvaBadge('Inativa')
                                        else
                                          EvaBadge.risco(a.grauRisco),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                // Rodapé: escolhida + observações + salvar
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: EvaColors.border)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (escolhida != null) ...[
                          Text(
                            'Selecionada: ${escolhida.nomeCompleto}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: EvaColors.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Observações (opcional)',
                              isDense: true,
                            ),
                            onChanged: (value) {
                              final texto = value.trim();
                              _observacoes = texto.isEmpty ? null : texto;
                            },
                          ),
                          const SizedBox(height: 10),
                        ],
                        FilledButton.icon(
                          onPressed: _salvando || escolhida == null
                              ? null
                              : _salvar,
                          icon: _salvando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.add_location_alt_outlined),
                          label: Text(
                            escolhida == null
                                ? 'Escolha uma assistida'
                                : 'Adicionar à rota',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
