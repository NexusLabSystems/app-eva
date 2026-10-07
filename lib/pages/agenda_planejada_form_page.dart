// lib/pages/agenda_planejada_form_page.dart

import 'package:flutter/material.dart';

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
  late final Stream<List<Assistida>> _assistidas$ =
      _assistidaService.listarAssistidas();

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar ponto: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Adicionar ponto planejado'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<List<Assistida>>(
          stream: _assistidas$,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text('Erro ao carregar assistidas: ${snapshot.error}'),
              );
            }

            final assistidas =
                (snapshot.data ?? []).where((a) => a.id != null).toList();

            if (assistidas.isEmpty) {
              return const Center(
                child: Text(
                  'Nenhuma assistida cadastrada.\n'
                  'Cadastre assistidas antes de planejar a rota.',
                  textAlign: TextAlign.center,
                ),
              );
            }

            return Form(
              key: _formKey,
              child: ListView(
                children: [
                  Text(
                    'Guarnição: ${widget.guarnicao}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Data: ${_formatarData(widget.data)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),

                  // Assistida
                  DropdownButtonFormField<String>(
                    value: _assistidaIdSelecionada,
                    decoration: const InputDecoration(
                      labelText: 'Assistida',
                      border: OutlineInputBorder(),
                    ),
                    isExpanded: true,
                    items: assistidas
                        .map(
                          (a) => DropdownMenuItem<String>(
                            value: a.id!,
                            child: Text(a.nomeCompleto),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _assistidaIdSelecionada = value;
                      });
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Selecione uma assistida';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Observações
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Observações (opcional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    onChanged: (value) {
                      final texto = value.trim();
                      _observacoes = texto.isEmpty ? null : texto;
                    },
                  ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _salvando ? null : _salvar,
                      child: _salvando
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Salvar'),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
