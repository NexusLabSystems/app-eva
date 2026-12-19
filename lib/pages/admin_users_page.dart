import '../app_theme.dart';
import '../services/app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user_profile.dart';
import '../services/user_profile_service.dart';
import '../ui/eva_widgets.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  /// Só para os testes de tela (sem FirebaseAuth).
  static String? uidSubstituto;

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final FirebaseFirestore _db = AppFirestore.instance;
  final UserProfileService _profiles = UserProfileService();

  final TextEditingController _searchCtrl = TextEditingController();

  String _roleFilter = 'todos'; // todos | admin | gestor | guarnicao
  String _statusFilter = 'todos'; // todos | ativos | pendentes

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesFilters(Map<String, dynamic> u) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final role = (u['role'] ?? 'guarnicao').toString().toLowerCase().trim();
    final ativo = u['ativo'] == true;

    if (_roleFilter != 'todos' && role != _roleFilter) return false;

    if (_statusFilter == 'ativos' && !ativo) return false;
    if (_statusFilter == 'pendentes' && ativo) return false;

    if (q.isEmpty) return true;

    final uid = (u['uid'] ?? '').toString().toLowerCase();
    final email = (u['email'] ?? '').toString().toLowerCase();
    final nomeGuerra = (u['nomeGuerra'] ?? '').toString().toLowerCase();
    final numeroOrdem = (u['numeroOrdem'] ?? '').toString().toLowerCase();

    return uid.contains(q) ||
        email.contains(q) ||
        nomeGuerra.contains(q) ||
        numeroOrdem.contains(q);
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'admin':
        return 'Admin';
      case 'gestor':
        return 'Gestor';
      default:
        return 'Guarnição';
    }
  }

  Future<void> _openEditUserSheet({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    final isSelf = me != null && me == uid;

    String role = (data['role'] ?? 'guarnicao').toString().toLowerCase().trim();
    bool ativo = data['ativo'] == true;

    final nomeCtrl = TextEditingController(
      text: (data['nomeGuerra'] ?? '').toString(),
    );
    final ordemCtrl = TextEditingController(
      text: (data['numeroOrdem'] ?? '').toString(),
    );

    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> save() async {
              final nomeGuerra = nomeCtrl.text.trim();
              final numeroOrdem = ordemCtrl.text.trim();

              if (nomeGuerra.isEmpty || numeroOrdem.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Preencha Nome de Guerra e Número de Ordem.'),
                  ),
                );
                return;
              }

              // Proteção: evitar auto-bloqueio acidental do único admin
              if (isSelf && (!ativo || role != 'admin')) {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Confirmar alteração'),
                    content: const Text(
                      'Você está alterando seu próprio usuário para inativo '
                      'ou removendo o perfil Admin. Isso pode bloquear seu acesso.'
                      'Deseja continuar?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Continuar'),
                      ),
                    ],
                  ),
                );
                if (ok != true) return;
              }

              setSheetState(() => saving = true);
              try {
                await _db.collection('users').doc(uid).update({
                  'role': role,
                  'ativo': ativo,
                  'nomeGuerra': nomeGuerra,
                  'numeroOrdem': numeroOrdem,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (mounted) Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Usuário atualizado.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
              } finally {
                setSheetState(() => saving = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 8,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Editar usuário',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    uid,
                    style: Theme.of(
                      ctx,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nomeCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome de Guerra',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ordemCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Número de Ordem',
                      prefixIcon: Icon(Icons.confirmation_number_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: role,
                    decoration: const InputDecoration(
                      labelText: 'Perfil (role)',
                      prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                      DropdownMenuItem(value: 'gestor', child: Text('Gestor')),
                      DropdownMenuItem(
                        value: 'guarnicao',
                        child: Text('Guarnição'),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (v) => setSheetState(() => role = v ?? 'guarnicao'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: ativo,
                    onChanged: saving
                        ? null
                        : (v) => setSheetState(() => ativo = v),
                    title: const Text('Usuário ativo'),
                    subtitle: Text(
                      ativo ? 'Acesso liberado' : 'Acesso pendente/bloqueado',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: saving ? null : save,
                      child: saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Salvar alterações'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // Consultas guardadas: a busca e os filtros não refazem a leitura.
  late final String? _uid =
      AdminUsersPage.uidSubstituto ?? FirebaseAuth.instance.currentUser?.uid;
  late final Stream<AppUserProfile?>? _perfilStream = _uid == null
      ? null
      : _profiles.watchProfile(_uid);
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream = _db
      .collection('users')
      .snapshots();

  Widget _aviso(String texto) => Scaffold(
    appBar: AppBar(title: const Text('Usuários')),
    body: EvaEmptyState(icone: Icons.lock_outline, titulo: texto),
  );

  @override
  Widget build(BuildContext context) {
    if (_perfilStream == null) {
      return _aviso('Você precisa estar autenticado para acessar esta tela.');
    }

    return StreamBuilder<AppUserProfile?>(
      stream: _perfilStream,
      builder: (context, snap) {
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snap.data;
        if (profile == null) {
          return _aviso('Perfil do usuário não encontrado.');
        }
        if (!profile.isAdmin) {
          return _aviso('Acesso negado: apenas Admin pode gerenciar usuários.');
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Usuários')),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _usersStream,
            builder: (context, snapUsers) {
              if (snapUsers.hasError) {
                return EvaEmptyState(
                  icone: Icons.error_outline,
                  titulo: 'Erro ao carregar usuários',
                  texto: '${snapUsers.error}',
                );
              }
              if (!snapUsers.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final todos = snapUsers.data!.docs.map((d) {
                final m = d.data();
                m['uid'] = d.id;
                return m;
              }).toList();
              final totalAtivos = todos.where((u) => u['ativo'] == true).length;
              final totalPendentes = todos.length - totalAtivos;

              final users = todos.where(_matchesFilters).toList()
                ..sort((a, b) {
                  final aAtivo = a['ativo'] == true;
                  final bAtivo = b['ativo'] == true;
                  if (aAtivo != bAtivo) return aAtivo ? 1 : -1;
                  final an = (a['nomeGuerra'] ?? a['email'] ?? '').toString();
                  final bn = (b['nomeGuerra'] ?? b['email'] ?? '').toString();
                  return an.toLowerCase().compareTo(bn.toLowerCase());
                });

              Widget filtro(String valor, String rotulo) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(rotulo),
                  showCheckmark: false,
                  selected: _roleFilter == valor,
                  onSelected: (_) => setState(() => _roleFilter = valor),
                ),
              );

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _Contador(
                          valor: todos.length,
                          rotulo: 'Todos',
                          fundo: EvaColors.primarySoft,
                          cor: EvaColors.primary,
                          selecionado: _statusFilter == 'todos',
                          onTap: () => setState(() => _statusFilter = 'todos'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Contador(
                          valor: totalAtivos,
                          rotulo: 'Ativos',
                          fundo: EvaColors.successSoft,
                          cor: EvaColors.success,
                          selecionado: _statusFilter == 'ativos',
                          onTap: () => setState(() => _statusFilter = 'ativos'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Contador(
                          valor: totalPendentes,
                          rotulo: 'Pendentes',
                          fundo: EvaColors.warningSoft,
                          cor: EvaColors.warning,
                          selecionado: _statusFilter == 'pendentes',
                          onTap: () =>
                              setState(() => _statusFilter = 'pendentes'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Nome de guerra, nº de ordem ou e-mail',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(_searchCtrl.clear),
                            ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        filtro('todos', 'Todos os perfis'),
                        filtro('admin', 'Admin'),
                        filtro('gestor', 'Gestor'),
                        filtro('guarnicao', 'Guarnição'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (users.isEmpty)
                    const EvaEmptyState(
                      icone: Icons.person_search_outlined,
                      titulo: 'Nenhum usuário encontrado',
                    )
                  else
                    for (final u in users)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _cartaoUsuario(u),
                      ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _cartaoUsuario(Map<String, dynamic> u) {
    final uid = (u['uid'] ?? '').toString();
    final email = (u['email'] ?? '').toString();
    final nomeGuerra = (u['nomeGuerra'] ?? '').toString();
    final numeroOrdem = (u['numeroOrdem'] ?? '').toString();
    final role = (u['role'] ?? 'guarnicao').toString().toLowerCase();
    final ativo = u['ativo'] == true;
    final versao = u['versaoApp'];

    final tomPerfil = switch (role) {
      'admin' => EvaTom.perigo,
      'gestor' => EvaTom.alerta,
      _ => EvaTom.roxo,
    };

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: ativo ? EvaColors.border : EvaColors.warning,
          width: ativo ? 1 : 1.4,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openEditUserSheet(uid: uid, data: u),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              EvaIconSquare(
                icone: ativo
                    ? Icons.verified_user_outlined
                    : Icons.hourglass_empty,
                fundo: ativo ? EvaColors.primarySoft : EvaColors.warningSoft,
                cor: ativo ? EvaColors.primary : EvaColors.warning,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nomeGuerra.isNotEmpty
                          ? nomeGuerra
                          : (email.isNotEmpty ? email : uid),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EvaColors.text,
                      ),
                    ),
                    Text(
                      [
                        if (numeroOrdem.isNotEmpty) 'Nº $numeroOrdem',
                        if (email.isNotEmpty && nomeGuerra.isNotEmpty) email,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: EvaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        EvaBadge(_roleLabel(role), tom: tomPerfil),
                        ativo
                            ? const EvaBadge('Ativo', tom: EvaTom.sucesso)
                            : const EvaBadge(
                                'Aguardando liberação',
                                tom: EvaTom.alerta,
                              ),
                        if (versao is num && versao >= 2)
                          EvaBadge('App v${versao.toInt()}')
                        else
                          const EvaBadge(
                            'App desatualizado',
                            tom: EvaTom.alerta,
                            icone: Icons.system_update,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: EvaColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  final int valor;
  final String rotulo;
  final Color fundo;
  final Color cor;
  final bool selecionado;
  final VoidCallback onTap;

  const _Contador({
    required this.valor,
    required this.rotulo,
    required this.fundo,
    required this.cor,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fundo,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selecionado ? cor : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$valor',
                style: TextStyle(
                  fontFamily: AppTheme.fontHeading,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: cor,
                ),
              ),
              Text(
                rotulo,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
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
