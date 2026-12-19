import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';
import 'admin_users_page.dart';
import 'assistida_list_page.dart';
import 'autor_list_page.dart';
import 'guarnicao_agenda_page.dart';
import 'guarnicao_planejada_page.dart';
import 'home_dashboard_page.dart';
import 'mapa_assistidas_page.dart';
import 'mapa_visitas_page.dart';
import 'relatorio_servico_dia_form_page.dart';
import 'relatorio_servico_dia_list_page.dart';
import 'session_scope.dart';
import 'vinculo_assistida_autor_page.dart';
import 'visita_list_page.dart';

/// Estrutura principal com a barra de navegação embaixo:
/// Início · Agenda · Assistidas · Mapa · Mais.
///
/// Cada aba só é montada na primeira vez que é aberta e depois fica guardada,
/// para não refazer as leituras no Firestore a cada troca de aba.
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _aba = 0;
  final _abertas = <int>{0};

  void _irPara(int aba) {
    setState(() {
      _aba = aba;
      _abertas.add(aba);
    });
  }

  Widget _pagina(int aba) {
    switch (aba) {
      case 0:
        return HomeDashboardPage(onIrParaAba: _irPara);
      case 1:
        return const GuarnicaoAgendaPage();
      case 2:
        return const AssistidaListPage();
      case 3:
        return const MapaAssistidasPage();
      default:
        return const _MaisPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _aba == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _irPara(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _aba,
          children: [
            for (var i = 0; i < 5; i++)
              _abertas.contains(i)
                  ? TickerMode(enabled: i == _aba, child: _pagina(i))
                  : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _aba,
          onDestinationSelected: _irPara,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_available_outlined),
              selectedIcon: Icon(Icons.event_available),
              label: 'Agenda',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Assistidas',
            ),
            NavigationDestination(
              icon: Icon(Icons.location_on_outlined),
              selectedIcon: Icon(Icons.location_on),
              label: 'Mapa',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu),
              selectedIcon: Icon(Icons.menu_open),
              label: 'Mais',
            ),
          ],
        ),
      ),
    );
  }
}

/// Aba "Mais": as demais telas, conforme o perfil do usuário.
class _MaisPage extends StatelessWidget {
  const _MaisPage();

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    void abrir(Widget p) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => p));

    final nome = (session.nomeGuerra ?? '').trim();
    final papel = switch (session.role) {
      'admin' => 'Admin',
      'gestor' => 'Gestor',
      _ => 'Guarnição',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Mais')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          EvaSectionCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: EvaColors.primarySoft,
                  child: Text(
                    nome.isEmpty ? '?' : nome[0].toUpperCase(),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontHeading,
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: EvaColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nome.isEmpty ? 'Usuário' : nome,
                        style: const TextStyle(
                          fontFamily: AppTheme.fontHeading,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          papel,
                          if ((session.numeroOrdem ?? '').isNotEmpty)
                            'Nº ${session.numeroOrdem}',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          color: EvaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _Grupo('Cadastros'),
          _Item(
            Icons.person_outline,
            'Autores',
            () => abrir(const AutorListPage()),
          ),
          _Item(
            Icons.link,
            'Vínculos assistida × autor',
            () => abrir(const VinculoAssistidaAutorPage()),
          ),
          const SizedBox(height: 16),
          const _Grupo('Serviço'),
          _Item(
            Icons.note_add_outlined,
            'Relatório do dia (criar)',
            () => abrir(const RelatorioServicoDiaFormPage()),
          ),
          if (!session.isGuarnicao) ...[
            _Item(
              Icons.list_alt,
              'Relatórios de serviço',
              () => abrir(const RelatorioServicoDiaListPage()),
            ),
            _Item(
              Icons.edit_calendar_outlined,
              'Planejar escala',
              () => abrir(const GuarnicaoPlanejadaPage()),
            ),
            _Item(
              Icons.task_alt,
              'Visitas',
              () => abrir(const VisitaListPage()),
            ),
            _Item(
              Icons.share_location_outlined,
              'Mapa de visitas',
              () => abrir(const MapaVisitasPage()),
            ),
          ],
          if (session.isAdmin) ...[
            const SizedBox(height: 16),
            const _Grupo('Administração'),
            _Item(
              Icons.admin_panel_settings_outlined,
              'Usuários',
              () => abrir(const AdminUsersPage()),
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: EvaColors.danger,
              side: const BorderSide(color: EvaColors.border),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Sair do app'),
            onPressed: () async {
              final sair = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sair do app?'),
                  content: const Text(
                    'Você vai precisar entrar de novo com seu e-mail.',
                  ),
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
            },
          ),
        ],
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  final String texto;
  const _Grupo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        texto.toUpperCase(),
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
          color: EvaColors.textMuted,
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  final IconData icone;
  final String texto;
  final VoidCallback onTap;

  const _Item(this.icone, this.texto, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: EvaColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                EvaIconSquare(icone: icone, tamanho: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    texto,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: EvaColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
