import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../app_theme.dart';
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe email e senha.')));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Erro inesperado.')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _esqueciMinhaSenha() async {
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
                  const SnackBar(
                    content: Text('Informe o email para recuperar a senha.'),
                  ),
                );
                return;
              }

              setModal(() => enviando = true);

              try {
                await FirebaseAuth.instance.sendPasswordResetEmail(
                  email: email,
                );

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
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(msg)));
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
                  const Text(
                    'Informe o email da conta para receber o link de redefinição.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailResetCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.alternate_email),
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
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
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
    final topo = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Faixa roxa com a marca
              Container(
                padding: EdgeInsets.fromLTRB(24, topo + 40, 24, 36),
                decoration: const BoxDecoration(
                  color: EvaColors.primary,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(32),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      height: 88,
                      width: 88,
                      decoration: BoxDecoration(
                        color: EvaColors.headerCard,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: EvaColors.headerBorder),
                      ),
                      child: Center(
                        child: Transform.scale(
                          scale: 1.45,
                          child: Image.asset(
                            'assets/icon/eva_foreground.png',
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.shield_outlined,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Eva',
                      style: TextStyle(
                        fontFamily: AppTheme.fontHeading,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'PATRULHA MARIA DA PENHA · 3º BPM',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: EvaColors.onHeaderMuted,
                      ),
                    ),
                  ],
                ),
              ),

              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _modoCadastro ? 'Criar conta' : 'Entrar',
                            style: const TextStyle(
                              fontFamily: AppTheme.fontHeading,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: EvaColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _modoCadastro
                                ? 'Depois do cadastro, um administrador libera o seu acesso.'
                                : 'Use o e-mail e a senha da sua conta.',
                            style: const TextStyle(
                              fontSize: 14,
                              color: EvaColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'E-mail',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _senhaCtrl,
                            obscureText: true,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            decoration: const InputDecoration(
                              labelText: 'Senha',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            onSubmitted: (_) => _loading ? null : _submit(),
                          ),
                          if (!_modoCadastro)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _loading ? null : _esqueciMinhaSenha,
                                child: const Text('Esqueci minha senha'),
                              ),
                            )
                          else
                            const SizedBox(height: 16),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(_modoCadastro ? 'Cadastrar' : 'Entrar'),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: _loading
                                ? null
                                : () => setState(
                                    () => _modoCadastro = !_modoCadastro,
                                  ),
                            child: Text(
                              _modoCadastro
                                  ? 'Já tenho conta'
                                  : 'Quero criar uma conta',
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Text(
                            'Ao acessar, você concorda com as políticas internas de uso.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: EvaColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '3º BPM · Todos os direitos reservados · © ${DateTime.now().year}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: EvaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
