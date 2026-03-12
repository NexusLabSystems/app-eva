import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../models/assistida.dart';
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

      if (initial.latitude != null) _latitudeController.text = initial.latitude!.toString();
      if (initial.longitude != null) _longitudeController.text = initial.longitude!.toString();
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
      final String? qtdFilhos =
          (possuiFilhos == true) ? _quantidadeFilhosSelecionada : null;
      final String? faixaFilhos =
          (possuiFilhos == true) ? _faixaEtariaFilhosSelecionada : null;

      final bool? filhosComAgressor = _possuiFilhosComAgressor;
      final String? qtdFilhosComAgressor =
          (filhosComAgressor == true) ? _quantidadeFilhosComAgressorSelecionada : null;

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
          rg: _rgController.text.trim().isEmpty ? null : _rgController.text.trim(),
          cpf: _cpfController.text.trim().isEmpty ? null : _cpfController.text.trim(),

          telefonePrincipal: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          telefoneAlternativo: _telefoneEmergenciaController.text.trim().isEmpty
              ? null
              : _telefoneEmergenciaController.text.trim(),

          bairro: _bairroController.text.trim().isEmpty ? null : _bairroController.text.trim(),
          cidade: _cidadeSelecionada,
          guarnicaoPmp: _guarnicaoPmpSelecionada,
          logradouro: _logradouroController.text.trim().isEmpty ? null : _logradouroController.text.trim(),
          numero: _numeroResidenciaController.text.trim().isEmpty ? null : _numeroResidenciaController.text.trim(),

          localFiscalizacao: _localFiscalizacaoSelecionado,
          melhorTurnoFiscalizacao: _turnoFiscalizacaoSelecionado,
          estadoCivil: _estadoCivilSelecionado,

          possuiFilhos: possuiFilhos,
          quantidadeFilhos: qtdFilhos,
          faixaEtariaFilhos: faixaFilhos,

          possuiFilhosComAgressor: filhosComAgressor,
          quantidadeFilhosComAgressor: qtdFilhosComAgressor,

          profissao: _profissaoController.text.trim().isEmpty ? null : _profissaoController.text.trim(),
          localTrabalho: _localTrabalhoController.text.trim().isEmpty ? null : _localTrabalhoController.text.trim(),

          principalResponsavelSustento: _principalResponsavelSustentoSelecionado,

          beneficioGoverno: _beneficioGovernoSelecionado,
          possuiNis: possuiNis,
          numeroNis: numeroNis,

          tiposViolenciaSofrida: tiposViolencia,
          localAgressao: _localAgressaoController.text.trim().isEmpty ? null : _localAgressaoController.text.trim(),

          grauRisco: _grauRiscoSelecionado,
          dataAvaliacaoRisco: _grauRiscoSelecionado != null ? DateTime.now() : null,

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
          rg: _rgController.text.trim().isEmpty ? null : _rgController.text.trim(),
          cpf: _cpfController.text.trim().isEmpty ? null : _cpfController.text.trim(),

          telefonePrincipal: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          telefoneWhatsapp: original.telefoneWhatsapp,
          telefoneAlternativo: _telefoneEmergenciaController.text.trim().isEmpty
              ? null
              : _telefoneEmergenciaController.text.trim(),
          contatoReferenciaNome: original.contatoReferenciaNome,
          contatoReferenciaTelefone: original.contatoReferenciaTelefone,

          logradouro: _logradouroController.text.trim().isEmpty ? null : _logradouroController.text.trim(),
          numero: _numeroResidenciaController.text.trim().isEmpty ? null : _numeroResidenciaController.text.trim(),
          complemento: original.complemento,

          bairro: _bairroController.text.trim().isEmpty ? null : _bairroController.text.trim(),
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

          profissao: _profissaoController.text.trim().isEmpty ? null : _profissaoController.text.trim(),
          localTrabalho: _localTrabalhoController.text.trim().isEmpty ? null : _localTrabalhoController.text.trim(),

          principalResponsavelSustento: _principalResponsavelSustentoSelecionado,

          beneficioGoverno: _beneficioGovernoSelecionado,
          possuiNis: possuiNis,
          numeroNis: numeroNis,

          tiposViolenciaSofrida: tiposViolencia,
          localAgressao: _localAgressaoController.text.trim().isEmpty ? null : _localAgressaoController.text.trim(),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Widget _buildTiposViolenciaMultiSelect() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tipo(s) de violência sofrida',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            ..._tiposViolencia.map((tipo) {
              final checked = _tiposViolenciaSelecionados.contains(tipo);
              return CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(tipo),
                value: checked,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _tiposViolenciaSelecionados.add(tipo);
                    } else {
                      _tiposViolenciaSelecionados.remove(tipo);
                    }
                  });
                },
              );
            }),
            if (_tiposViolenciaSelecionados.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Selecionados: ${(_tiposViolenciaSelecionados.toList()..sort()).join(', ')}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdicao ? 'Editar Assistida' : 'Cadastrar Assistida'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Center(
                child: GestureDetector(
                  onTap: _selecionarFoto,
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: fotoPreview,
                    child: fotoPreview == null
                        ? const Icon(Icons.camera_alt, size: 32)
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _nomeController,
                decoration: const InputDecoration(
                  labelText: 'Nome completo da assistida',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return 'Informe o nome';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _idadeController,
                decoration: const InputDecoration(labelText: 'Idade'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _rgController,
                decoration: const InputDecoration(labelText: 'RG'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _cpfController,
                decoration: const InputDecoration(labelText: 'CPF'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _telefoneController,
                decoration: const InputDecoration(labelText: 'Telefone principal'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _telefoneEmergenciaController,
                decoration: const InputDecoration(
                  labelText: 'Telefone secundário (emergência)',
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _cidadeSelecionada,
                decoration: const InputDecoration(labelText: 'Cidade'),
                items: _cidades
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) => setState(() => _cidadeSelecionada = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _guarnicaoPmpSelecionada,
                decoration:
                    const InputDecoration(labelText: 'Guarnição (Turno PMP)'),
                items: _guarnicoesPmp
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _guarnicaoPmpSelecionada = value),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _bairroController,
                decoration: const InputDecoration(labelText: 'Bairro'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _logradouroController,
                decoration: const InputDecoration(labelText: 'Logradouro'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _numeroResidenciaController,
                decoration: const InputDecoration(labelText: 'Nº da residência'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _numeroProcessoController,
                decoration: const InputDecoration(
                  labelText: 'Número do processo da medida protetiva',
                ),
              ),
              const SizedBox(height: 12),

              // ✅ NOVO: Data de validade da medida protetiva
              GestureDetector(
                onTap: _selecionarDataValidadeMedida,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Data de validade da medida protetiva',
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_dataValidadeMedida != null)
                          IconButton(
                            tooltip: 'Limpar data',
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _dataValidadeMedida = null),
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
                      color: _dataValidadeMedida == null ? Colors.grey : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _localFiscalizacaoSelecionado,
                decoration: const InputDecoration(labelText: 'Local da fiscalização'),
                items: _locaisFiscalizacao
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
                onChanged: (value) => setState(() => _localFiscalizacaoSelecionado = value),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _turnoFiscalizacaoSelecionado,
                decoration: const InputDecoration(labelText: 'Melhor turno para fiscalização'),
                items: _turnosFiscalizacao
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (value) => setState(() => _turnoFiscalizacaoSelecionado = value),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _estadoCivilSelecionado,
                decoration: const InputDecoration(labelText: 'Estado civil'),
                items: _estadosCivis
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (value) => setState(() => _estadoCivilSelecionado = value),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _possuiFilhos == null ? null : (_possuiFilhos! ? "Sim" : "Não"),
                decoration: const InputDecoration(labelText: 'Possui filhos?'),
                items: const [
                  DropdownMenuItem(value: "Sim", child: Text("Sim")),
                  DropdownMenuItem(value: "Não", child: Text("Não")),
                ],
                onChanged: (value) {
                  setState(() {
                    _possuiFilhos = (value == "Sim");
                    if (_possuiFilhos != true) {
                      _quantidadeFilhosSelecionada = null;
                      _faixaEtariaFilhosSelecionada = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),

              if (_possuiFilhos == true) ...[
                DropdownButtonFormField<String>(
                  value: _quantidadeFilhosSelecionada,
                  decoration: const InputDecoration(labelText: 'Quantidade de filhos'),
                  items: _qtdFilhos
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (value) => setState(() => _quantidadeFilhosSelecionada = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _faixaEtariaFilhosSelecionada,
                  decoration: const InputDecoration(labelText: 'Faixa etária dos filhos'),
                  items: _faixasEtariasFilhos
                      .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                      .toList(),
                  onChanged: (value) => setState(() => _faixaEtariaFilhosSelecionada = value),
                ),
                const SizedBox(height: 12),
              ],

              DropdownButtonFormField<String>(
                value: _possuiFilhosComAgressor == null ? null : (_possuiFilhosComAgressor! ? "Sim" : "Não"),
                decoration: const InputDecoration(labelText: 'Possui filhos com o agressor?'),
                items: const [
                  DropdownMenuItem(value: "Sim", child: Text("Sim")),
                  DropdownMenuItem(value: "Não", child: Text("Não")),
                ],
                onChanged: (value) {
                  setState(() {
                    _possuiFilhosComAgressor = (value == "Sim");
                    if (_possuiFilhosComAgressor != true) {
                      _quantidadeFilhosComAgressorSelecionada = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),

              if (_possuiFilhosComAgressor == true) ...[
                DropdownButtonFormField<String>(
                  value: _quantidadeFilhosComAgressorSelecionada,
                  decoration: const InputDecoration(labelText: 'Quantidade de filhos com o agressor'),
                  items: _qtdFilhos
                      .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                      .toList(),
                  onChanged: (value) => setState(() => _quantidadeFilhosComAgressorSelecionada = value),
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _profissaoController,
                decoration: const InputDecoration(labelText: 'Profissão'),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _localTrabalhoController,
                decoration: const InputDecoration(labelText: 'Local de trabalho'),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _principalResponsavelSustentoSelecionado,
                decoration: const InputDecoration(
                  labelText: 'Principal responsável pelo sustento da família',
                ),
                items: _responsavelSustento
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (value) => setState(() => _principalResponsavelSustentoSelecionado = value),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _beneficioGovernoSelecionado,
                decoration: const InputDecoration(labelText: 'Recebe benefício do governo?'),
                items: _beneficiosGoverno
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _beneficioGovernoSelecionado = value;
                    if (!_temBeneficio()) {
                      _possuiNis = null;
                      _numeroNisController.text = '';
                    }
                  });
                },
              ),
              const SizedBox(height: 12),

              if (_temBeneficio()) ...[
                DropdownButtonFormField<String>(
                  value: _possuiNis == null ? null : (_possuiNis! ? "Sim" : "Não"),
                  decoration: const InputDecoration(labelText: 'Possui NIS?'),
                  items: const [
                    DropdownMenuItem(value: "Sim", child: Text("Sim")),
                    DropdownMenuItem(value: "Não", child: Text("Não")),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _possuiNis = (value == "Sim");
                      if (_possuiNis != true) _numeroNisController.text = '';
                    });
                  },
                ),
                const SizedBox(height: 12),
                if (_possuiNis == true)
                  TextFormField(
                    controller: _numeroNisController,
                    decoration: const InputDecoration(labelText: 'Nº do NIS'),
                    keyboardType: TextInputType.number,
                  ),
                const SizedBox(height: 12),
              ],

              // ✅ MÚLTIPLA SELEÇÃO AQUI
              _buildTiposViolenciaMultiSelect(),
              const SizedBox(height: 12),

              TextFormField(
                controller: _localAgressaoController,
                decoration: const InputDecoration(labelText: 'Local da agressão'),
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: _grauRiscoSelecionado,
                decoration: const InputDecoration(labelText: 'Grau de risco'),
                items: const [
                  DropdownMenuItem(value: 'Baixo', child: Text('Baixo')),
                  DropdownMenuItem(value: 'Médio', child: Text('Médio')),
                  DropdownMenuItem(value: 'Alto', child: Text('Alto')),
                ],
                onChanged: (value) => setState(() => _grauRiscoSelecionado = value),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _latitudeController,
                decoration: const InputDecoration(labelText: 'Latitude', hintText: '-9.735000'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _longitudeController,
                decoration: const InputDecoration(labelText: 'Longitude', hintText: '-36.650000'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),

              Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Localização da assistida (GPS)', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      if (_latitudeController.text.trim().isNotEmpty && _longitudeController.text.trim().isNotEmpty)
                        Text('Lat: ${_latitudeController.text.trim()}  •  Lng: ${_longitudeController.text.trim()}')
                      else
                        const Text('Você pode digitar a latitude/longitude ou usar o botão abaixo para obter pelo GPS.'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _carregandoLocal ? null : _obterLocalizacaoAtual,
                              icon: _carregandoLocal
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.my_location),
                              label: const Text('Obter localização atual'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salvando ? null : _salvar,
                  child: _salvando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEdicao ? 'Salvar alterações' : 'Salvar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
