import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';
import '../ui/foto_ampliada.dart';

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
    final id = widget.assistida.id ?? '';
    _vinculosStream = _vinculoService.listarVinculosPorAssistida(id);
    _visitasStream = _visitaService.listarPorAssistida(id);
  }

  // Guardados no estado para não refazer a consulta a cada redesenho.
  late final Stream<List<AssistidaAutor>> _vinculosStream;
  late final Stream<List<Visita>> _visitasStream;
  final Map<String, Future<Autor?>> _autoresFuture = {};
  bool _todasVisitas = false;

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
      return const EvaInfoRow('Validade', 'Não informada');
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
      cor = EvaColors.danger;
      icone = Icons.warning_amber_rounded;
      status = 'Vencida há ${dias.abs()} dia(s)';
    } else if (venceHoje) {
      cor = EvaColors.warning;
      icone = Icons.error_outline;
      status = 'Vence hoje';
    } else if (venceEmBreve) {
      cor = EvaColors.warning;
      icone = Icons.schedule;
      status = 'Vence em $dias dia(s)';
    } else {
      cor = EvaColors.success;
      icone = Icons.verified;
      status = 'Válida · faltam $dias dia(s)';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EvaInfoRow('Validade', _formatarData(v)),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(icone, size: 18, color: cor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(color: cor, fontWeight: FontWeight.w600),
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
      cor = EvaColors.danger;
      icone = Icons.warning_amber_rounded;
      titulo = 'ATENÇÃO: MPU VENCIDA';
      texto =
          'Vencida há ${dias.abs()} dia(s). Verifique a situação atual no processo e reavalie as medidas operacionais.';
    } else if (venceHoje) {
      cor = EvaColors.warning;
      icone = Icons.error_outline;
      titulo = 'ATENÇÃO: MPU VENCE HOJE';
      texto =
          'A validade expira hoje. Confirme a situação no processo e registre a orientação operacional necessária.';
    } else if (venceEmBreve) {
      cor = EvaColors.warning;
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
                      style: TextStyle(fontWeight: FontWeight.w800, color: cor),
                    ),
                    const SizedBox(height: 4),
                    Text(texto, style: const TextStyle(height: 1.2)),
                    const SizedBox(height: 6),
                    Text(
                      'Validade informada: ${_formatarData(v)}',
                      style: TextStyle(color: cor, fontWeight: FontWeight.w600),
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
      MaterialPageRoute(builder: (_) => AssistidaFormPage(initial: assistida)),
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

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Acompanhamento reativado.')));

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
        color: EvaColors.dangerSoft,
        border: Border(left: BorderSide(color: EvaColors.danger, width: 6)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.pause_circle_filled, color: EvaColors.danger),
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
                  linhas.isEmpty
                      ? 'Sem detalhes de inativação.'
                      : linhas.join(' • '),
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao excluir assistida: $e')));
    }
  }

  String _soDigitos(String s) => s.replaceAll(RegExp(r'\D'), '');

  String? get _telefone {
    final t = (assistida.telefonePrincipal ?? '').trim();
    if (t.isNotEmpty) return t;
    final w = (assistida.telefoneWhatsapp ?? '').trim();
    return w.isEmpty ? null : w;
  }

  String? get _whatsapp {
    final w = (assistida.telefoneWhatsapp ?? '').trim();
    if (w.isNotEmpty) return w;
    return _telefone;
  }

  Future<void> _abrirUrl(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Não foi possível abrir.')));
    }
  }

  void _ligar() {
    final t = _telefone;
    if (t == null) return;
    _abrirUrl(Uri(scheme: 'tel', path: _soDigitos(t)));
  }

  void _abrirWhatsapp() {
    final t = _whatsapp;
    if (t == null) return;
    var d = _soDigitos(t);
    if (d.length <= 11) d = '55$d';
    _abrirUrl(Uri.parse('https://wa.me/$d'));
  }

  void _abrirRota(String endereco) {
    final lat = assistida.latitude;
    final lng = assistida.longitude;
    final destino = (lat != null && lng != null) ? '$lat,$lng' : endereco;
    if (destino.trim().isEmpty) return;
    _abrirUrl(
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destino,
      }),
    );
  }

  Widget _foto(BuildContext context) {
    final url = (assistida.fotoUrl ?? '').trim();
    if (url.isEmpty) {
      return const CircleAvatar(
        radius: 44,
        backgroundColor: EvaColors.primarySoft,
        child: Icon(Icons.person, size: 44, color: EvaColors.primary),
      );
    }
    return Semantics(
      button: true,
      label: 'Ampliar foto',
      child: GestureDetector(
        onTap: () => FotoAmpliada.abrir(
          context,
          url: url,
          titulo: assistida.nomeCompleto,
        ),
        child: Hero(
          tag: url,
          child: CircleAvatar(
            radius: 44,
            backgroundColor: EvaColors.primarySoft,
            backgroundImage: NetworkImage(url),
          ),
        ),
      ),
    );
  }

  Future<void> _registrarVisita() async {
    if (assistida.ativa == false) {
      final confirma = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Assistida inativa'),
          content: const Text(
            'Esta assistida está marcada como inativa. '
            'Deseja registrar mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      );
      if (confirma != true) return;
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VisitaFormPage(assistida: assistida)),
    );
  }

  String? _simNao(bool? v) => v == null ? null : (v ? 'Sim' : 'Não');

  /// Só mostra as linhas preenchidas.
  List<Widget> _linhas(List<(String, String?)> itens) => [
    for (final (r, v) in itens)
      if ((v ?? '').trim().isNotEmpty) EvaInfoRow(r, v),
  ];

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

    final endereco = enderecoParts.join(', ');
    final temCoord = assistida.temLocalizacao;
    final nomeSocial = (assistida.nomeSocial ?? '').trim();

    final perfilSocial = _linhas([
      ('Local da fiscalização', assistida.localFiscalizacao),
      ('Melhor turno', assistida.melhorTurnoFiscalizacao),
      ('Estado civil', assistida.estadoCivil),
      ('Possui filhos', _simNao(assistida.possuiFilhos)),
      ('Quantidade de filhos', assistida.quantidadeFilhos),
      ('Faixa etária dos filhos', assistida.faixaEtariaFilhos),
      ('Filhos com o agressor', _simNao(assistida.possuiFilhosComAgressor)),
      ('Qtd. filhos c/ agressor', assistida.quantidadeFilhosComAgressor),
      ('Profissão', assistida.profissao),
      ('Local de trabalho', assistida.localTrabalho),
      ('Sustento', assistida.principalResponsavelSustento),
      ('Benefício do governo', assistida.beneficioGoverno),
      ('Possui NIS', _simNao(assistida.possuiNis)),
      ('Nº do NIS', assistida.numeroNis),
      (
        'Violência sofrida',
        assistida.tiposViolenciaSofrida.isEmpty
            ? null
            : assistida.tiposViolenciaSofrida.join(', '),
      ),
      ('Local da agressão', assistida.localAgressao),
    ]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assistida'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: assistida.id == null ? null : _abrirEdicao,
          ),
          PopupMenuButton<String>(
            tooltip: 'Mais opções',
            enabled: assistida.id != null,
            onSelected: (v) {
              switch (v) {
                case 'inativar':
                  _abrirDialogInativar();
                case 'reativar':
                  _confirmarReativacao();
                case 'excluir':
                  _confirmarExclusao();
              }
            },
            itemBuilder: (_) => [
              if (assistida.ativa == true)
                const PopupMenuItem(
                  value: 'inativar',
                  child: ListTile(
                    leading: Icon(Icons.pause_circle_outline),
                    title: Text('Inativar acompanhamento'),
                  ),
                )
              else
                const PopupMenuItem(
                  value: 'reativar',
                  child: ListTile(
                    leading: Icon(Icons.play_circle_outline),
                    title: Text('Reativar acompanhamento'),
                  ),
                ),
              const PopupMenuItem(
                value: 'excluir',
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: EvaColors.danger),
                  title: Text(
                    'Excluir assistida',
                    style: TextStyle(color: EvaColors.danger),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          // Cabeçalho
          Center(child: _foto(context)),
          const SizedBox(height: 12),
          Text(
            assistida.nomeCompleto,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTheme.fontHeading,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: EvaColors.text,
            ),
          ),
          if (nomeSocial.isNotEmpty)
            Text(
              'Nome social: $nomeSocial',
              textAlign: TextAlign.center,
              style: const TextStyle(color: EvaColors.textMuted),
            ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              EvaBadge.risco(assistida.grauRisco),
              if (assistida.ativa == false)
                const EvaBadge('Inativa', tom: EvaTom.perigo)
              else
                const EvaBadge('Em acompanhamento', tom: EvaTom.roxo),
              if ((assistida.guarnicaoPmp ?? '').trim().isNotEmpty)
                EvaBadge(assistida.guarnicaoPmp!.trim()),
            ],
          ),
          const SizedBox(height: 18),

          // Ações rápidas
          Row(
            children: [
              Expanded(
                child: _Acao(
                  icone: Icons.add_task,
                  rotulo: 'Registrar',
                  destaque: true,
                  onTap: _registrarVisita,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Acao(
                  icone: Icons.call_outlined,
                  rotulo: 'Ligar',
                  onTap: _telefone == null ? null : _ligar,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Acao(
                  icone: Icons.chat_outlined,
                  rotulo: 'WhatsApp',
                  onTap: _whatsapp == null ? null : _abrirWhatsapp,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Acao(
                  icone: Icons.directions_outlined,
                  rotulo: 'Rota',
                  onTap: (temCoord || endereco.isNotEmpty)
                      ? () => _abrirRota(endereco)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _bannerAcompanhamentoStatus(),
          _bannerMpuStatus(assistida.dataValidadeMedida),

          EvaSectionCard(
            titulo: 'Medida protetiva',
            icone: Icons.gavel_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._linhas([
                  ('Nº do processo', assistida.numeroProcesso),
                  ('Vara / comarca', assistida.varaComarca),
                  ('Situação', assistida.situacaoMedida),
                  ('Tipo principal', assistida.tipoMedidaPrincipal),
                  (
                    'Concessão',
                    assistida.dataConcessaoMedida == null
                        ? null
                        : _formatarData(assistida.dataConcessaoMedida!),
                  ),
                ]),
                _linhaValidadeMedida(assistida.dataValidadeMedida),
                ..._linhas([('Detalhes', assistida.outrosDetalhesMedida)]),
              ],
            ),
          ),
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Endereço e contato',
            icone: Icons.home_outlined,
            child: Column(
              children: _linhas([
                ('Endereço', endereco),
                ('Complemento', assistida.complemento),
                ('Ponto de ref.', assistida.pontoReferencia),
                ('Telefone', assistida.telefonePrincipal),
                ('WhatsApp', assistida.telefoneWhatsapp),
                ('Tel. emergência', assistida.telefoneAlternativo),
                ('Contato de ref.', assistida.contatoReferenciaNome),
                ('Tel. contato ref.', assistida.contatoReferenciaTelefone),
              ]),
            ),
          ),
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Dados pessoais e risco',
            icone: Icons.badge_outlined,
            child: Column(
              children: _linhas([
                ('Idade', assistida.idade?.toString()),
                ('RG', assistida.rg),
                ('CPF', assistida.cpf),
                ('Grau de risco', assistida.grauRisco),
                (
                  'Avaliação em',
                  assistida.dataAvaliacaoRisco == null
                      ? null
                      : _formatarData(assistida.dataAvaliacaoRisco!),
                ),
                ('Responsável', assistida.responsavelAvaliacao),
                ('Observações', assistida.observacoesGerais),
              ]),
            ),
          ),
          if (perfilSocial.isNotEmpty) ...[
            const SizedBox(height: 12),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: EvaColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  leading: const EvaIconSquare(
                    icone: Icons.diversity_1_outlined,
                    tamanho: 32,
                  ),
                  title: const Text(
                    'Fiscalização e perfil social',
                    style: TextStyle(
                      fontFamily: AppTheme.fontHeading,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  children: perfilSocial,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          EvaSectionCard(
            titulo: 'Autores vinculados',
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
                  return const Center(child: CircularProgressIndicator());
                }

                final vinculos = vinculoSnapshot.data!;
                if (vinculos.isEmpty) {
                  return const Text(
                    'Nenhum autor vinculado.',
                    style: TextStyle(color: EvaColors.textMuted),
                  );
                }

                return Column(
                  children: vinculos.map((v) {
                    return FutureBuilder<Autor?>(
                      future: _autoresFuture.putIfAbsent(
                        v.idAutor,
                        () => _autorService.buscarPorId(v.idAutor),
                      ),
                      builder: (context, autorSnapshot) {
                        if (autorSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Carregando autor...'),
                          );
                        }
                        final autor = autorSnapshot.data;
                        if (autorSnapshot.hasError || autor == null) {
                          return const ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Autor não encontrado'),
                          );
                        }

                        final sub = [
                          if ((v.tipoVinculo ?? '').isNotEmpty) v.tipoVinculo!,
                          if ((autor.situacao ?? '').isNotEmpty)
                            autor.situacao!,
                        ].join(' · ');

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: EvaColors.neutralSoft,
                            child: Icon(
                              Icons.person_outline,
                              color: EvaColors.textMuted,
                            ),
                          ),
                          title: Text(
                            autor.nomeCompleto,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: sub.isEmpty ? null : Text(sub),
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
          ),
          const SizedBox(height: 12),

          StreamBuilder<List<Visita>>(
            stream: _visitasStream,
            builder: (context, visitaSnapshot) {
              final visitas = visitaSnapshot.data ?? const <Visita>[];
              final mostrar = _todasVisitas
                  ? visitas
                  : visitas.take(5).toList();

              Widget conteudo;
              if (visitaSnapshot.hasError) {
                conteudo = Text(
                  'Erro ao carregar visitas: ${visitaSnapshot.error}',
                );
              } else if (!visitaSnapshot.hasData) {
                conteudo = const Center(child: CircularProgressIndicator());
              } else if (visitas.isEmpty) {
                conteudo = const Text(
                  'Nenhuma visita registrada.',
                  style: TextStyle(color: EvaColors.textMuted),
                );
              } else {
                conteudo = Column(
                  children: [
                    for (final v in mostrar)
                      _LinhaVisita(
                        visita: v,
                        quando: _formatarDataHora(v.dataHora),
                      ),
                    if (visitas.length > 5)
                      TextButton(
                        onPressed: () =>
                            setState(() => _todasVisitas = !_todasVisitas),
                        child: Text(
                          _todasVisitas
                              ? 'Mostrar só as últimas'
                              : 'Ver todas (${visitas.length})',
                        ),
                      ),
                  ],
                );
              }

              return EvaSectionCard(
                titulo: visitaSnapshot.hasData
                    ? 'Visitas (${visitas.length})'
                    : 'Visitas',
                icone: Icons.task_alt,
                child: conteudo,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Acao extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final VoidCallback? onTap;
  final bool destaque;

  const _Acao({
    required this.icone,
    required this.rotulo,
    required this.onTap,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    final ativo = onTap != null;
    final fundo = destaque ? EvaColors.primary : EvaColors.surface;
    final cor = destaque
        ? Colors.white
        : (ativo
              ? EvaColors.primary
              : EvaColors.textMuted.withValues(alpha: 0.5));
    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: destaque ? EvaColors.primary : EvaColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Icon(icone, color: cor, size: 22),
              const SizedBox(height: 6),
              Text(
                rotulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinhaVisita extends StatelessWidget {
  final Visita visita;
  final String quando;

  const _LinhaVisita({required this.visita, required this.quando});

  @override
  Widget build(BuildContext context) {
    final desc = visita.houveDescumprimento;
    final sub = [
      if ((visita.situacaoEncontrada ?? '').isNotEmpty)
        visita.situacaoEncontrada!,
      if ((visita.guarnicao ?? '').isNotEmpty) visita.guarnicao!,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: desc ? EvaColors.dangerSoft : EvaColors.successSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              desc ? Icons.warning_amber_rounded : Icons.check,
              size: 18,
              color: desc ? EvaColors.danger : EvaColors.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quando,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(
                    sub,
                    style: const TextStyle(
                      fontSize: 13,
                      color: EvaColors.textMuted,
                    ),
                  ),
                if (desc)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: EvaBadge('Descumprimento', tom: EvaTom.perigo),
                  ),
              ],
            ),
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
  State<_InativarAssistidaDialog> createState() =>
      _InativarAssistidaDialogState();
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
                      child: Text(m, overflow: TextOverflow.ellipsis),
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
