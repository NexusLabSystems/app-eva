import 'package:flutter/material.dart';

import '../models/assistida.dart';
import '../models/autor.dart';
import '../models/assistida_autor.dart';
import '../models/visita.dart';

import '../services/assistida_autor_service.dart';
import '../services/autor_service.dart';
import '../services/visita_service.dart';
import '../services/assistida_service.dart';

import 'visita_form_page.dart';
import 'autor_detail_page.dart';
import 'assistida_form_page.dart';

class AssistidaDetailPage extends StatefulWidget {
  final Assistida assistida;

  const AssistidaDetailPage({super.key, required this.assistida});

  @override
  State<AssistidaDetailPage> createState() => _AssistidaDetailPageState();
}

class _AssistidaDetailPageState extends State<AssistidaDetailPage> {
  final _assistidaService = AssistidaService();
  final _vinculoService = AssistidaAutorService();
  final _autorService = AutorService();
  final _visitaService = VisitaService();

  late Assistida _assistida;
  bool _dialogInativarAberto = false;

  Assistida get assistida => _assistida;

  @override
  void initState() {
    super.initState();
    _assistida = widget.assistida;
  }

  Future<void> _recarregar() async {
    final id = assistida.id;
    if (id == null) return;

    final atual = await _assistidaService.buscarPorId(id);
    if (!mounted) return;

    if (atual != null) {
      setState(() {
        _assistida = atual;
      });
    }
  }

  String _formatarDataHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  DateTime _soData(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  Widget _linhaValidadeMedida(DateTime? validade) {
    if (validade == null) {
      return const Padding(
        padding: EdgeInsets.only(top: 4),
        child: Text('Validade: não informada'),
      );
    }

    final hoje = _soData(DateTime.now());
    final v = _soData(validade);
    final dias = v.difference(hoje).inDays;

    final bool vencida = dias < 0;
    final bool venceHoje = dias == 0;
    final bool venceEmBreve = dias > 0 && dias <= 7;

    Color cor;
    IconData icone;
    String status;

    if (vencida) {
      cor = Colors.red;
      icone = Icons.warning_amber_rounded;
      status = 'VENCIDA há ${dias.abs()} dia(s)';
    } else if (venceHoje) {
      cor = Colors.deepOrange;
      icone = Icons.error_outline;
      status = 'VENCE HOJE';
    } else if (venceEmBreve) {
      cor = Colors.amber.shade800;
      icone = Icons.schedule;
      status = 'VENCE em $dias dia(s)';
    } else {
      cor = Colors.green;
      icone = Icons.verified;
      status = 'VÁLIDA ($dias dia(s) restantes)';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Validade: ${_formatarData(v)}'),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(icone, size: 18, color: cor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: cor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ✅ Banner para VENCIDA, VENCE HOJE e VENCE EM ATÉ 7 DIAS
  Widget _bannerMpuStatus(DateTime? validade) {
    if (validade == null) return const SizedBox.shrink();

    final hoje = _soData(DateTime.now());
    final v = _soData(validade);
    final dias = v.difference(hoje).inDays;

    if (!(dias < 0 || dias == 0 || (dias > 0 && dias <= 7))) {
      return const SizedBox.shrink();
    }

    final bool vencida = dias < 0;
    final bool venceHoje = dias == 0;
    final bool venceEmBreve = dias > 0 && dias <= 7;

    late final Color cor;
    late final IconData icone;
    late final String titulo;
    late final String texto;

    if (vencida) {
      cor = Colors.red;
      icone = Icons.warning_amber_rounded;
      titulo = 'ATENÇÃO: MPU VENCIDA';
      texto =
          'Vencida há ${dias.abs()} dia(s). Verifique a situação atual no processo e reavalie as medidas operacionais.';
    } else if (venceHoje) {
      cor = Colors.deepOrange;
      icone = Icons.error_outline;
      titulo = 'ATENÇÃO: MPU VENCE HOJE';
      texto =
          'A validade expira hoje. Confirme a situação no processo e registre a orientação operacional necessária.';
    } else if (venceEmBreve) {
      cor = Colors.amber.shade800;
      icone = Icons.schedule;
      titulo = 'ALERTA: MPU PRÓXIMA DO VENCIMENTO';
      texto =
          'Vence em $dias dia(s). Planeje a checagem do processo e antecipe providências (revalidação/atualização).';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cor.withOpacity(0.5)),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: cor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: cor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(texto, style: const TextStyle(height: 1.2)),
                    const SizedBox(height: 6),
                    Text(
                      'Validade informada: ${_formatarData(v)}',
                      style: TextStyle(
                        color: cor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirEdicao() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssistidaFormPage(initial: assistida),
      ),
    );
    await _recarregar();
  }

  Future<void> _abrirDialogInativar() async {
    if (assistida.id == null) return;
    if (_dialogInativarAberto) return;

    _dialogInativarAberto = true;
    try {
      final motivos = <String>[
        'Desistiu do acompanhamento',
        'MPU expirou / perdeu eficácia',
        'Mudança de endereço / área',
        'Óbito',
        'Retornou com o autor',
        'Pessoa/Endereço não localizado',
        'Outro',
      ];

      final result = await showDialog<_InativacaoResult>(
        context: context,
        builder: (_) => _InativarAssistidaDialog(motivos: motivos),
      );

      if (!mounted) return;
      if (result == null) return;

      await _assistidaService.inativarAssistida(
        assistida.id!,
        motivo: result.motivo,
        observacao: result.observacao,
        inativadaPor: result.responsavel,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Acompanhamento inativado.')),
      );

      await _recarregar();
    } finally {
      _dialogInativarAberto = false;
    }
  }

  Future<void> _confirmarReativacao() async {
    if (assistida.id == null) return;

    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reativar acompanhamento'),
        content: const Text(
          'Deseja reativar o acompanhamento desta assistida? '
          'Isso removerá o status de inativa e os dados de inativação.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reativar'),
          ),
        ],
      ),
    );

    if (confirma != true) return;

    await _assistidaService.reativarAssistida(assistida.id!);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Acompanhamento reativado.')),
    );

    await _recarregar();
  }

  Widget _bannerAcompanhamentoStatus() {
    if (assistida.ativa == true) {
      return const SizedBox.shrink();
    }

    final data = assistida.dataInativacao;
    final motivo = (assistida.motivoInativacao ?? '').trim();
    final obs = (assistida.observacaoInativacao ?? '').trim();
    final resp = (assistida.inativadaPor ?? '').trim();

    final linhas = <String>[];
    if (data != null) linhas.add('Inativada em: ${_formatarData(data)}');
    if (motivo.isNotEmpty) linhas.add('Motivo: $motivo');
    if (resp.isNotEmpty) linhas.add('Responsável: $resp');
    if (obs.isNotEmpty) linhas.add('Obs.: $obs');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        border: Border(
          left: BorderSide(color: Colors.red.shade700, width: 6),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.pause_circle_filled, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ASSISTIDA INATIVA',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  linhas.isEmpty ? 'Sem detalhes de inativação.' : linhas.join(' • '),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarExclusao() async {
    if (assistida.id == null) return;

    final confirma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir assistida'),
        content: const Text(
          'Tem certeza que deseja excluir esta assistida?\n\n'
          'Serão removidos também:\n'
          '• vínculos com autores;\n'
          '• visitas domiciliares associadas.\n\n'
          'Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirma != true) return;

    try {
      await _assistidaService.excluirAssistida(
        assistida.id!,
        fotoUrl: assistida.fotoUrl,
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Assistida excluída com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao excluir assistida: $e')),
      );
    }
  }

  Widget _linhaInfo(String label, String? value) {
    if ((value ?? '').trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('$label: $value'),
    );
  }

  Widget _linhaInfoBool(String label, bool? value) {
    if (value == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('$label: ${value ? "Sim" : "Não"}'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enderecoParts = <String>[];
    void addPart(String? v) {
      final t = (v ?? '').trim();
      if (t.isNotEmpty) enderecoParts.add(t);
    }

    addPart(assistida.logradouro);
    addPart(assistida.numero);
    addPart(assistida.bairro);

    final cidade = (assistida.cidade ?? '').trim();
    final uf = (assistida.uf ?? '').trim();
    if (cidade.isNotEmpty || uf.isNotEmpty) {
      enderecoParts.add([cidade, uf].where((s) => s.isNotEmpty).join('/'));
    }

    final endereco = enderecoParts.join(' - ');

    return Scaffold(
      appBar: AppBar(
        title: Text(assistida.nomeCompleto),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: assistida.id == null ? null : _abrirEdicao,
          ),
          IconButton(
            tooltip: assistida.ativa == true
                ? 'Inativar acompanhamento'
                : 'Reativar acompanhamento',
            icon: Icon(
              assistida.ativa == true
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_fill,
            ),
            onPressed: assistida.id == null
                ? null
                : (assistida.ativa == true
                    ? _abrirDialogInativar
                    : _confirmarReativacao),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: assistida.id == null ? null : _confirmarExclusao,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (assistida.ativa == false) {
            final confirma = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Assistida inativa'),
                content: const Text(
                  'Esta assistida está marcada como INATIVA. '
                  'Deseja registrar uma visita mesmo assim?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Registrar visita'),
                  ),
                ],
              ),
            );
            if (confirma != true) return;
          }

          if (!mounted) return;

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => VisitaFormPage(assistida: assistida),
            ),
          );
        },
        icon: const Icon(Icons.add_location_alt),
        label: Text(
          assistida.ativa == true
              ? 'Registrar visita'
              : 'Registrar visita (inativa)',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 45,
              backgroundImage:
                  assistida.fotoUrl != null ? NetworkImage(assistida.fotoUrl!) : null,
              child: assistida.fotoUrl == null
                  ? const Icon(Icons.person, size: 40)
                  : null,
            ),
          ),
          const SizedBox(height: 16),

          // ✅ Banner de status de acompanhamento (inativa)
          _bannerAcompanhamentoStatus(),

          // ✅ Banner no topo: vencida / vence hoje / vence em até 7 dias
          _bannerMpuStatus(assistida.dataValidadeMedida),

          Text('Dados da Assistida', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _linhaInfo('Nome', assistida.nomeCompleto),
                  _linhaInfo('Idade', assistida.idade?.toString()),
                  _linhaInfo('RG', assistida.rg),
                  _linhaInfo('CPF', assistida.cpf),
                  _linhaInfo('Telefone principal', assistida.telefonePrincipal),
                  _linhaInfo('Telefone secundário (emergência)', assistida.telefoneAlternativo),
                  _linhaInfo('Guarnição', assistida.guarnicaoPmp),
                  if (endereco.trim().isNotEmpty) _linhaInfo('Endereço', endereco),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text('Fiscalização / Perfil Social', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _linhaInfo('Local da fiscalização', assistida.localFiscalizacao),
                  _linhaInfo('Melhor turno', assistida.melhorTurnoFiscalizacao),
                  _linhaInfo('Estado civil', assistida.estadoCivil),

                  const SizedBox(height: 8),
                  _linhaInfoBool('Possui filhos', assistida.possuiFilhos),
                  _linhaInfo('Quantidade de filhos', assistida.quantidadeFilhos),
                  _linhaInfo('Faixa etária dos filhos', assistida.faixaEtariaFilhos),

                  const SizedBox(height: 8),
                  _linhaInfoBool('Possui filhos com o agressor', assistida.possuiFilhosComAgressor),
                  _linhaInfo('Qtd. filhos com o agressor', assistida.quantidadeFilhosComAgressor),

                  const SizedBox(height: 8),
                  _linhaInfo('Profissão', assistida.profissao),
                  _linhaInfo('Local de trabalho', assistida.localTrabalho),
                  _linhaInfo('Responsável pelo sustento', assistida.principalResponsavelSustento),

                  const SizedBox(height: 8),
                  _linhaInfo('Benefício do governo', assistida.beneficioGoverno),
                  _linhaInfoBool('Possui NIS', assistida.possuiNis),
                  _linhaInfo('Nº do NIS', assistida.numeroNis),

                  const SizedBox(height: 8),
                  _linhaInfo(
                    'Tipo(s) de violência sofrida',
                    assistida.tiposViolenciaSofrida.isEmpty
                        ? null
                        : assistida.tiposViolenciaSofrida.join(', '),
                  ),
                  _linhaInfo('Local da agressão', assistida.localAgressao),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text('Medida Protetiva', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((assistida.numeroProcesso ?? '').isNotEmpty)
                    Text('Nº processo: ${assistida.numeroProcesso}'),
                  if ((assistida.situacaoMedida ?? '').isNotEmpty)
                    Text('Situação: ${assistida.situacaoMedida}'),
                  if ((assistida.tipoMedidaPrincipal ?? '').isNotEmpty)
                    Text('Tipo principal: ${assistida.tipoMedidaPrincipal}'),
                  if (assistida.dataConcessaoMedida != null)
                    Text('Concessão: ${_formatarDataHora(assistida.dataConcessaoMedida!)}'),
                  _linhaValidadeMedida(assistida.dataValidadeMedida),
                  if ((assistida.outrosDetalhesMedida ?? '').isNotEmpty)
                    Text('Detalhes: ${assistida.outrosDetalhesMedida}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text('Classificação de Risco', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((assistida.grauRisco ?? '').isNotEmpty)
                    Text('Grau de risco: ${assistida.grauRisco}'),
                  if (assistida.dataAvaliacaoRisco != null)
                    Text('Avaliação em: ${_formatarDataHora(assistida.dataAvaliacaoRisco!)}'),
                  if ((assistida.responsavelAvaliacao ?? '').isNotEmpty)
                    Text('Responsável: ${assistida.responsavelAvaliacao}'),
                  if ((assistida.observacoesGerais ?? '').isNotEmpty)
                    Text('Obs.: ${assistida.observacoesGerais}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text('Autores vinculados', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          StreamBuilder<List<AssistidaAutor>>(
            stream: _vinculoService.listarVinculosPorAssistida(assistida.id ?? ''),
            builder: (context, vinculoSnapshot) {
              if (vinculoSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (vinculoSnapshot.hasError) {
                return Text('Erro ao carregar vínculos: ${vinculoSnapshot.error}');
              }

              final vinculos = vinculoSnapshot.data ?? [];
              if (vinculos.isEmpty) return const Text('Nenhum autor vinculado.');

              return Column(
                children: vinculos.map((v) {
                  return FutureBuilder<Autor?>(
                    future: _autorService.buscarPorId(v.idAutor),
                    builder: (context, autorSnapshot) {
                      if (autorSnapshot.connectionState == ConnectionState.waiting) {
                        return const ListTile(title: Text('Carregando autor...'));
                      }
                      if (autorSnapshot.hasError) {
                        return ListTile(
                          title: Text('Erro ao carregar autor: ${autorSnapshot.error}'),
                        );
                      }
                      final autor = autorSnapshot.data;
                      if (autor == null) {
                        return const ListTile(title: Text('Autor não encontrado'));
                      }

                      return ListTile(
                        title: Text(autor.nomeCompleto),
                        subtitle: Text(
                          [
                            if ((v.tipoVinculo ?? '').isNotEmpty) 'Vínculo: ${v.tipoVinculo}',
                            if ((autor.situacao ?? '').isNotEmpty) 'Situação: ${autor.situacao}',
                          ].join(' • '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AutorDetailPage(autor: autor),
                            ),
                          );
                        },
                      );
                    },
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 16),

          Text('Visitas domiciliares', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          StreamBuilder<List<Visita>>(
            stream: _visitaService.listarPorAssistida(assistida.id ?? ''),
            builder: (context, visitaSnapshot) {
              if (visitaSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (visitaSnapshot.hasError) {
                return Text('Erro ao carregar visitas: ${visitaSnapshot.error}');
              }

              final visitas = visitaSnapshot.data ?? [];
              if (visitas.isEmpty) return const Text('Nenhuma visita registrada.');

              return Column(
                children: visitas.map((v) {
                  return ListTile(
                    leading: Icon(
                      v.houveDescumprimento ? Icons.report : Icons.check_circle,
                      color: v.houveDescumprimento ? Colors.red : Colors.green,
                    ),
                    title: Text(_formatarDataHora(v.dataHora)),
                    subtitle: Text(
                      [
                        if ((v.situacaoEncontrada ?? '').isNotEmpty) v.situacaoEncontrada!,
                        if ((v.guarnicao ?? '').isNotEmpty) 'Guarnição: ${v.guarnicao}',
                      ].join(' • '),
                    ),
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

/// Resultado do diálogo de inativação.
class _InativacaoResult {
  final String motivo;
  final String? responsavel;
  final String? observacao;

  const _InativacaoResult({
    required this.motivo,
    this.responsavel,
    this.observacao,
  });
}

/// Diálogo isolado (Stateful) para evitar:
/// - RenderFlex overflow (scrollable)
/// - TextEditingController disposed cedo demais
class _InativarAssistidaDialog extends StatefulWidget {
  final List<String> motivos;

  const _InativarAssistidaDialog({required this.motivos});

  @override
  State<_InativarAssistidaDialog> createState() => _InativarAssistidaDialogState();
}

class _InativarAssistidaDialogState extends State<_InativarAssistidaDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _motivoSelecionado;

  final _obsController = TextEditingController();
  final _respController = TextEditingController();

  @override
  void dispose() {
    _obsController.dispose();
    _respController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Inativar acompanhamento'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _motivoSelecionado,
              isExpanded: true,
              items: widget.motivos
                  .map(
                    (m) => DropdownMenuItem<String>(
                      value: m,
                      child: Text(
                        m,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              decoration: const InputDecoration(
                labelText: 'Motivo',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Selecione um motivo'
                  : null,
              onChanged: (v) {
                setState(() {
                  _motivoSelecionado = v;
                });
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _respController,
              decoration: const InputDecoration(
                labelText: 'Responsável (opcional)',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _obsController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Observação (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;

            final motivo = _motivoSelecionado!.trim();
            final resp = _respController.text.trim();
            final obs = _obsController.text.trim();

            Navigator.of(context).pop(
              _InativacaoResult(
                motivo: motivo,
                responsavel: resp.isEmpty ? null : resp,
                observacao: obs.isEmpty ? null : obs,
              ),
            );
          },
          child: const Text('Inativar'),
        ),
      ],
    );
  }
}
