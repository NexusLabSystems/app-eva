import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../app_theme.dart';
import '../ui/eva_widgets.dart';
import '../models/assistida.dart';
import '../models/tipo_visita.dart';
import '../models/visita.dart';
import '../services/visita_service.dart';

class VisitaFormPage extends StatefulWidget {
  final Assistida assistida;

  /// Tipo já marcado ao abrir (vem do ponto da agenda, quando houver).
  final TipoVisita tipoInicial;

  const VisitaFormPage({
    super.key,
    required this.assistida,
    this.tipoInicial = TipoVisita.presencial,
  });

  @override
  State<VisitaFormPage> createState() => _VisitaFormPageState();
}

class _VisitaFormPageState extends State<VisitaFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _observacoesController = TextEditingController();

  DateTime _dataHora = DateTime.now();
  bool _houveDescumprimento = false;
  bool _salvando = false;
  bool _confirmarVisitaEmAssistidaInativa = false;

  // Situação encontrada (lista de opções)
  String? _situacaoSelecionada;

  late TipoVisita _tipo = widget.tipoInicial;

  // Guarnição (dropdown fixo)
  static const List<String> _guarnicoes = [
    'PMP Alfa',
    'PMP Bravo',
    'PMP Charlie',
    'PMP Delta',
  ];
  String? _guarnicaoSelecionada;

  // GPS
  bool _carregandoLocal = false;
  double? _latitude;
  double? _longitude;

  final _visitaService = VisitaService();

  @override
  void dispose() {
    _observacoesController.dispose();
    super.dispose();
  }

  String _formatarDataHora(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} '
        '${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _selecionarDataHora() async {
    final dataEscolhida = await showDatePicker(
      context: context,
      initialDate: _dataHora,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (dataEscolhida == null) return;

    final horaEscolhida = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dataHora),
    );

    if (horaEscolhida == null) return;

    setState(() {
      _dataHora = DateTime(
        dataEscolhida.year,
        dataEscolhida.month,
        dataEscolhida.day,
        horaEscolhida.hour,
        horaEscolhida.minute,
      );
    });
  }

  // GPS – Geolocator
  Future<void> _obterLocalizacaoAtual() async {
    setState(() {
      _carregandoLocal = true;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Serviço de localização desativado no aparelho.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Permissão de localização negada pelo usuário.');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Permissão de localização negada permanentemente. '
          'Altere nas configurações do aparelho.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível obter localização: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _carregandoLocal = false;
        });
      }
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.assistida.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Assistida sem ID não pode receber registro.'),
        ),
      );
      return;
    }

    if (widget.assistida.ativa == false &&
        !_confirmarVisitaEmAssistidaInativa) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Assistida está INATIVA. Confirme no topo do formulário para registrar.',
          ),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      // No contato telefônico a posição da guarnição não diz nada.
      final comLocal = _tipo != TipoVisita.telefone;
      final visita = Visita(
        tipo: _tipo,
        idAssistida: widget.assistida.id!,
        idAutor: null, // se quiser vincular autor depois, ajuste aqui
        dataHora: _dataHora,
        guarnicao: _guarnicaoSelecionada,
        situacaoEncontrada: _situacaoSelecionada,
        houveDescumprimento: _houveDescumprimento,
        observacoesGerais: _observacoesController.text.trim().isEmpty
            ? null
            : _observacoesController.text.trim(),
        latitude: comLocal ? _latitude : null,
        longitude: comLocal ? _longitude : null,
      );

      await _visitaService.criarVisita(visita);

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar o registro: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _salvando = false;
        });
      }
    }
  }

  void _escolherTipo(TipoVisita t) {
    if (t == _tipo) return;
    setState(() {
      // A chave ligada pela situação anterior não vale para o novo tipo.
      if ((_situacaoSelecionada ?? '').contains('descumprimento')) {
        _houveDescumprimento = false;
      }
      _tipo = t;
      _situacaoSelecionada = null;
    });
  }

  void _escolherSituacao(String s) {
    setState(() {
      _situacaoSelecionada = s;
      // Situação que já indica descumprimento liga a chave automaticamente.
      if (s.toLowerCase().contains('descumprimento')) {
        _houveDescumprimento = true;
      }
    });
  }

  String _semPrefixo(String s) {
    final t = s.substring(s.indexOf(' - ') + 3);
    return t[0].toUpperCase() + t.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final assistida = widget.assistida;
    final endereco = [
      if ((assistida.logradouro ?? '').trim().isNotEmpty)
        [
          assistida.logradouro!.trim(),
          if ((assistida.numero ?? '').trim().isNotEmpty)
            assistida.numero!.trim(),
        ].join(', '),
      if ((assistida.bairro ?? '').trim().isNotEmpty) assistida.bairro!.trim(),
      if ((assistida.cidade ?? '').trim().isNotEmpty) assistida.cidade!.trim(),
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('Novo registro')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: EvaColors.border)),
          ),
          child: FilledButton.icon(
            onPressed: _salvando ? null : _salvar,
            icon: _salvando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check),
            label: Text(_salvando ? 'Salvando…' : 'Salvar registro'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // Assistida
            EvaSectionCard(
              child: Row(
                children: [
                  const EvaIconSquare(icone: Icons.person_outline, tamanho: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          assistida.nomeCompleto,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontHeading,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (endereco.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            endereco,
                            style: const TextStyle(
                              fontSize: 13,
                              color: EvaColors.textMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            EvaBadge.risco(assistida.grauRisco),
                            if (assistida.ativa == false)
                              const EvaBadge('Inativa', tom: EvaTom.perigo),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (assistida.ativa == false) ...[
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: EvaColors.dangerSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assistida inativa',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: EvaColors.dangerText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Para registrar mesmo assim, confirme abaixo.',
                      style: TextStyle(
                        fontSize: 13,
                        color: EvaColors.dangerText,
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _confirmarVisitaEmAssistidaInativa,
                        onChanged: (v) => setState(
                          () => _confirmarVisitaEmAssistidaInativa = v ?? false,
                        ),
                        title: const Text(
                          'Confirmo o registro com a assistida inativa',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),
            const EvaSectionTitle('Tipo de registro'),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final t in TipoVisita.values) ...[
                  Expanded(
                    child: _OpcaoCurta(
                      texto: t.rotulo,
                      icone: t.icone,
                      ativo: t == _tipo,
                      onTap: () => _escolherTipo(t),
                    ),
                  ),
                  if (t != TipoVisita.values.last) const SizedBox(width: 8),
                ],
              ],
            ),

            const SizedBox(height: 20),
            const EvaSectionTitle('Quando'),
            const SizedBox(height: 8),
            Material(
              color: EvaColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: EvaColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _selecionarDataHora,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        color: EvaColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _formatarDataHora(_dataHora),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Text(
                        'Alterar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: EvaColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
            const EvaSectionTitle('Guarnição'),
            const SizedBox(height: 8),
            FormField<String>(
              validator: (_) => (_guarnicaoSelecionada ?? '').isEmpty
                  ? 'Selecione a guarnição responsável'
                  : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (final g in _guarnicoes) ...[
                        Expanded(
                          child: _OpcaoCurta(
                            texto: g.replaceFirst('PMP ', ''),
                            ativo: g == _guarnicaoSelecionada,
                            onTap: () {
                              setState(() => _guarnicaoSelecionada = g);
                              field.didChange(g);
                            },
                          ),
                        ),
                        if (g != _guarnicoes.last) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  if (field.hasError) _ErroCampo(field.errorText!),
                ],
              ),
            ),

            const SizedBox(height: 20),
            EvaSectionTitle(
              _tipo == TipoVisita.telefone
                  ? 'Resultado do contato'
                  : 'Situação encontrada',
            ),
            const SizedBox(height: 8),
            FormField<String>(
              key: ValueKey(_tipo),
              validator: (_) => (_situacaoSelecionada ?? '').isEmpty
                  ? 'Selecione uma opção'
                  : null,
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final s in _tipo.situacoes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _OpcaoSituacao(
                        // Nos outros tipos o prefixo repetiria o tipo já escolhido.
                        texto: _tipo == TipoVisita.presencial
                            ? s
                            : _semPrefixo(s),
                        ativo: s == _situacaoSelecionada,
                        onTap: () {
                          _escolherSituacao(s);
                          field.didChange(s);
                        },
                      ),
                    ),
                  if (field.hasError) _ErroCampo(field.errorText!),
                ],
              ),
            ),

            const SizedBox(height: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: _houveDescumprimento
                    ? EvaColors.dangerSoft
                    : EvaColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _houveDescumprimento
                      ? EvaColors.danger
                      : EvaColors.border,
                ),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  secondary: Icon(
                    Icons.warning_amber_rounded,
                    color: _houveDescumprimento
                        ? EvaColors.danger
                        : EvaColors.textMuted,
                  ),
                  title: Text(
                    'Houve descumprimento da medida?',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _houveDescumprimento
                          ? EvaColors.dangerText
                          : EvaColors.text,
                    ),
                  ),
                  value: _houveDescumprimento,
                  activeThumbColor: Colors.white,
                  activeTrackColor: EvaColors.danger,
                  onChanged: (v) => setState(() => _houveDescumprimento = v),
                ),
              ),
            ),

            const SizedBox(height: 20),
            const EvaSectionTitle('Observações'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _observacoesController,
              decoration: const InputDecoration(hintText: 'Opcional'),
              minLines: 3,
              maxLines: 6,
            ),

            if (_tipo != TipoVisita.telefone) ...[
              const SizedBox(height: 20),
              const EvaSectionTitle('Localização da guarnição'),
              const SizedBox(height: 8),
              if (_latitude != null && _longitude != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: EvaColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Registrada: ${_latitude!.toStringAsFixed(5)}, '
                          '${_longitude!.toStringAsFixed(5)}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: EvaColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _carregandoLocal ? null : _obterLocalizacaoAtual,
                icon: _carregandoLocal
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(
                  _latitude == null
                      ? 'Usar minha localização atual'
                      : 'Atualizar localização',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErroCampo extends StatelessWidget {
  final String texto;
  const _ErroCampo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 12.5, color: EvaColors.danger),
      ),
    );
  }
}

class _OpcaoCurta extends StatelessWidget {
  final String texto;
  final IconData? icone;
  final bool ativo;
  final VoidCallback onTap;

  const _OpcaoCurta({
    required this.texto,
    this.icone,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: ativo,
      child: Material(
        color: ativo ? EvaColors.primary : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: ativo ? EvaColors.primary : EvaColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: icone == null ? 46 : 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icone != null) ...[
                  Icon(
                    icone,
                    size: 22,
                    color: ativo ? Colors.white : EvaColors.primary,
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: ativo ? Colors.white : EvaColors.text,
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

class _OpcaoSituacao extends StatelessWidget {
  final String texto;
  final bool ativo;
  final VoidCallback onTap;

  const _OpcaoSituacao({
    required this.texto,
    required this.ativo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // "Assistida localizada - situação normal" → título + detalhe
    final partes = texto.split(' - ');
    final titulo = partes.first;
    final detalhe = partes.length > 1 ? partes.sublist(1).join(' - ') : null;

    return Semantics(
      button: true,
      selected: ativo,
      child: Material(
        color: ativo ? EvaColors.primarySoft : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: ativo ? EvaColors.primary : EvaColors.border,
            width: ativo ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  ativo
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: ativo ? EvaColors.primary : EvaColors.textMuted,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: EvaColors.text,
                        ),
                      ),
                      if (detalhe != null)
                        Text(
                          detalhe[0].toUpperCase() + detalhe.substring(1),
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
        ),
      ),
    );
  }
}
