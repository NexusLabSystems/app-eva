import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';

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

class _VinculoAssistidaAutorPageState extends State<VinculoAssistidaAutorPage> {
  final _formKey = GlobalKey<FormState>();

  final _assistidaService = AssistidaService();
  final _autorService = AutorService();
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
        const SnackBar(content: Text('Selecione a assistida e o autor.')),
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

      await _vinculoService.criarVinculo(vinculo);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Vínculo salvo.')));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar vínculo: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  // Consultas abertas uma vez: antes, cada escolha num campo baixava de novo
  // todas as assistidas e todos os autores.
  late final Stream<List<Assistida>> _assistidasStream = _assistidaService
      .listarAssistidas();
  late final Stream<List<Autor>> _autoresStream = _autorService.listarAutores();

  static const _tipos = [
    'Cônjuge',
    'Ex-cônjuge',
    'Companheiro',
    'Namorado',
    'Ex-namorado',
    'Outro',
  ];

  Future<String?> _escolher({
    required String titulo,
    required List<(String id, String nome, String? detalhe)> opcoes,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _ListaBusca(titulo: titulo, opcoes: opcoes),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo vínculo')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _salvando ? null : _salvar,
            icon: _salvando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.link),
            label: const Text('Salvar vínculo'),
          ),
        ),
      ),
      body: StreamBuilder<List<Assistida>>(
        stream: _assistidasStream,
        builder: (context, assistidasSnapshot) {
          return StreamBuilder<List<Autor>>(
            stream: _autoresStream,
            builder: (context, autoresSnapshot) {
              final erro = assistidasSnapshot.error ?? autoresSnapshot.error;
              if (erro != null) {
                return EvaEmptyState(
                  icone: Icons.error_outline,
                  titulo: 'Erro ao carregar',
                  texto: '$erro',
                );
              }
              if (!assistidasSnapshot.hasData || !autoresSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final assistidas = assistidasSnapshot.data!
                  .where((a) => a.id != null)
                  .toList();
              final autores = autoresSnapshot.data!
                  .where((a) => a.id != null)
                  .toList();

              if (assistidas.isEmpty || autores.isEmpty) {
                return const EvaEmptyState(
                  icone: Icons.link_off,
                  titulo: 'Nada para vincular ainda',
                  texto:
                      'Cadastre pelo menos uma assistida e um autor antes de criar vínculos.',
                );
              }

              final assistida = assistidas
                  .where((a) => a.id == _assistidaIdSelecionada)
                  .firstOrNull;
              final autor = autores
                  .where((a) => a.id == _autorIdSelecionado)
                  .firstOrNull;

              return Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                  children: [
                    const Text(
                      'Ligue uma assistida ao autor da violência. O vínculo aparece na ficha dos dois.',
                      style: TextStyle(color: EvaColors.textMuted),
                    ),
                    const SizedBox(height: 16),
                    _CampoEscolha(
                      rotulo: 'Assistida',
                      icone: Icons.person_outline,
                      valor: assistida?.nomeCompleto,
                      detalhe: assistida?.bairro,
                      erroSeVazio: 'Selecione uma assistida',
                      onTap: () async {
                        final id = await _escolher(
                          titulo: 'Escolher assistida',
                          opcoes: [
                            for (final a in assistidas)
                              (a.id!, a.nomeCompleto, a.bairro),
                          ],
                        );
                        if (id != null) {
                          setState(() => _assistidaIdSelecionada = id);
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const SizedBox(width: 26),
                          Container(
                            width: 2,
                            height: 20,
                            color: EvaColors.border,
                          ),
                        ],
                      ),
                    ),
                    _CampoEscolha(
                      rotulo: 'Autor',
                      icone: Icons.person_off_outlined,
                      valor: autor?.nomeCompleto,
                      detalhe: autor?.alcunha,
                      erroSeVazio: 'Selecione um autor',
                      onTap: () async {
                        final id = await _escolher(
                          titulo: 'Escolher autor',
                          opcoes: [
                            for (final a in autores)
                              (a.id!, a.nomeCompleto, a.alcunha),
                          ],
                        );
                        if (id != null) {
                          setState(() => _autorIdSelecionado = id);
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    const EvaSectionTitle('Tipo de vínculo'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in _tipos)
                          ChoiceChip(
                            label: Text(t),
                            showCheckmark: false,
                            selected: _tipoVinculoSelecionado == t,
                            onSelected: (sel) => setState(
                              () => _tipoVinculoSelecionado = sel ? t : null,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _observacaoController,
                      decoration: const InputDecoration(
                        labelText: 'Observações do vínculo (opcional)',
                      ),
                      maxLines: 3,
                    ),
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

/// Campo que abre uma lista com busca (em vez de um menu com centenas de nomes).
class _CampoEscolha extends StatelessWidget {
  final String rotulo;
  final IconData icone;
  final String? valor;
  final String? detalhe;
  final String erroSeVazio;
  final VoidCallback onTap;

  const _CampoEscolha({
    required this.rotulo,
    required this.icone,
    required this.valor,
    required this.detalhe,
    required this.erroSeVazio,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: (_) => valor == null ? erroSeVazio : null,
      builder: (state) {
        final escolhido = valor != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(
              color: escolhido ? EvaColors.primarySoft : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: state.hasError
                      ? EvaColors.danger
                      : (escolhido ? EvaColors.primary : EvaColors.border),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      EvaIconSquare(
                        icone: icone,
                        fundo: escolhido ? Colors.white : EvaColors.primarySoft,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rotulo,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: EvaColors.textMuted,
                              ),
                            ),
                            Text(
                              valor ?? 'Toque para escolher',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: escolhido
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: escolhido
                                    ? EvaColors.text
                                    : EvaColors.textMuted,
                              ),
                            ),
                            if ((detalhe ?? '').isNotEmpty)
                              Text(
                                detalhe!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: EvaColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        escolhido ? Icons.swap_horiz : Icons.search,
                        color: EvaColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (state.hasError)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Text(
                  state.errorText!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: EvaColors.danger,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ListaBusca extends StatefulWidget {
  final String titulo;
  final List<(String id, String nome, String? detalhe)> opcoes;

  const _ListaBusca({required this.titulo, required this.opcoes});

  @override
  State<_ListaBusca> createState() => _ListaBuscaState();
}

class _ListaBuscaState extends State<_ListaBusca> {
  String _busca = '';

  @override
  Widget build(BuildContext context) {
    final q = _busca.trim().toLowerCase();
    final itens = q.isEmpty
        ? widget.opcoes
        : widget.opcoes
              .where(
                (o) =>
                    o.$2.toLowerCase().contains(q) ||
                    (o.$3 ?? '').toLowerCase().contains(q),
              )
              .toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EvaSectionTitle(widget.titulo),
                  const SizedBox(height: 10),
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'Buscar pelo nome',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _busca = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: itens.isEmpty
                  ? const EvaEmptyState(
                      icone: Icons.search_off,
                      titulo: 'Nada encontrado',
                    )
                  : ListView.builder(
                      itemCount: itens.length,
                      itemBuilder: (_, i) {
                        final (id, nome, detalhe) = itens[i];
                        return ListTile(
                          title: Text(nome),
                          subtitle: (detalhe ?? '').isEmpty
                              ? null
                              : Text(detalhe!),
                          onTap: () => Navigator.pop(context, id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
