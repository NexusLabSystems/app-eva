import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/assistida_service.dart';
import '../services/autor_service.dart';
import '../services/visita_service.dart';
import '../services/versao_service.dart';

import 'assistida_list_page.dart';
import 'autor_list_page.dart';
import 'visita_list_page.dart';
import 'mapa_assistidas_page.dart';
import 'mapa_visitas_page.dart';
import 'vinculo_assistida_autor_page.dart';
import 'guarnicao_agenda_page.dart';
import 'guarnicao_planejada_page.dart';
import 'relatorio_servico_dia_form_page.dart';
import 'relatorio_servico_dia_list_page.dart';
import 'admin_users_page.dart';
import 'session_scope.dart';
import '../app_theme.dart';
import '../ui/eva_widgets.dart';

enum PeriodoVisita { total, ultimos7Dias, Definir }

class HomeDashboardPage extends StatefulWidget {
  /// Troca de aba na barra de baixo (Agenda = 1, Assistidas = 2, Mapa = 3).
  /// Quando nulo, os atalhos abrem a tela por cima.
  final ValueChanged<int>? onIrParaAba;

  const HomeDashboardPage({super.key, this.onIrParaAba});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage> {
  final _assistidaService = AssistidaService();
  final _autorService = AutorService();
  final _visitaService = VisitaService();

  PeriodoVisita _periodoSelecionado = PeriodoVisita.total;
  DateTime? _dataInicioCustom;
  DateTime? _dataFimCustom;

  late Future<_Totais> _totaisFuture;

  @override
  void initState() {
    super.initState();
    _totaisFuture = _carregarTotais();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) VersaoService.verificar(context);
    });
    // Quem deixa o app aberto em segundo plano também recebe o aviso ao
    // voltar para ele (no máximo uma consulta a cada 6 horas).
    _ciclo = AppLifecycleListener(
      onResume: () {
        if (mounted) VersaoService.verificar(context);
      },
    );
  }

  late final AppLifecycleListener _ciclo;

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  /// Início (inclusive) e fim (exclusivo) do período selecionado.
  /// null = sem limite.
  ({DateTime? inicio, DateTime? fim}) _limitesPeriodo() {
    switch (_periodoSelecionado) {
      case PeriodoVisita.total:
        return (inicio: null, fim: null);
      case PeriodoVisita.ultimos7Dias:
        return (
          inicio: DateTime.now().subtract(const Duration(days: 7)),
          fim: null,
        );
      case PeriodoVisita.Definir:
        if (_dataInicioCustom == null || _dataFimCustom == null) {
          return (inicio: null, fim: null);
        }
        final inicio = DateTime(
          _dataInicioCustom!.year,
          _dataInicioCustom!.month,
          _dataInicioCustom!.day,
        );
        final fim = DateTime(
          _dataFimCustom!.year,
          _dataFimCustom!.month,
          _dataFimCustom!.day,
        ).add(const Duration(days: 1));
        return (inicio: inicio, fim: fim);
    }
  }

  /// Busca só as contagens (count()) em vez de baixar as coleções inteiras.
  Future<_Totais> _carregarTotais() async {
    final p = _limitesPeriodo();
    final resultados = await Future.wait([
      _assistidaService.contarAssistidas(),
      _autorService.contarAutores(),
      _visitaService.contarVisitas(inicio: p.inicio, fim: p.fim),
      _visitaService.contarVisitas(
        inicio: p.inicio,
        fim: p.fim,
        somenteDescumprimento: true,
      ),
    ]);
    return _Totais(
      assistidas: resultados[0],
      autores: resultados[1],
      visitasPeriodo: resultados[2],
      descumprimentosPeriodo: resultados[3],
    );
  }

  void _recarregarTotais() {
    _totaisFuture = _carregarTotais();
  }

  String _formatarDataCurta(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final a = dt.year.toString();
    return '$d/$m/$a';
  }

  String _labelPeriodoCurto() {
    switch (_periodoSelecionado) {
      case PeriodoVisita.total:
        return 'desde o início';
      case PeriodoVisita.ultimos7Dias:
        return 'últimos 7 dias';
      case PeriodoVisita.Definir:
        if (_dataInicioCustom != null && _dataFimCustom != null) {
          return '${_formatarDataCurta(_dataInicioCustom!)} a '
              '${_formatarDataCurta(_dataFimCustom!)}';
        }
        return 'Definir';
    }
  }

  Future<void> _selecionarPeriodoDefinir() async {
    final hoje = DateTime.now();
    final primeiro = DateTime(2020, 1, 1);
    final ultimo = DateTime(2100, 12, 31);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: primeiro,
      lastDate: ultimo,
      initialDateRange: DateTimeRange(
        start: _dataInicioCustom ?? hoje.subtract(const Duration(days: 7)),
        end: _dataFimCustom ?? hoje,
      ),
    );

    if (picked != null) {
      setState(() {
        _periodoSelecionado = PeriodoVisita.Definir;
        _dataInicioCustom = picked.start;
        _dataFimCustom = picked.end;
        _recarregarTotais();
      });
    }
  }

  static const _diasSemana = [
    'segunda-feira',
    'terça-feira',
    'quarta-feira',
    'quinta-feira',
    'sexta-feira',
    'sábado',
    'domingo',
  ];
  static const _meses = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  String _hojeExtenso() {
    final d = DateTime.now();
    return '${_diasSemana[d.weekday - 1]}, ${d.day} de ${_meses[d.month - 1]}';
  }

  String _papel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'gestor':
        return 'Gestor';
      default:
        return 'Guarnição';
    }
  }

  void _abrir(Widget pagina) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
  }

  /// Vai para a aba da barra de baixo, ou abre a tela por cima se não houver
  /// barra (ex.: em testes).
  void _abrirAba(int aba, Widget pagina) {
    final irPara = widget.onIrParaAba;
    if (irPara != null) {
      irPara(aba);
    } else {
      _abrir(pagina);
    }
  }

  void _mudarPeriodo(PeriodoVisita p) {
    if (p == PeriodoVisita.Definir) {
      _selecionarPeriodoDefinir();
      return;
    }
    setState(() {
      _periodoSelecionado = p;
      _recarregarTotais();
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final nome = (session.nomeGuerra ?? '').trim();

    final atalhos = <EvaQuickTile>[
      EvaQuickTile(
        icone: Icons.event_available_outlined,
        rotulo: 'Agenda do dia',
        onTap: () => _abrirAba(1, const GuarnicaoAgendaPage()),
      ),
      EvaQuickTile(
        icone: Icons.groups_outlined,
        rotulo: 'Assistidas',
        onTap: () => _abrirAba(2, const AssistidaListPage()),
      ),
      EvaQuickTile(
        icone: Icons.person_outline,
        rotulo: 'Autores',
        onTap: () => _abrir(const AutorListPage()),
      ),
      EvaQuickTile(
        icone: Icons.note_add_outlined,
        rotulo: 'Relatório do dia',
        onTap: () => _abrir(const RelatorioServicoDiaFormPage()),
      ),
      EvaQuickTile(
        icone: Icons.map_outlined,
        rotulo: 'Mapa',
        onTap: () => _abrirAba(3, const MapaAssistidasPage()),
      ),
      EvaQuickTile(
        icone: Icons.link,
        rotulo: 'Vínculos',
        onTap: () => _abrir(const VinculoAssistidaAutorPage()),
      ),
      if (!session.isGuarnicao) ...[
        EvaQuickTile(
          icone: Icons.task_alt,
          rotulo: 'Visitas',
          onTap: () => _abrir(const VisitaListPage()),
        ),
        EvaQuickTile(
          icone: Icons.share_location_outlined,
          rotulo: 'Mapa de visitas',
          onTap: () => _abrir(const MapaVisitasPage()),
        ),
        EvaQuickTile(
          icone: Icons.edit_calendar_outlined,
          rotulo: 'Planejar escala',
          onTap: () => _abrir(const GuarnicaoPlanejadaPage()),
        ),
        EvaQuickTile(
          icone: Icons.list_alt,
          rotulo: 'Relatórios',
          onTap: () => _abrir(const RelatorioServicoDiaListPage()),
        ),
      ],
      if (session.isAdmin)
        EvaQuickTile(
          icone: Icons.admin_panel_settings_outlined,
          rotulo: 'Usuários',
          onTap: () => _abrir(const AdminUsersPage()),
        ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () async {
            setState(_recarregarTotais);
            await _totaisFuture.catchError((_) => const _Totais.vazio());
          },
          child: ListView(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              EvaHeaderBand(
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.paddingOf(context).top + 16,
                  20,
                  22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PATRULHA MARIA DA PENHA · 3º BPM',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: EvaColors.onHeaderMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                nome.isEmpty ? 'Olá!' : 'Olá, $nome',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: AppTheme.fontHeading,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_papel(session.role)} · ${_hojeExtenso()}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: EvaColors.onHeaderMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: IconButton(
                            tooltip: 'Sair',
                            style: IconButton.styleFrom(
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                  color: EvaColors.headerBorder,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.logout, size: 20),
                            onPressed: _confirmarSaida,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    EvaHeaderSegmented<PeriodoVisita>(
                      itens: [
                        (PeriodoVisita.total, 'Total'),
                        (PeriodoVisita.ultimos7Dias, '7 dias'),
                        (
                          PeriodoVisita.Definir,
                          _periodoSelecionado == PeriodoVisita.Definir &&
                                  _dataInicioCustom != null
                              ? _labelPeriodoCurto()
                              : 'Período…',
                        ),
                      ],
                      selecionado: _periodoSelecionado,
                      onChanged: _mudarPeriodo,
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<_Totais>(
                      future: _totaisFuture,
                      builder: (context, snap) {
                        if (snap.hasError && !snap.hasData) {
                          return _ErroTotais(
                            onTentar: () => setState(_recarregarTotais),
                          );
                        }
                        final t = snap.data;
                        String n(int? v) => v == null ? '…' : v.toString();
                        final periodo = _labelPeriodoCurto();
                        return _GradeKpis(
                          cartoes: [
                            EvaKpiCard(
                              rotulo: 'Assistidas',
                              valor: n(t?.assistidas),
                              detalhe: 'cadastradas',
                              icone: Icons.groups_outlined,
                            ),
                            EvaKpiCard(
                              rotulo: 'Autores',
                              valor: n(t?.autores),
                              detalhe: 'cadastrados',
                              icone: Icons.person_outline,
                            ),
                            EvaKpiCard(
                              rotulo: 'Visitas',
                              valor: n(t?.visitasPeriodo),
                              detalhe: periodo,
                              icone: Icons.task_alt,
                            ),
                            EvaKpiCard(
                              rotulo: 'Descumprimentos',
                              valor: n(t?.descumprimentosPeriodo),
                              detalhe: periodo,
                              icone: Icons.warning_amber_rounded,
                              alerta: true,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EvaSectionTitle('Acesso rápido'),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, c) {
                        const gap = 10.0;
                        final largura = (c.maxWidth - gap * 2) / 3;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final a in atalhos)
                              SizedBox(width: largura, height: 108, child: a),
                          ],
                        );
                      },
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

  Future<void> _confirmarSaida() async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair do app?'),
        content: const Text('Você vai precisar entrar de novo com seu e-mail.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (sair == true) await FirebaseAuth.instance.signOut();
  }
}

// ==== TOTAIS DO PAINEL ====

class _Totais {
  final int assistidas;
  final int autores;
  final int visitasPeriodo;
  final int descumprimentosPeriodo;

  const _Totais({
    required this.assistidas,
    required this.autores,
    required this.visitasPeriodo,
    required this.descumprimentosPeriodo,
  });

  const _Totais.vazio()
    : assistidas = 0,
      autores = 0,
      visitasPeriodo = 0,
      descumprimentosPeriodo = 0;
}

class _GradeKpis extends StatelessWidget {
  final List<Widget> cartoes;

  const _GradeKpis({required this.cartoes});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < cartoes.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cartoes[i]),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < cartoes.length
                      ? cartoes[i + 1]
                      : const SizedBox(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ErroTotais extends StatelessWidget {
  final VoidCallback onTentar;

  const _ErroTotais({required this.onTentar});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: EvaColors.headerCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EvaColors.headerBorder),
      ),
      child: Column(
        children: [
          const Text(
            'Não foi possível carregar os números.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: EvaColors.onHeaderMuted),
              minimumSize: const Size(0, 44),
            ),
            onPressed: onTentar,
            child: const Text('Tentar de novo'),
          ),
        ],
      ),
    );
  }
}
