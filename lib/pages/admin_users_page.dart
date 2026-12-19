import '../app_theme.dart';
import '../services/app_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user_profile.dart';
import '../services/user_profile_service.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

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

  Color _roleColor(String role) {
    switch (role) {
      case 'admin':
        return EvaColors.danger;
      case 'gestor':
        return EvaColors.warning;
      default:
        return EvaColors.primary;
    }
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

    final nomeCtrl =
        TextEditingController(text: (data['nomeGuerra'] ?? '').toString());
    final ordemCtrl =
        TextEditingController(text: (data['numeroOrdem'] ?? '').toString());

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
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erro ao salvar: $e')),
                );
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
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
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
                      DropdownMenuItem(value: 'guarnicao', child: Text('Guarnição')),
                    ],
                    onChanged: saving
                        ? null
                        : (v) => setSheetState(() => role = v ?? 'guarnicao'),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: ativo,
                    onChanged: saving ? null : (v) => setSheetState(() => ativo = v),
                    title: const Text('Usuário ativo'),
                    subtitle: Text(ativo ? 'Acesso liberado' : 'Acesso pendente/bloqueado'),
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

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Usuários')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('Você precisa estar autenticado para acessar esta tela.'),
          ),
        ),
      );
    }

    return StreamBuilder<AppUserProfile?>(
      stream: _profiles.watchProfile(uid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snap.data;
        if (profile == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Usuários')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Perfil do usuário não encontrado no Firestore.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      child: const Text('Sair'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!profile.isAdmin) {
          return Scaffold(
            appBar: AppBar(title: const Text('Usuários')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Acesso negado: apenas Admin pode gerenciar usuários.'),
              ),
            ),
          );
        }

        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;

        final pageBg = isDark ? const Color(0xFF0B0D12) : cs.surface;
        final cardBg = isDark ? const Color(0xFF10131A) : cs.surfaceContainerHighest;
        final cardBorder = isDark
            ? Colors.white.withOpacity(0.06)
            : Colors.black.withOpacity(0.08);

        return Scaffold(
          backgroundColor: pageBg,
          appBar: AppBar(
            backgroundColor: pageBg,
            elevation: 0,
            title: Text(
              'Gerenciar usuários',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Sair',
                icon: const Icon(Icons.logout),
                onPressed: () => FirebaseAuth.instance.signOut(),
              ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                // Busca + filtros
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cardBorder),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 16,
                        offset: const Offset(0, 10),
                        color: Colors.black.withOpacity(isDark ? 0.40 : 0.08),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Buscar por Nome de Guerra, Nº Ordem, email ou UID',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchCtrl.text.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () => setState(_searchCtrl.clear),
                                  ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _roleFilter,
                                decoration: const InputDecoration(
                                  labelText: 'Perfil',
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'todos', child: Text('Todos')),
                                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                                  DropdownMenuItem(value: 'gestor', child: Text('Gestor')),
                                  DropdownMenuItem(value: 'guarnicao', child: Text('Guarnição')),
                                ],
                                onChanged: (v) => setState(() => _roleFilter = v ?? 'todos'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _statusFilter,
                                decoration: const InputDecoration(
                                  labelText: 'Status',
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'todos', child: Text('Todos')),
                                  DropdownMenuItem(value: 'ativos', child: Text('Ativos')),
                                  DropdownMenuItem(value: 'pendentes', child: Text('Pendentes')),
                                ],
                                onChanged: (v) => setState(() => _statusFilter = v ?? 'todos'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _db.collection('users').snapshots(),
                    builder: (context, snapUsers) {
                      if (snapUsers.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapUsers.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text('Erro ao carregar usuários: ${snapUsers.error}'),
                          ),
                        );
                      }

                      final docs = snapUsers.data?.docs ?? [];
                      final users = docs.map((d) {
                        final m = d.data();
                        m['uid'] = d.id;
                        return m;
                      }).where(_matchesFilters).toList();

                      users.sort((a, b) {
                        final aAtivo = a['ativo'] == true;
                        final bAtivo = b['ativo'] == true;
                        if (aAtivo != bAtivo) return aAtivo ? 1 : -1;

                        final an = (a['nomeGuerra'] ?? a['email'] ?? '').toString();
                        final bn = (b['nomeGuerra'] ?? b['email'] ?? '').toString();
                        return an.toLowerCase().compareTo(bn.toLowerCase());
                      });

                      if (users.isEmpty) {
                        return Center(
                          child: Text(
                            'Nenhum usuário encontrado.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        itemCount: users.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final u = users[i];

                          final uid = (u['uid'] ?? '').toString();
                          final email = (u['email'] ?? '').toString();
                          final nomeGuerra = (u['nomeGuerra'] ?? '').toString();
                          final numeroOrdem = (u['numeroOrdem'] ?? '').toString();
                          final role = (u['role'] ?? 'guarnicao').toString().toLowerCase();
                          final ativo = u['ativo'] == true;

                          final badgeColor = _roleColor(role);

                          return Container(
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: cardBorder),
                              boxShadow: [
                                BoxShadow(
                                  blurRadius: 16,
                                  offset: const Offset(0, 10),
                                  color: Colors.black.withOpacity(isDark ? 0.40 : 0.08),
                                ),
                              ],
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              onTap: () => _openEditUserSheet(uid: uid, data: u),
                              leading: CircleAvatar(
                                backgroundColor: badgeColor.withOpacity(0.18),
                                child: Icon(
                                  ativo ? Icons.verified_user_outlined : Icons.hourglass_empty,
                                  color: badgeColor,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      nomeGuerra.isNotEmpty
                                          ? '$nomeGuerra (${numeroOrdem.isEmpty ? '—' : numeroOrdem})'
                                          : (email.isNotEmpty ? email : uid),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: badgeColor.withOpacity(0.18),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: badgeColor.withOpacity(0.35)),
                                    ),
                                    child: Text(
                                      _roleLabel(role),
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: badgeColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (email.isNotEmpty)
                                      Text(
                                        email,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          ativo ? Icons.lock_open_outlined : Icons.lock_outline,
                                          size: 16,
                                          color: ativo ? EvaColors.success : EvaColors.warning,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          ativo ? 'Ativo' : 'Pendente/Bloqueado',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
