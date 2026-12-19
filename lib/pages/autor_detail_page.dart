import '../app_theme.dart';
import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../models/assistida.dart';
import '../models/assistida_autor.dart';

import '../services/assistida_autor_service.dart';
import '../services/assistida_service.dart';
import '../services/autor_service.dart';

import 'autor_form_page.dart';

class AutorDetailPage extends StatefulWidget {
  final Autor autor;

  const AutorDetailPage({super.key, required this.autor});

  @override
  State<AutorDetailPage> createState() => _AutorDetailPageState();
}

class _AutorDetailPageState extends State<AutorDetailPage> {
  final _vinculoService = AssistidaAutorService();
  final _assistidaService = AssistidaService();
  final _autorService = AutorService();

  late Autor _autor;
  Autor get autor => _autor;

  @override
  void initState() {
    super.initState();
    _autor = widget.autor;
  }

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  int _calcularIdade(DateTime nascimento) {
    final hoje = DateTime.now();
    int idade = hoje.year - nascimento.year;
    final aniversarioEsteAno = DateTime(hoje.year, nascimento.month, nascimento.day);
    if (aniversarioEsteAno.isAfter(hoje)) idade--;
    return idade;
  }

  Future<void> _confirmarExclusao() async {
    if (autor.id == null) return;

    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir autor'),
        content: const Text(
          'Tem certeza que deseja excluir este autor?\n\n'
          'Serão removidos também:\n'
          '• vínculos com assistidas.\n\n'
          'Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir', style: TextStyle(color: EvaColors.danger)),
          ),
        ],
      ),
    );

    if (confirma != true) return;

    try {
      await _autorService.excluirAutor(
        autor.id!,
        fotoUrl: autor.fotoUrl,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Autor excluído com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao excluir autor: $e')),
      );
    }
  }

  Future<void> _abrirEdicao() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AutorFormPage(initial: autor)),
    );

    final id = autor.id;
    if (id == null) return;

    final atualizado = await _autorService.buscarPorId(id);
    if (atualizado != null && mounted) {
      setState(() {
        _autor = atualizado;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(autor.nomeCompleto),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: autor.id == null ? null : _abrirEdicao,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: autor.id == null ? null : _confirmarExclusao,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 45,
              backgroundImage:
                  autor.fotoUrl != null ? NetworkImage(autor.fotoUrl!) : null,
              child: autor.fotoUrl == null
                  ? const Icon(Icons.person, size: 40)
                  : null,
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Dados do Autor',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nome: ${autor.nomeCompleto}'),
                  if ((autor.alcunha ?? '').isNotEmpty)
                    Text('Alcunha: ${autor.alcunha}'),
                  if ((autor.profissao ?? '').isNotEmpty)
                    Text('Profissão: ${autor.profissao}'),
                  if (autor.dataNascimento != null)
                    Text(
                      'Nascimento: ${_formatarData(autor.dataNascimento!)} (idade: ${_calcularIdade(autor.dataNascimento!)} anos)',
                    ),
                  if ((autor.telefone ?? '').isNotEmpty)
                    Text('Telefone: ${autor.telefone}'),
                  if ((autor.bairro ?? '').isNotEmpty ||
                      (autor.cidade ?? '').isNotEmpty)
                    Text(
                      'Endereço: ${autor.logradouro ?? ''} ${autor.numero ?? ''} - ${autor.bairro ?? ''} - ${autor.cidade ?? ''}/${autor.uf ?? ''}',
                    ),
                  if ((autor.vinculoPadrao ?? '').isNotEmpty)
                    Text('Vínculo padrão: ${autor.vinculoPadrao}'),
                  if ((autor.situacao ?? '').isNotEmpty)
                    Text('Situação: ${autor.situacao}'),
                  if ((autor.possuiArmaFogo ?? '').isNotEmpty)
                    Text('Possui arma de fogo: ${autor.possuiArmaFogo}'),
                  if ((autor.historicoViolencia ?? '').isNotEmpty)
                    Text('Histórico: ${autor.historicoViolencia}'),
                  if (autor.flagDescumprimentoMedida == true)
                    Text(
                      'Já houve descumprimento (qtd: ${autor.qtdDescumprimentos ?? 0})',
                    ),
                  if ((autor.observacoesAutor ?? '').isNotEmpty)
                    Text('Obs.: ${autor.observacoesAutor}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Assistidas vinculadas',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),

          StreamBuilder<List<AssistidaAutor>>(
            stream: _vinculoService.listarVinculosPorAutor(autor.id ?? ''),
            builder: (context, vinculoSnapshot) {
              if (vinculoSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (vinculoSnapshot.hasError) {
                return Text('Erro ao carregar vínculos: ${vinculoSnapshot.error}');
              }

              final vinculos = vinculoSnapshot.data ?? [];
              if (vinculos.isEmpty) {
                return const Text('Nenhuma assistida vinculada.');
              }

              return Column(
                children: vinculos.map((v) {
                  return FutureBuilder<Assistida?>(
                    future: _assistidaService.buscarPorId(v.idAssistida),
                    builder: (context, assistidaSnapshot) {
                      if (assistidaSnapshot.connectionState == ConnectionState.waiting) {
                        return const ListTile(
                          title: Text('Carregando assistida...'),
                        );
                      }
                      if (assistidaSnapshot.hasError) {
                        return ListTile(
                          title: Text('Erro ao carregar assistida: ${assistidaSnapshot.error}'),
                        );
                      }

                      final a = assistidaSnapshot.data;
                      if (a == null) {
                        return const ListTile(title: Text('Assistida não encontrada'));
                      }

                      return ListTile(
                        title: Text(a.nomeCompleto),
                        subtitle: (v.tipoVinculo ?? '').isNotEmpty
                            ? Text('Vínculo: ${v.tipoVinculo}')
                            : null,
                      );
                    },
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
