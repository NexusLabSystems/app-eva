import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _authService = AuthService();

  final _emailCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();

  bool _loading = false;
  bool _modoCadastro = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final senha = _senhaCtrl.text;

    if (email.isEmpty || senha.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe email e senha.')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      if (_modoCadastro) {
        await _authService.registrar(email: email, senha: senha);
      } else {
        await _authService.login(email: email, senha: senha);
      }
    } on FirebaseAuthException catch (e) {
      final msg = switch (e.code) {
        'invalid-email' => 'Email inválido.',
        'user-disabled' => 'Usuário desativado.',
        'user-not-found' => 'Usuário não encontrado.',
        'wrong-password' => 'Senha incorreta.',
        'email-already-in-use' => 'Esse email já está em uso.',
        'weak-password' => 'Senha fraca. Use pelo menos 6 caracteres.',
        _ => 'Erro de autenticação: ${e.code}',
      };

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro inesperado.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _esqueciMinhaSenha({required Color accent, required Color fieldBg}) async {
    final emailResetCtrl = TextEditingController(text: _emailCtrl.text.trim());

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        bool enviando = false;

        return StatefulBuilder(
          builder: (context, setModal) {
            Future<void> enviar() async {
              final email = emailResetCtrl.text.trim();

              if (email.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Informe o email para recuperar a senha.')),
                );
                return;
              }

              setModal(() => enviando = true);

              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

                if (!mounted) return;
                Navigator.of(ctx).pop();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Se o email estiver cadastrado, você receberá um link para redefinir a senha.',
                    ),
                  ),
                );
              } on FirebaseAuthException catch (e) {
                final msg = (e.code == 'invalid-email')
                    ? 'Email inválido.'
                    : 'Não foi possível enviar o link. Verifique o email e tente novamente.';

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg)),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Erro inesperado.')),
                  );
                }
              } finally {
                if (mounted) {
                  try {
                    setModal(() => enviando = false);
                  } catch (_) {}
                }
              }
            }

            return AlertDialog(
              title: const Text('Recuperar senha'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Informe o email da conta para receber o link de redefinição.'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailResetCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      prefixIcon: const Icon(Icons.alternate_email),
                      filled: true,
                      fillColor: fieldBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (enviando)
                    const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: enviando ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: enviando ? null : enviar,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Enviar link'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Paleta (somente visual) - MAIS CLARA
    const bgTop = Color(0xFF34405B);
    const bgMid = Color(0xFF27324B);
    const bgBottom = Color(0xFF1E2740);

    const cardBg = Color.fromARGB(255, 101, 114, 145);
    const fieldBg = Color(0xFF1B243A);

    const border = Color(0x22FFFFFF);
    const borderSoft = Color(0x18FFFFFF);

    const accent = Color(0xFFFF5C9A); // rosa suave
    const accent2 = Color(0xFF7C4DFF); // roxo discreto

    InputDecoration fieldDecoration({
      required String label,
      required IconData icon,
    }) {
      return InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: fieldBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accent, width: 1.2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, bgMid, bgBottom],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Ícone grande, centralizado: proteção (pessoa + escudo)
                    Center(
                      child: Container(
                        height: 96,
                        width: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: const LinearGradient(
                            colors: [accent, accent2],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 30,
                              offset: const Offset(0, 16),
                              color: Colors.black.withOpacity(0.35),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Transform.scale(
                            scale: 1.55, // aumente/ajuste até ficar perfeito (1.25–1.55)
                            child: Image.asset(
                              'assets/icon/eva_foreground.png',
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      'Eva',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Patrulha Maria da Penha - 3º BPM',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.88),
                        height: 1.1,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Card(
                      color: cardBg.withOpacity(0.35),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: border.withOpacity(0.80)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Text(
                                _modoCadastro ? 'Cadastro' : 'Login',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            TextField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: fieldDecoration(
                                label: 'Email',
                                icon: Icons.alternate_email,
                              ),
                              style: const TextStyle(color: Colors.white),
                            ),

                            const SizedBox(height: 12),

                            TextField(
                              controller: _senhaCtrl,
                              obscureText: true,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              decoration: fieldDecoration(
                                label: 'Senha',
                                icon: Icons.password_outlined,
                              ),
                              style: const TextStyle(color: Colors.white),
                              onSubmitted: (_) => _loading ? null : _submit(),
                            ),

                            if (!_modoCadastro)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: _loading
                                      ? null
                                      : () => _esqueciMinhaSenha(
                                            accent: accent,
                                            fieldBg: fieldBg,
                                          ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: accent,
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  ),
                                  child: const Text(
                                    'Esqueci minha senha',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),

                            const SizedBox(height: 16),

                            SizedBox(
                              height: 48,
                              child: FilledButton(
                                onPressed: _loading ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: accent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _modoCadastro ? 'Cadastrar' : 'Entrar',
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            SizedBox(
                              height: 44,
                              child: OutlinedButton(
                                onPressed: _loading
                                    ? null
                                    : () => setState(() => _modoCadastro = !_modoCadastro),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white.withOpacity(0.92),
                                  side: BorderSide(color: Colors.white.withOpacity(0.20)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Text(
                                  _modoCadastro ? 'Já tenho conta' : 'Quero criar uma conta',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      'Ao acessar, você concorda com as políticas internas de uso.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurface.withOpacity(0.90),
                        height: 1.25,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      '3º BPM - Todos os Direitos Reservados. © 2026',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withOpacity(0.70),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
