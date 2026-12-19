import 'package:flutter/material.dart';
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

enum PeriodoVisita { total, ultimos7Dias, Definir }

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});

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
        return 'Total';
      case PeriodoVisita.ultimos7Dias:
        return 'Últimos 7 dias';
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

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final session = SessionScope.of(context);
    final cs = tema.colorScheme;
    final isDark = tema.brightness == Brightness.dark;

    // Paleta local (apenas visual) para elevar contraste e consistência do dashboard.
    final pageBg = isDark ? const Color(0xFF0B0D12) : cs.surface;
    final sectionBg = isDark
        ? const Color(0xFF10131A)
        : cs.surfaceContainerHighest;
    final sectionBorder = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.black.withOpacity(0.08);
    final chipBg = isDark ? const Color(0xFF0F1117) : cs.surfaceContainerLow;
    final chipSelectedBg = isDark
        ? cs.primary.withOpacity(0.20)
        : cs.primaryContainer;
    final chipBorder = isDark
        ? Colors.white.withOpacity(0.10)
        : Colors.black.withOpacity(0.12);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: pageBg,
        title: Text(
          'Painel Operacional',
          style: tema.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),
      body: FutureBuilder<_Totais>(
        future: _totaisFuture,
        builder: (context, totaisSnapshot) {
          if (!totaisSnapshot.hasData && !totaisSnapshot.hasError) {
            return const Center(child: CircularProgressIndicator());
          }
          if (totaisSnapshot.hasError && !totaisSnapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Erro ao carregar o painel: ${totaisSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(_recarregarTotais),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
              ),
            );
          }

          final totais = totaisSnapshot.data!;
          final totalAssistidas = totais.assistidas;
          final totalAutores = totais.autores;
          final totalVisitasPeriodo = totais.visitasPeriodo;
          final totalDescumprimentosPeriodo = totais.descumprimentosPeriodo;

          return RefreshIndicator(
            onRefresh: () async {
              setState(_recarregarTotais);
              await _totaisFuture;
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: sectionBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sectionBorder),
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 18,
                          offset: const Offset(0, 10),
                          color: Colors.black.withOpacity(isDark ? 0.40 : 0.08),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Patrulha Maria da Penha',
                          style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Dashboard Operacional da aplicação Eva -   3º BPM.',
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Período das visitas',
                          style: tema.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilterChip(
                              label: const Text('Total'),
                              selected:
                                  _periodoSelecionado == PeriodoVisita.total,
                              showCheckmark: false,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              backgroundColor: chipBg,
                              selectedColor: chipSelectedBg,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color:
                                      (_periodoSelecionado ==
                                          PeriodoVisita.total)
                                      ? cs.primary.withOpacity(0.40)
                                      : chipBorder,
                                ),
                              ),
                              labelStyle: tema.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color:
                                    (_periodoSelecionado == PeriodoVisita.total)
                                    ? cs.onPrimaryContainer
                                    : cs.onSurfaceVariant,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _periodoSelecionado = PeriodoVisita.total;
                                  _recarregarTotais();
                                });
                              },
                            ),
                            FilterChip(
                              label: const Text('Últimos 7 dias'),
                              selected:
                                  _periodoSelecionado ==
                                  PeriodoVisita.ultimos7Dias,
                              showCheckmark: false,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 8,
                              ),
                              backgroundColor: chipBg,
                              selectedColor: chipSelectedBg,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color:
                                      (_periodoSelecionado ==
                                          PeriodoVisita.ultimos7Dias)
                                      ? cs.primary.withOpacity(0.40)
                                      : chipBorder,
                                ),
                              ),
                              labelStyle: tema.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color:
                                    (_periodoSelecionado ==
                                        PeriodoVisita.ultimos7Dias)
                                    ? cs.onPrimaryContainer
                                    : cs.onSurfaceVariant,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _periodoSelecionado =
                                      PeriodoVisita.ultimos7Dias;
                                  _recarregarTotais();
                                });
                              },
                            ),
                            FilterChip(
                              label: Text(
                                _periodoSelecionado == PeriodoVisita.Definir
                                    ? _labelPeriodoCurto()
                                    : 'Definir',
                              ),
                              selected:
                                  _periodoSelecionado == PeriodoVisita.Definir,
                              showCheckmark: false,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              backgroundColor: chipBg,
                              selectedColor: chipSelectedBg,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color:
                                      (_periodoSelecionado ==
                                          PeriodoVisita.Definir)
                                      ? cs.primary.withOpacity(0.40)
                                      : chipBorder,
                                ),
                              ),
                              labelStyle: tema.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color:
                                    (_periodoSelecionado ==
                                        PeriodoVisita.Definir)
                                    ? cs.onPrimaryContainer
                                    : cs.onSurfaceVariant,
                              ),
                              onSelected: (_) async {
                                await _selecionarPeriodoDefinir();
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ====== CARDS DE RESUMO ======
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _InfoCard(
                        title: 'Assistidas cadastradas',
                        value: totalAssistidas.toString(),
                        color: Colors.purple,
                      ),
                      _InfoCard(
                        title: 'Autores cadastrados',
                        value: totalAutores.toString(),
                        color: Colors.indigo,
                      ),
                      _InfoCard(
                        title: 'Visitas no período',
                        value: totalVisitasPeriodo.toString(),
                        color: Colors.teal,
                        subtitle: _labelPeriodoCurto(),
                      ),
                      _InfoCard(
                        title: 'Descumprimentos no período',
                        value: totalDescumprimentosPeriodo.toString(),
                        color: Colors.red,
                        subtitle: _labelPeriodoCurto(),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ====== ATALHOS RÁPIDOS ======
                  Text(
                    'Atalhos rápidos',
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _AtalhoRapido(
                        icon: Icons.people,
                        label: 'Assistidas',
                        color: Colors.purple,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AssistidaListPage(),
                            ),
                          );
                        },
                      ),
                      _AtalhoRapido(
                        icon: Icons.person,
                        label: 'Autores',
                        color: Colors.indigo,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AutorListPage(),
                            ),
                          );
                        },
                      ),
                      if (!session.isGuarnicao)
                        _AtalhoRapido(
                          icon: Icons.task_alt,
                          label: 'Visitas',
                          color: Colors.teal,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const VisitaListPage(),
                              ),
                            );
                          },
                        ),
                      _AtalhoRapido(
                        icon: Icons.map,
                        label: 'Mapa assistidas',
                        color: Colors.blue,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MapaAssistidasPage(),
                            ),
                          );
                        },
                      ),
                      if (!session.isGuarnicao)
                        _AtalhoRapido(
                          icon: Icons.map_outlined,
                          label: 'Mapa visitas',
                          color: Colors.blueGrey,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const MapaVisitasPage(),
                              ),
                            );
                          },
                        ),
                      _AtalhoRapido(
                        icon: Icons.link,
                        label: 'Vínculos A×A',
                        color: Colors.orange,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const VinculoAssistidaAutorPage(),
                            ),
                          );
                        },
                      ),
                      // 🔹 NOVO ATALHO: AGENDA DO DIA
                      _AtalhoRapido(
                        icon: Icons.calendar_today,
                        label: 'Agenda do dia',
                        color: Colors.green,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const GuarnicaoAgendaPage(),
                            ),
                          );
                        },
                      ),

                      if (!session.isGuarnicao)
                        _AtalhoRapido(
                          icon: Icons.event_note,
                          label: 'Planejar escala',
                          color: Colors.pinkAccent,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const GuarnicaoPlanejadaPage(),
                              ),
                            );
                          },
                        ),

                      _AtalhoRapido(
                        icon: Icons.note_add_outlined,
                        label: 'Relatório (criar)',
                        color: Colors.brown,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  const RelatorioServicoDiaFormPage(),
                            ),
                          );
                        },
                      ),

                      if (!session.isGuarnicao)
                        _AtalhoRapido(
                          icon: Icons.list_alt,
                          label: 'Relatórios (dia)',
                          color: Colors.blueGrey,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const RelatorioServicoDiaListPage(),
                              ),
                            );
                          },
                        ),

                      if (session.isAdmin)
                        _AtalhoRapido(
                          icon: Icons.admin_panel_settings_outlined,
                          label: 'Usuários',
                          color: Colors.redAccent,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AdminUsersPage(),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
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
}

// ==== WIDGETS AUXILIARES ====

class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final Color color;

  const _InfoCard({
    required this.title,
    required this.value,
    required this.color,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final largura =
        (MediaQuery.of(context).size.width - 16 * 2 - 12) / 2; // 2 por linha

    final bg = isDark ? const Color(0xFF10131A) : cs.surfaceContainerHighest;
    final border = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.black.withOpacity(0.08);

    return SizedBox(
      width: largura,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
          boxShadow: [
            BoxShadow(
              blurRadius: 16,
              offset: const Offset(0, 10),
              color: Colors.black.withOpacity(isDark ? 0.40 : 0.08),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                  letterSpacing: 0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant.withOpacity(isDark ? 0.85 : 1.0),
                    height: 1.2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AtalhoRapido extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AtalhoRapido({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final largura =
        (MediaQuery.of(context).size.width - 16 * 2 - 12) / 2; // 2 por linha

    final bg = isDark ? const Color(0xFF10131A) : cs.surfaceContainerHighest;
    final border = isDark
        ? Colors.white.withOpacity(0.06)
        : Colors.black.withOpacity(0.08);

    return SizedBox(
      width: largura,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  blurRadius: 16,
                  offset: const Offset(0, 10),
                  color: Colors.black.withOpacity(isDark ? 0.40 : 0.08),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: color.withOpacity(isDark ? 0.35 : 0.25),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        color.withOpacity(isDark ? 0.18 : 0.14),
                        color.withOpacity(isDark ? 0.06 : 0.04),
                      ],
                    ),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
