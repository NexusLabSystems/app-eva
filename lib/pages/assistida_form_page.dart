import 'dart:io';

import 'package:flutter/material.dart';

import '../app_theme.dart';

import '../ui/eva_widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../models/assistida.dart';
import '../models/coordenada.dart';
import '../services/assistida_service.dart';
import '../services/storage_service.dart';

class AssistidaFormPage extends StatefulWidget {
  final Assistida? initial;

  const AssistidaFormPage({super.key, this.initial});

  @override
  State<AssistidaFormPage> createState() => _AssistidaFormPageState();
}

class _AssistidaFormPageState extends State<AssistidaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = AssistidaService();
  final _imagePicker = ImagePicker();
  final _storageService = StorageService();

  XFile? _fotoSelecionada;

  final _nomeController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _bairroController = TextEditingController();
  final _numeroProcessoController = TextEditingController();

  final _idadeController = TextEditingController();
  final _rgController = TextEditingController();
  final _cpfController = TextEditingController();

  final _logradouroController = TextEditingController();
  final _numeroResidenciaController = TextEditingController();

  final _telefoneEmergenciaController = TextEditingController();

  final _profissaoController = TextEditingController();
  final _localTrabalhoController = TextEditingController();

  final _numeroNisController = TextEditingController();
  final _localAgressaoController = TextEditingController();

  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();

  String? _grauRiscoSelecionado;

  // ✅ NOVO: validade da medida protetiva
  DateTime? _dataValidadeMedida;

  String? _cidadeSelecionada;
  String? _guarnicaoPmpSelecionada;
  String? _localFiscalizacaoSelecionado;
  String? _turnoFiscalizacaoSelecionado;
  String? _estadoCivilSelecionado;

  bool? _possuiFilhos;
  String? _quantidadeFilhosSelecionada;
  String? _faixaEtariaFilhosSelecionada;

  bool? _possuiFilhosComAgressor;
  String? _quantidadeFilhosComAgressorSelecionada;

  String? _principalResponsavelSustentoSelecionado;

  String? _beneficioGovernoSelecionado;
  bool? _possuiNis;

  // ✅ NOVO: múltipla seleção
  final Set<String> _tiposViolenciaSelecionados = {};

  bool _carregandoLocal = false;
  bool _salvando = false;

  static const List<String> _cidades = [
    "Arapiraca",
    "Craíbas",
    "Coité do Nóia",
    "Feira Grande",
    "Limoeiro de Anadia",
    "Taquarana",
  ];

  static const List<String> _guarnicoesPmp = [
    "PMP Alfa",
    "PMP Bravo",
    "PMP Charlie",
    "PMP Delta",
  ];

  static const List<String> _locaisFiscalizacao = [
    "Residência",
    "Trabalho",
    "Escola/Creche",
    "Unidade de Saúde",
    "Via pública",
    "Outro",
  ];

  static const List<String> _turnosFiscalizacao = [
    "Manhã",
    "Tarde",
    "Noite",
    "Madrugada",
    "Indiferente",
  ];

  static const List<String> _estadosCivis = [
    "Solteira",
    "Casada",
    "União estável",
    "Separada",
    "Divorciada",
    "Viúva",
  ];

  static const List<String> _qtdFilhos = ["0", "1", "2", "3", "4", "5+"];

  static const List<String> _faixasEtariasFilhos = [
    "(0 a 4 anos)",
    "5 a 10 anos",
    "11 a 13 anos",
    "14 a 17 anos",
    "18+",
  ];

  static const List<String> _responsavelSustento = [
    "A Própria",
    "O Agressor",
    "Pai/Mãe",
    "Outros familiares",
    "Benefícios/Programas sociais",
    "Outra pessoa",
  ];

  static const List<String> _beneficiosGoverno = [
    "Não",
    "Bolsa Família",
    "Benefício de Prestação Continuada",
    "Minha Casa Minha Vida",
    "Primeiro Passo",
    "Outro",
  ];

  // ✅ lista fixa para checkboxes
  static const List<String> _tiposViolencia = [
    "Física",
    "Psicológica",
    "Moral",
    "Sexual",
    "Patrimonial",
  ];

  @override
  void initState() {
    super.initState();

    final initial = widget.initial;
    if (initial != null) {
      _nomeController.text = initial.nomeCompleto;
      _telefoneController.text = initial.telefonePrincipal ?? '';
      _bairroController.text = initial.bairro ?? '';
      _numeroProcessoController.text = initial.numeroProcesso ?? '';
      _grauRiscoSelecionado = initial.grauRisco;

      // ✅ NOVO: carrega validade ao editar
      _dataValidadeMedida = initial.dataValidadeMedida;

      _idadeController.text = initial.idade?.toString() ?? '';
      _rgController.text = initial.rg ?? '';
      _cpfController.text = initial.cpf ?? '';

      _cidadeSelecionada = initial.cidade;
      _guarnicaoPmpSelecionada = initial.guarnicaoPmp;
      _logradouroController.text = initial.logradouro ?? '';
      _numeroResidenciaController.text = initial.numero ?? '';

      _telefoneEmergenciaController.text = initial.telefoneAlternativo ?? '';
      _localFiscalizacaoSelecionado = initial.localFiscalizacao;
      _turnoFiscalizacaoSelecionado = initial.melhorTurnoFiscalizacao;
      _estadoCivilSelecionado = initial.estadoCivil;

      _possuiFilhos = initial.possuiFilhos;
      _quantidadeFilhosSelecionada = initial.quantidadeFilhos;
      _faixaEtariaFilhosSelecionada = initial.faixaEtariaFilhos;

      _possuiFilhosComAgressor = initial.possuiFilhosComAgressor;
      _quantidadeFilhosComAgressorSelecionada =
          initial.quantidadeFilhosComAgressor;

      _profissaoController.text = initial.profissao ?? '';
      _localTrabalhoController.text = initial.localTrabalho ?? '';

      _principalResponsavelSustentoSelecionado =
          initial.principalResponsavelSustento;

      _beneficioGovernoSelecionado = initial.beneficioGoverno ?? "Não";
      _possuiNis = initial.possuiNis;
      _numeroNisController.text = initial.numeroNis ?? '';

      _tiposViolenciaSelecionados
        ..clear()
        ..addAll(initial.tiposViolenciaSofrida);

      _localAgressaoController.text = initial.localAgressao ?? '';

      if (initial.latitude != null)
        _latitudeController.text = initial.latitude!.toString();
      if (initial.longitude != null)
        _longitudeController.text = initial.longitude!.toString();
    } else {
      _beneficioGovernoSelecionado = "Não";
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _bairroController.dispose();
    _numeroProcessoController.dispose();

    _idadeController.dispose();
    _rgController.dispose();
    _cpfController.dispose();
    _logradouroController.dispose();
    _numeroResidenciaController.dispose();
    _telefoneEmergenciaController.dispose();

    _profissaoController.dispose();
    _localTrabalhoController.dispose();

    _numeroNisController.dispose();
    _localAgressaoController.dispose();

    _latitudeController.dispose();
    _longitudeController.dispose();

    super.dispose();
  }

  Future<void> _selecionarFoto() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (picked != null) {
      setState(() => _fotoSelecionada = picked);
    }
  }

  // ✅ NOVO: formata data dd/MM/yyyy
  String _formatarDataBr(DateTime? d) {
    if (d == null) return '';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString().padLeft(4, '0');
    return '$dd/$mm/$yyyy';
  }

  // ✅ NOVO: abre date picker para validade
  Future<void> _selecionarDataValidadeMedida() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dataValidadeMedida ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _dataValidadeMedida = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _obterLocalizacaoAtual() async {
    setState(() => _carregandoLocal = true);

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
        _latitudeController.text = pos.latitude.toString();
        _longitudeController.text = pos.longitude.toString();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível obter localização: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _carregandoLocal = false);
    }
  }

  double? _parseCoordenada(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    return double.tryParse(t.replaceAll(',', '.'));
  }

  int? _parseInt(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  bool _temBeneficio() {
    final b = (_beneficioGovernoSelecionado ?? "Não").trim();
    return b.isNotEmpty && b != "Não";
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);

    try {
      final lat = _parseCoordenada(_latitudeController.text);
      final lng = _parseCoordenada(_longitudeController.text);
      final idade = _parseInt(_idadeController.text);

      final bool? possuiFilhos = _possuiFilhos;
      final String? qtdFilhos = (possuiFilhos == true)
          ? _quantidadeFilhosSelecionada
          : null;
      final String? faixaFilhos = (possuiFilhos == true)
          ? _faixaEtariaFilhosSelecionada
          : null;

      final bool? filhosComAgressor = _possuiFilhosComAgressor;
      final String? qtdFilhosComAgressor = (filhosComAgressor == true)
          ? _quantidadeFilhosComAgressorSelecionada
          : null;

      final bool temBeneficio = _temBeneficio();
      final bool? possuiNis = temBeneficio ? _possuiNis : null;
      final String? numeroNis = (temBeneficio && possuiNis == true)
          ? (_numeroNisController.text.trim().isEmpty
                ? null
                : _numeroNisController.text.trim())
          : null;

      final tiposViolencia = _tiposViolenciaSelecionados.toList()..sort();

      if (widget.initial == null) {
        final assistida = Assistida(
          nomeCompleto: _nomeController.text.trim(),
          idade: idade,
          rg: _rgController.text.trim().isEmpty
              ? null
              : _rgController.text.trim(),
          cpf: _cpfController.text.trim().isEmpty
              ? null
              : _cpfController.text.trim(),

          telefonePrincipal: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          telefoneAlternativo: _telefoneEmergenciaController.text.trim().isEmpty
              ? null
              : _telefoneEmergenciaController.text.trim(),

          bairro: _bairroController.text.trim().isEmpty
              ? null
              : _bairroController.text.trim(),
          cidade: _cidadeSelecionada,
          guarnicaoPmp: _guarnicaoPmpSelecionada,
          logradouro: _logradouroController.text.trim().isEmpty
              ? null
              : _logradouroController.text.trim(),
          numero: _numeroResidenciaController.text.trim().isEmpty
              ? null
              : _numeroResidenciaController.text.trim(),

          localFiscalizacao: _localFiscalizacaoSelecionado,
          melhorTurnoFiscalizacao: _turnoFiscalizacaoSelecionado,
          estadoCivil: _estadoCivilSelecionado,

          possuiFilhos: possuiFilhos,
          quantidadeFilhos: qtdFilhos,
          faixaEtariaFilhos: faixaFilhos,

          possuiFilhosComAgressor: filhosComAgressor,
          quantidadeFilhosComAgressor: qtdFilhosComAgressor,

          profissao: _profissaoController.text.trim().isEmpty
              ? null
              : _profissaoController.text.trim(),
          localTrabalho: _localTrabalhoController.text.trim().isEmpty
              ? null
              : _localTrabalhoController.text.trim(),

          principalResponsavelSustento:
              _principalResponsavelSustentoSelecionado,

          beneficioGoverno: _beneficioGovernoSelecionado,
          possuiNis: possuiNis,
          numeroNis: numeroNis,

          tiposViolenciaSofrida: tiposViolencia,
          localAgressao: _localAgressaoController.text.trim().isEmpty
              ? null
              : _localAgressaoController.text.trim(),

          grauRisco: _grauRiscoSelecionado,
          dataAvaliacaoRisco: _grauRiscoSelecionado != null
              ? DateTime.now()
              : null,

          numeroProcesso: _numeroProcessoController.text.trim().isEmpty
              ? null
              : _numeroProcessoController.text.trim(),

          // ✅ NOVO: salva validade
          dataValidadeMedida: _dataValidadeMedida,

          latitude: lat,
          longitude: lng,
        );

        final id = await _service.criarAssistida(assistida);

        if (_fotoSelecionada != null) {
          final url = await _storageService.uploadFotoAssistida(
            id,
            File(_fotoSelecionada!.path),
          );
          await _service.atualizarFoto(id, url);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Assistida cadastrada (ID: $id)')),
          );
          Navigator.of(context).pop();
        }
      } else {
        final original = widget.initial!;

        final assistidaAtualizada = Assistida(
          id: original.id,
          nomeCompleto: _nomeController.text.trim(),
          nomeSocial: original.nomeSocial,
          dataNascimento: original.dataNascimento,

          idade: idade,
          rg: _rgController.text.trim().isEmpty
              ? null
              : _rgController.text.trim(),
          cpf: _cpfController.text.trim().isEmpty
              ? null
              : _cpfController.text.trim(),

          telefonePrincipal: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          telefoneWhatsapp: original.telefoneWhatsapp,
          telefoneAlternativo: _telefoneEmergenciaController.text.trim().isEmpty
              ? null
              : _telefoneEmergenciaController.text.trim(),
          contatoReferenciaNome: original.contatoReferenciaNome,
          contatoReferenciaTelefone: original.contatoReferenciaTelefone,

          logradouro: _logradouroController.text.trim().isEmpty
              ? null
              : _logradouroController.text.trim(),
          numero: _numeroResidenciaController.text.trim().isEmpty
              ? null
              : _numeroResidenciaController.text.trim(),
          complemento: original.complemento,

          bairro: _bairroController.text.trim().isEmpty
              ? null
              : _bairroController.text.trim(),
          cidade: _cidadeSelecionada ?? original.cidade,
          guarnicaoPmp: _guarnicaoPmpSelecionada ?? original.guarnicaoPmp,

          uf: original.uf,
          cep: original.cep,
          pontoReferencia: original.pontoReferencia,

          numeroProcesso: _numeroProcessoController.text.trim().isEmpty
              ? null
              : _numeroProcessoController.text.trim(),
          varaComarca: original.varaComarca,
          dataConcessaoMedida: original.dataConcessaoMedida,

          // ✅ NOVO: atualiza/preserva validade
          dataValidadeMedida: _dataValidadeMedida,

          situacaoMedida: original.situacaoMedida,
          tipoMedidaPrincipal: original.tipoMedidaPrincipal,
          outrosDetalhesMedida: original.outrosDetalhesMedida,

          grauRisco: _grauRiscoSelecionado ?? original.grauRisco,
          dataAvaliacaoRisco: original.dataAvaliacaoRisco,
          responsavelAvaliacao: original.responsavelAvaliacao,
          observacoesGerais: original.observacoesGerais,

          fotoUrl: original.fotoUrl,
          latitude: lat,
          longitude: lng,

          localFiscalizacao: _localFiscalizacaoSelecionado,
          melhorTurnoFiscalizacao: _turnoFiscalizacaoSelecionado,
          estadoCivil: _estadoCivilSelecionado,

          possuiFilhos: possuiFilhos,
          quantidadeFilhos: qtdFilhos,
          faixaEtariaFilhos: faixaFilhos,

          possuiFilhosComAgressor: filhosComAgressor,
          quantidadeFilhosComAgressor: qtdFilhosComAgressor,

          profissao: _profissaoController.text.trim().isEmpty
              ? null
              : _profissaoController.text.trim(),
          localTrabalho: _localTrabalhoController.text.trim().isEmpty
              ? null
              : _localTrabalhoController.text.trim(),

          principalResponsavelSustento:
              _principalResponsavelSustentoSelecionado,

          beneficioGoverno: _beneficioGovernoSelecionado,
          possuiNis: possuiNis,
          numeroNis: numeroNis,

          tiposViolenciaSofrida: tiposViolencia,
          localAgressao: _localAgressaoController.text.trim().isEmpty
              ? null
              : _localAgressaoController.text.trim(),
        );

        await _service.atualizarAssistida(assistidaAtualizada);

        final id = original.id!;
        if (_fotoSelecionada != null) {
          final url = await _storageService.uploadFotoAssistida(
            id,
            File(_fotoSelecionada!.path),
          );
          await _service.atualizarFoto(id, url);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Assistida atualizada com sucesso.')),
          );
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  /// Lista suspensa que aceita um valor salvo fora da lista
  /// (evita erro ao editar cadastros antigos).
  Widget _lista(
    String rotulo,
    String? valor,
    List<String> opcoes,
    ValueChanged<String?> onChanged,
  ) {
    final itens = [
      ...opcoes,
      if (valor != null && !opcoes.contains(valor)) valor,
    ];
    return DropdownButtonFormField<String>(
      key: ValueKey('$rotulo|$valor'),
      initialValue: valor,
      isExpanded: true,
      decoration: InputDecoration(labelText: rotulo),
      items: [
        for (final o in itens) DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: onChanged,
    );
  }

  static const _rotulo = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: EvaColors.textMuted,
  );

  /// Pergunta Sim/Não em botões.
  Widget _simNao(String pergunta, bool? valor, ValueChanged<bool> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(pergunta, style: _rotulo),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final (r, v) in [('Sim', true), ('Não', false)])
              ChoiceChip(
                label: Text(r),
                showCheckmark: false,
                selected: valor == v,
                onSelected: (_) => onChanged(v),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTiposViolenciaMultiSelect() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tipo in _tiposViolencia)
          FilterChip(
            label: Text(tipo),
            selected: _tiposViolenciaSelecionados.contains(tipo),
            onSelected: (v) {
              setState(() {
                if (v) {
                  _tiposViolenciaSelecionados.add(tipo);
                } else {
                  _tiposViolenciaSelecionados.remove(tipo);
                }
              });
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider<Object>? fotoPreview;
    if (_fotoSelecionada != null) {
      fotoPreview = FileImage(File(_fotoSelecionada!.path));
    } else if (widget.initial?.fotoUrl != null) {
      fotoPreview = NetworkImage(widget.initial!.fotoUrl!);
    }

    final bool isEdicao = widget.initial != null;
    const espaco = SizedBox(height: 12);
    final temCoord = coordenadaValida(
      _parseCoordenada(_latitudeController.text),
      _parseCoordenada(_longitudeController.text),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdicao ? 'Editar assistida' : 'Nova assistida'),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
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
                : const Icon(Icons.save_outlined),
            label: Text(isEdicao ? 'Salvar alterações' : 'Salvar assistida'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            Center(
              child: GestureDetector(
                onTap: _selecionarFoto,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: EvaColors.primarySoft,
                      backgroundImage: fotoPreview,
                      child: fotoPreview == null
                          ? const Icon(
                              Icons.person,
                              size: 44,
                              color: EvaColors.primary,
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: EvaColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.photo_camera,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Center(
              child: Text('Toque para escolher a foto', style: _rotulo),
            ),
            const SizedBox(height: 16),

            // ── Identificação ─────────────────────────────────────────
            EvaSectionCard(
              titulo: 'Identificação',
              icone: Icons.badge_outlined,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nomeController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nome completo *',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Informe o nome';
                      }
                      return null;
                    },
                  ),
                  espaco,
                  Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: TextFormField(
                          controller: _idadeController,
                          decoration: const InputDecoration(labelText: 'Idade'),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _rgController,
                          decoration: const InputDecoration(labelText: 'RG'),
                        ),
                      ),
                    ],
                  ),
                  espaco,
                  TextFormField(
                    controller: _cpfController,
                    decoration: const InputDecoration(labelText: 'CPF'),
                    keyboardType: TextInputType.number,
                  ),
                  espaco,
                  _lista(
                    'Estado civil',
                    _estadoCivilSelecionado,
                    _estadosCivis,
                    (v) => setState(() => _estadoCivilSelecionado = v),
                  ),
                ],
              ),
            ),
            espaco,

            // ── Contato e endereço ────────────────────────────────────
            EvaSectionCard(
              titulo: 'Contato e endereço',
              icone: Icons.place_outlined,
              child: Column(
                children: [
                  TextFormField(
                    controller: _telefoneController,
                    decoration: const InputDecoration(
                      labelText: 'Telefone principal',
                      prefixIcon: Icon(Icons.call_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  espaco,
                  TextFormField(
                    controller: _telefoneEmergenciaController,
                    decoration: const InputDecoration(
                      labelText: 'Telefone de emergência',
                      prefixIcon: Icon(Icons.contact_phone_outlined),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  espaco,
                  _lista(
                    'Cidade',
                    _cidadeSelecionada,
                    _cidades,
                    (v) => setState(() => _cidadeSelecionada = v),
                  ),
                  espaco,
                  TextFormField(
                    controller: _bairroController,
                    decoration: const InputDecoration(labelText: 'Bairro'),
                  ),
                  espaco,
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _logradouroController,
                          decoration: const InputDecoration(
                            labelText: 'Logradouro',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 96,
                        child: TextFormField(
                          controller: _numeroResidenciaController,
                          decoration: const InputDecoration(labelText: 'Nº'),
                        ),
                      ),
                    ],
                  ),
                  espaco,
                  // Localização (GPS)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: temCoord
                          ? EvaColors.successSoft
                          : EvaColors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              temCoord
                                  ? Icons.location_on
                                  : Icons.location_off_outlined,
                              color: temCoord
                                  ? EvaColors.success
                                  : EvaColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                temCoord
                                    ? 'Localização no mapa definida'
                                    : (_latitudeController.text
                                                  .trim()
                                                  .isEmpty &&
                                              _longitudeController.text
                                                  .trim()
                                                  .isEmpty
                                          ? 'Sem localização no mapa'
                                          : 'Coordenadas inválidas: confira'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _latitudeController,
                                validator: (v) {
                                  if ((v ?? '').trim().isEmpty) return null;
                                  return erroCoordenada(
                                    _parseCoordenada(v ?? ''),
                                    latitude: true,
                                  );
                                },
                                decoration: const InputDecoration(
                                  labelText: 'Latitude',
                                  hintText: '-9.735000',
                                  isDense: true,
                                  fillColor: Colors.white,
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextFormField(
                                controller: _longitudeController,
                                validator: (v) {
                                  if ((v ?? '').trim().isEmpty) return null;
                                  return erroCoordenada(
                                    _parseCoordenada(v ?? ''),
                                    latitude: false,
                                  );
                                },
                                decoration: const InputDecoration(
                                  labelText: 'Longitude',
                                  hintText: '-36.650000',
                                  isDense: true,
                                  fillColor: Colors.white,
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _carregandoLocal
                                ? null
                                : _obterLocalizacaoAtual,
                            icon: _carregandoLocal
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.my_location),
                            label: const Text('Usar minha localização atual'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            espaco,

            // ── Medida protetiva e risco ──────────────────────────────
            EvaSectionCard(
              titulo: 'Medida protetiva e risco',
              icone: Icons.gavel_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _numeroProcessoController,
                    decoration: const InputDecoration(
                      labelText: 'Nº do processo da medida protetiva',
                    ),
                  ),
                  espaco,
                  GestureDetector(
                    onTap: _selecionarDataValidadeMedida,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Validade da medida protetiva',
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_dataValidadeMedida != null)
                              IconButton(
                                tooltip: 'Limpar data',
                                icon: const Icon(Icons.clear),
                                onPressed: () =>
                                    setState(() => _dataValidadeMedida = null),
                              ),
                            const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: Icon(Icons.calendar_month),
                            ),
                          ],
                        ),
                      ),
                      child: Text(
                        _dataValidadeMedida == null
                            ? 'Toque para selecionar'
                            : _formatarDataBr(_dataValidadeMedida),
                        style: TextStyle(
                          color: _dataValidadeMedida == null
                              ? EvaColors.textMuted
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Grau de risco', style: _rotulo),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (r, cor, fundo) in [
                        ('Baixo', EvaColors.success, EvaColors.successSoft),
                        ('Médio', EvaColors.warning, EvaColors.warningSoft),
                        ('Alto', EvaColors.danger, EvaColors.dangerSoft),
                      ])
                        ChoiceChip(
                          label: Text(r),
                          showCheckmark: false,
                          selected:
                              (_grauRiscoSelecionado ?? '').toLowerCase() ==
                              r.toLowerCase(),
                          selectedColor: fundo,
                          labelStyle: TextStyle(
                            color:
                                (_grauRiscoSelecionado ?? '').toLowerCase() ==
                                    r.toLowerCase()
                                ? cor
                                : EvaColors.text,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) =>
                              setState(() => _grauRiscoSelecionado = r),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Tipo(s) de violência sofrida', style: _rotulo),
                  const SizedBox(height: 8),
                  _buildTiposViolenciaMultiSelect(),
                  espaco,
                  TextFormField(
                    controller: _localAgressaoController,
                    decoration: const InputDecoration(
                      labelText: 'Local da agressão',
                    ),
                  ),
                ],
              ),
            ),
            espaco,

            // ── Fiscalização ──────────────────────────────────────────
            EvaSectionCard(
              titulo: 'Fiscalização',
              icone: Icons.local_police_outlined,
              child: Column(
                children: [
                  _lista(
                    'Guarnição (turno PMP)',
                    _guarnicaoPmpSelecionada,
                    _guarnicoesPmp,
                    (v) => setState(() => _guarnicaoPmpSelecionada = v),
                  ),
                  espaco,
                  _lista(
                    'Local da fiscalização',
                    _localFiscalizacaoSelecionado,
                    _locaisFiscalizacao,
                    (v) => setState(() => _localFiscalizacaoSelecionado = v),
                  ),
                  espaco,
                  _lista(
                    'Melhor turno para fiscalização',
                    _turnoFiscalizacaoSelecionado,
                    _turnosFiscalizacao,
                    (v) => setState(() => _turnoFiscalizacaoSelecionado = v),
                  ),
                ],
              ),
            ),
            espaco,

            // ── Perfil social ─────────────────────────────────────────
            EvaSectionCard(
              titulo: 'Perfil social',
              icone: Icons.family_restroom_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _simNao('Possui filhos?', _possuiFilhos, (v) {
                    setState(() {
                      _possuiFilhos = v;
                      if (!v) {
                        _quantidadeFilhosSelecionada = null;
                        _faixaEtariaFilhosSelecionada = null;
                      }
                    });
                  }),
                  if (_possuiFilhos == true) ...[
                    espaco,
                    _lista(
                      'Quantidade de filhos',
                      _quantidadeFilhosSelecionada,
                      _qtdFilhos,
                      (v) => setState(() => _quantidadeFilhosSelecionada = v),
                    ),
                    espaco,
                    _lista(
                      'Faixa etária dos filhos',
                      _faixaEtariaFilhosSelecionada,
                      _faixasEtariasFilhos,
                      (v) => setState(() => _faixaEtariaFilhosSelecionada = v),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _simNao(
                    'Possui filhos com o agressor?',
                    _possuiFilhosComAgressor,
                    (v) {
                      setState(() {
                        _possuiFilhosComAgressor = v;
                        if (!v) _quantidadeFilhosComAgressorSelecionada = null;
                      });
                    },
                  ),
                  if (_possuiFilhosComAgressor == true) ...[
                    espaco,
                    _lista(
                      'Quantos filhos com o agressor',
                      _quantidadeFilhosComAgressorSelecionada,
                      _qtdFilhos,
                      (v) => setState(
                        () => _quantidadeFilhosComAgressorSelecionada = v,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _profissaoController,
                    decoration: const InputDecoration(labelText: 'Profissão'),
                  ),
                  espaco,
                  TextFormField(
                    controller: _localTrabalhoController,
                    decoration: const InputDecoration(
                      labelText: 'Local de trabalho',
                    ),
                  ),
                  espaco,
                  _lista(
                    'Principal responsável pelo sustento',
                    _principalResponsavelSustentoSelecionado,
                    _responsavelSustento,
                    (v) => setState(
                      () => _principalResponsavelSustentoSelecionado = v,
                    ),
                  ),
                  espaco,
                  _lista(
                    'Recebe benefício do governo?',
                    _beneficioGovernoSelecionado,
                    _beneficiosGoverno,
                    (v) {
                      setState(() {
                        _beneficioGovernoSelecionado = v;
                        if (!_temBeneficio()) {
                          _possuiNis = null;
                          _numeroNisController.text = '';
                        }
                      });
                    },
                  ),
                  if (_temBeneficio()) ...[
                    const SizedBox(height: 16),
                    _simNao('Possui NIS?', _possuiNis, (v) {
                      setState(() {
                        _possuiNis = v;
                        if (!v) _numeroNisController.text = '';
                      });
                    }),
                    if (_possuiNis == true) ...[
                      espaco,
                      TextFormField(
                        controller: _numeroNisController,
                        decoration: const InputDecoration(
                          labelText: 'Nº do NIS',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
