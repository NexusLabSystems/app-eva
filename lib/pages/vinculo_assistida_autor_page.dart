import 'package:flutter/material.dart';

import '../models/assistida.dart';
import '../models/autor.dart';
import '../models/assistida_autor.dart';

import '../services/assistida_service.dart';
import '../services/autor_service.dart';
import '../services/assistida_autor_service.dart';

class VinculoAssistidaAutorPage extends StatefulWidget {
  const VinculoAssistidaAutorPage({super.key});

  @override
  State<VinculoAssistidaAutorPage> createState() =>
      _VinculoAssistidaAutorPageState();
}

class _VinculoAssistidaAutorPageState
    extends State<VinculoAssistidaAutorPage> {
  final _formKey = GlobalKey<FormState>();

  final _assistidaService = AssistidaService();
  late final Stream<List<Assistida>> _assistidas$ =
      _assistidaService.listarAssistidas();
  final _autorService = AutorService();
  late final Stream<List<Autor>> _autores$ = _autorService.listarAutores();
  final _vinculoService = AssistidaAutorService();

  // Agora guardamos apenas os IDs selecionados
  String? _assistidaIdSelecionada;
  String? _autorIdSelecionado;
  String? _tipoVinculoSelecionado;
  final _observacaoController = TextEditingController();

  bool _salvando = false;

  @override
  void dispose() {
    _observacaoController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_assistidaIdSelecionada == null || _autorIdSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione a assistida e o autor.'),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final vinculo = AssistidaAutor(
        idAssistida: _assistidaIdSelecionada!,
        idAutor: _autorIdSelecionado!,
        tipoVinculo: _tipoVinculoSelecionado,
        dataRegistroVinculo: DateTime.now(),
        observacaoVinculo: _observacaoController.text.trim().isEmpty
            ? null
            : _observacaoController.text.trim(),
      );

      final id = await _vinculoService.criarVinculo(vinculo);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vínculo criado (ID: $id)')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar vínculo: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vincular Assistida × Autor'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: StreamBuilder<List<Assistida>>(
          stream: _assistidas$,
          builder: (context, assistidasSnapshot) {
            if (assistidasSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (assistidasSnapshot.hasError) {
              return Center(
                child: Text(
                  'Erro ao carregar assistidas: ${assistidasSnapshot.error}',
                ),
              );
            }

            final assistidas = (assistidasSnapshot.data ?? [])
                .where((a) => a.id != null)
                .toList();

            return StreamBuilder<List<Autor>>(
              stream: _autores$,
              builder: (context, autoresSnapshot) {
                if (autoresSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (autoresSnapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erro ao carregar autores: ${autoresSnapshot.error}',
                    ),
                  );
                }

                final autores = (autoresSnapshot.data ?? [])
                    .where((a) => a.id != null)
                    .toList();

                if (assistidas.isEmpty || autores.isEmpty) {
                  return Center(
                    child: Text(
                      assistidas.isEmpty && autores.isEmpty
                          ? 'Cadastre assistidas e autores antes de criar vínculos.'
                          : assistidas.isEmpty
                              ? 'Cadastre pelo menos uma assistida antes de criar vínculos.'
                              : 'Cadastre pelo menos um autor antes de criar vínculos.',
                    ),
                  );
                }

                return Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      // ASSISTIDA
                      DropdownButtonFormField<String>(
                        value: _assistidaIdSelecionada,
                        decoration: const InputDecoration(
                          labelText: 'Assistida',
                        ),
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
                      const SizedBox(height: 12),

                      // AUTOR
                      DropdownButtonFormField<String>(
                        value: _autorIdSelecionado,
                        decoration: const InputDecoration(
                          labelText: 'Autor',
                        ),
                        items: autores
                            .map(
                              (a) => DropdownMenuItem<String>(
                                value: a.id!,
                                child: Text(a.nomeCompleto),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _autorIdSelecionado = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Selecione um autor';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // TIPO DE VÍNCULO
                      DropdownButtonFormField<String>(
                        value: _tipoVinculoSelecionado,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de vínculo',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Cônjuge',
                            child: Text('Cônjuge'),
                          ),
                          DropdownMenuItem(
                            value: 'Ex-cônjuge',
                            child: Text('Ex-cônjuge'),
                          ),
                          DropdownMenuItem(
                            value: 'Namorado',
                            child: Text('Namorado'),
                          ),
                          DropdownMenuItem(
                            value: 'Ex-namorado',
                            child: Text('Ex-namorado'),
                          ),
                          DropdownMenuItem(
                            value: 'Companheiro',
                            child: Text('Companheiro'),
                          ),
                          DropdownMenuItem(
                            value: 'Outro',
                            child: Text('Outro'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _tipoVinculoSelecionado = value;
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // OBSERVAÇÃO
                      TextFormField(
                        controller: _observacaoController,
                        decoration: const InputDecoration(
                          labelText: 'Observações do vínculo (opcional)',
                        ),
                        maxLines: 3,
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Salvar vínculo'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
