import '../app_theme.dart';
import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../models/assistida.dart';
import '../models/assistida_autor.dart';

import '../services/assistida_autor_service.dart';
import '../services/assistida_service.dart';
import '../services/autor_service.dart';

import '../ui/eva_widgets.dart';
import 'assistida_detail_page.dart';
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
    final aniversarioEsteAno = DateTime(
      hoje.year,
      nascimento.month,
      nascimento.day,
    );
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
            child: const Text(
              'Excluir',
              style: TextStyle(color: EvaColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirma != true) return;

    try {
      await _autorService.excluirAutor(autor.id!, fotoUrl: autor.fotoUrl);

      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Autor excluído com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao excluir autor: $e')));
    }
  }

  Future<void> _abrirEdicao() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AutorFormPage(initial: autor)));

    final id = autor.id;
    if (id == null) return;

    final atualizado = await _autorService.buscarPorId(id);
    if (atualizado != null && mounted) {
      setState(() {
        _autor = atualizado;
      });
    }
  }

  // Consultas guardadas: não se repetem a cada redesenho da tela.
  late final Stream<List<AssistidaAutor>> _vinculosStream = _vinculoService
      .listarVinculosPorAutor(widget.autor.id ?? '');
  final Map<String, Future<Assistida?>> _assistidas = {};

  Future<Assistida?> _assistida(String id) =>
      _assistidas.putIfAbsent(id, () => _assistidaService.buscarPorId(id));

  @override
  Widget build(BuildContext context) {
    final nasc = autor.dataNascimento;
    final endereco = [
      [
        autor.logradouro,
        autor.numero,
      ].where((e) => (e ?? '').trim().isNotEmpty).join(', '),
      autor.bairro,
      [
        autor.cidade,
        autor.uf,
      ].where((e) => (e ?? '').trim().isNotEmpty).join('/'),
    ].where((e) => (e ?? '').trim().isNotEmpty).join(' · ');
    final arma = (autor.possuiArmaFogo ?? '').toLowerCase().startsWith('s');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Autor'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: autor.id == null ? null : _abrirEdicao,
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            onPressed: autor.id == null ? null : _confirmarExclusao,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: EvaColors.neutralSoft,
              backgroundImage: autor.fotoUrl != null
                  ? NetworkImage(autor.fotoUrl!)
                  : null,
              child: autor.fotoUrl == null
                  ? const Icon(
                      Icons.person,
                      size: 44,
                      color: EvaColors.textMuted,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            autor.nomeCompleto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: EvaColors.text,
            ),
          ),
          if ((autor.alcunha ?? '').isNotEmpty)
            Text(
              'Alcunha: ${autor.alcunha}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: EvaColors.textMuted),
            ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              if ((autor.situacao ?? '').isNotEmpty)
                EvaBadge(autor.situacao!, tom: EvaTom.roxo),
              if (arma)
                const EvaBadge(
                  'Possui arma de fogo',
                  tom: EvaTom.perigo,
                  icone: Icons.warning_amber_rounded,
                ),
              if (autor.flagDescumprimentoMedida == true)
                EvaBadge(
                  'Descumpriu ${autor.qtdDescumprimentos ?? 0}x',
                  tom: EvaTom.alerta,
                ),
            ],
          ),
          const SizedBox(height: 18),

          EvaSectionCard(
            titulo: 'Dados pessoais',
            icone: Icons.badge_outlined,
            child: Column(
              children: [
                EvaInfoRow(
                  'Nascimento',
                  nasc == null
                      ? null
                      : '${_formatarData(nasc)} (${_calcularIdade(nasc)} anos)',
                ),
                EvaInfoRow('Profissão', autor.profissao),
                EvaInfoRow('Telefone', autor.telefone),
                EvaInfoRow('Endereço', endereco),
                EvaInfoRow('Vínculo padrão', autor.vinculoPadrao),
              ],
            ),
          ),
          const SizedBox(height: 12),
          EvaSectionCard(
            titulo: 'Risco e histórico',
            icone: Icons.shield_outlined,
            child: Column(
              children: [
                EvaInfoRow('Situação', autor.situacao),
                EvaInfoRow('Arma de fogo', autor.possuiArmaFogo),
                EvaInfoRow(
                  'Descumpriu',
                  autor.flagDescumprimentoMedida == true
                      ? '${autor.qtdDescumprimentos ?? 0}'
                      : null,
                ),
                EvaInfoRow('Histórico', autor.historicoViolencia),
                EvaInfoRow('Observações', autor.observacoesAutor),
              ],
            ),
          ),
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Assistidas vinculadas',
            icone: Icons.link,
            child: StreamBuilder<List<AssistidaAutor>>(
              stream: _vinculosStream,
              builder: (context, vinculoSnapshot) {
                if (vinculoSnapshot.hasError) {
                  return Text(
                    'Erro ao carregar vínculos: ${vinculoSnapshot.error}',
                  );
                }
                if (!vinculoSnapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final vinculos = vinculoSnapshot.data!;
                if (vinculos.isEmpty) {
                  return const Text(
                    'Nenhuma assistida vinculada.',
                    style: TextStyle(color: EvaColors.textMuted),
                  );
                }

                return Column(
                  children: [
                    for (final v in vinculos)
                      FutureBuilder<Assistida?>(
                        future: _assistida(v.idAssistida),
                        builder: (context, snap) {
                          final a = snap.data;
                          final carregando =
                              snap.connectionState == ConnectionState.waiting;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const EvaIconSquare(
                              icone: Icons.person_outline,
                              tamanho: 36,
                            ),
                            title: Text(
                              carregando
                                  ? 'Carregando...'
                                  : (a?.nomeCompleto ??
                                        'Assistida não encontrada'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: (v.tipoVinculo ?? '').isNotEmpty
                                ? Text('Vínculo: ${v.tipoVinculo}')
                                : null,
                            trailing: a == null
                                ? null
                                : const Icon(Icons.chevron_right),
                            onTap: a == null
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          AssistidaDetailPage(assistida: a),
                                    ),
                                  ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
