import 'package:flutter/material.dart';
import '../models/autor.dart';
import '../services/autor_service.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';

class AutorFormPage extends StatefulWidget {
  final Autor? initial; // null = cadastrar, não null = editar

  const AutorFormPage({super.key, this.initial});

  @override
  State<AutorFormPage> createState() => _AutorFormPageState();
}

class _AutorFormPageState extends State<AutorFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = AutorService();
  final _imagePicker = ImagePicker();
  XFile? _fotoSelecionada;
  final _storageService = StorageService();

  final _nomeController = TextEditingController();
  final _alcunhaController = TextEditingController();
  final _profissaoController = TextEditingController();
  final _dataNascimentoController = TextEditingController();
  DateTime? _dataNascimentoSelecionada;

  final _telefoneController = TextEditingController();
  final _bairroController = TextEditingController();
  final _cidadeController = TextEditingController();
  final _historicoController = TextEditingController();
  final _observacoesController = TextEditingController();

  String? _vinculoPadraoSelecionado;
  String? _situacaoSelecionada;
  String? _possuiArmaSelecionado;
  bool _descumprimento = false;
  int? _qtdDescumprimentos;

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _nomeController.text = initial.nomeCompleto;
      _alcunhaController.text = initial.alcunha ?? '';
      _profissaoController.text = initial.profissao ?? '';
      _dataNascimentoSelecionada = initial.dataNascimento;
      _dataNascimentoController.text =
          initial.dataNascimento != null ? _formatarData(initial.dataNascimento!) : '';
      _telefoneController.text = initial.telefone ?? '';
      _bairroController.text = initial.bairro ?? '';
      _cidadeController.text = initial.cidade ?? '';
      _historicoController.text = initial.historicoViolencia ?? '';
      _observacoesController.text = initial.observacoesAutor ?? '';

      _vinculoPadraoSelecionado = initial.vinculoPadrao;
      _situacaoSelecionada = initial.situacao;
      _possuiArmaSelecionado = initial.possuiArmaFogo;
      _descumprimento = initial.flagDescumprimentoMedida ?? false;
      _qtdDescumprimentos = initial.qtdDescumprimentos;
    }
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _alcunhaController.dispose();
    _profissaoController.dispose();
    _dataNascimentoController.dispose();
    _telefoneController.dispose();
    _bairroController.dispose();
    _cidadeController.dispose();
    _historicoController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  String _formatarData(DateTime dt) {
    String two(int x) => x.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  Future<void> _selecionarDataNascimento() async {
    final now = DateTime.now();
    final initialDate =
        _dataNascimentoSelecionada ?? DateTime(now.year - 30, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(now) ? now : initialDate,
      firstDate: DateTime(1900, 1, 1),
      lastDate: now,
    );

    if (picked != null) {
      setState(() {
        _dataNascimentoSelecionada = picked;
        _dataNascimentoController.text = _formatarData(picked);
      });
    }
  }

  Future<void> _selecionarFoto() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (picked != null) {
      setState(() {
        _fotoSelecionada = picked;
      });
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _salvando = true);

    try {
      final isEdicao = widget.initial != null;

      if (!isEdicao) {
        // MODO CADASTRO
        final autor = Autor(
          nomeCompleto: _nomeController.text.trim(),
          alcunha: _alcunhaController.text.trim().isEmpty
              ? null
              : _alcunhaController.text.trim(),
          profissao: _profissaoController.text.trim().isEmpty
              ? null
              : _profissaoController.text.trim(),
          dataNascimento: _dataNascimentoSelecionada,
          telefone: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          bairro: _bairroController.text.trim().isEmpty
              ? null
              : _bairroController.text.trim(),
          cidade: _cidadeController.text.trim().isEmpty
              ? null
              : _cidadeController.text.trim(),
          vinculoPadrao: _vinculoPadraoSelecionado,
          situacao: _situacaoSelecionada,
          possuiArmaFogo: _possuiArmaSelecionado,
          historicoViolencia: _historicoController.text.trim().isEmpty
              ? null
              : _historicoController.text.trim(),
          flagDescumprimentoMedida: _descumprimento,
          qtdDescumprimentos: _qtdDescumprimentos,
          observacoesAutor: _observacoesController.text.trim().isEmpty
              ? null
              : _observacoesController.text.trim(),
        );

        final id = await _service.criarAutor(autor);

        if (_fotoSelecionada != null) {
          final url = await _storageService.uploadFotoAutor(
            id,
            File(_fotoSelecionada!.path),
          );
          await _service.atualizarFoto(id, url);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Autor cadastrado (ID: $id)')),
          );
          Navigator.of(context).pop();
        }
      } else {
        // MODO EDIÇÃO
        final original = widget.initial!;

        final autorAtualizado = Autor(
          id: original.id,
          nomeCompleto: _nomeController.text.trim(),
          alcunha: _alcunhaController.text.trim().isEmpty
              ? null
              : _alcunhaController.text.trim(),
          profissao: _profissaoController.text.trim().isEmpty
              ? null
              : _profissaoController.text.trim(),
          dataNascimento: _dataNascimentoSelecionada,
          cpf: original.cpf,
          rg: original.rg,
          telefone: _telefoneController.text.trim().isEmpty
              ? null
              : _telefoneController.text.trim(),
          telefoneWhatsapp: original.telefoneWhatsapp,
          logradouro: original.logradouro,
          numero: original.numero,
          bairro: _bairroController.text.trim().isEmpty
              ? null
              : _bairroController.text.trim(),
          cidade: _cidadeController.text.trim().isEmpty
              ? null
              : _cidadeController.text.trim(),
          uf: original.uf,
          vinculoPadrao: _vinculoPadraoSelecionado,
          situacao: _situacaoSelecionada,
          possuiArmaFogo: _possuiArmaSelecionado,
          historicoViolencia: _historicoController.text.trim().isEmpty
              ? null
              : _historicoController.text.trim(),
          flagDescumprimentoMedida: _descumprimento,
          qtdDescumprimentos: _qtdDescumprimentos,
          observacoesAutor: _observacoesController.text.trim().isEmpty
              ? null
              : _observacoesController.text.trim(),
          fotoUrl: original.fotoUrl,
        );

        await _service.atualizarAutor(autorAtualizado);

        if (_fotoSelecionada != null) {
          final url = await _storageService.uploadFotoAutor(
            original.id!,
            File(_fotoSelecionada!.path),
          );
          await _service.atualizarFoto(original.id!, url);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Autor atualizado com sucesso.')),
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
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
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
        title: Text(isEdicao ? 'Editar Autor' : 'Cadastrar Autor'),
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
                  labelText: 'Nome completo do autor',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome completo';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _alcunhaController,
                decoration: const InputDecoration(
                  labelText: 'Alcunha / Vulgo',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _profissaoController,
                decoration: const InputDecoration(
                  labelText: 'Profissão',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dataNascimentoController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Data de nascimento',
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                onTap: _selecionarDataNascimento,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telefoneController,
                decoration: const InputDecoration(
                  labelText: 'Telefone',
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bairroController,
                decoration: const InputDecoration(
                  labelText: 'Bairro',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _cidadeController,
                decoration: const InputDecoration(
                  labelText: 'Cidade',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _vinculoPadraoSelecionado,
                decoration: const InputDecoration(
                  labelText: 'Vínculo com a assistida (padrão)',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Cônjuge',
                    child: Text('Cônjuge'),
                  ),
                  DropdownMenuItem(
                    value: 'Ex-cônjuge',
                    child: Text('Ex-cônjuge'),
                  ),
                  DropdownMenuItem(
                    value: 'Namorado',
                    child: Text('Namorado'),
                  ),
                  DropdownMenuItem(
                    value: 'Ex-namorado',
                    child: Text('Ex-namorado'),
                  ),
                  DropdownMenuItem(
                    value: 'Companheiro',
                    child: Text('Companheiro'),
                  ),
                  DropdownMenuItem(
                    value: 'Ex-companheiro',
                    child: Text('Ex-companheiro'),
                  ),
                  DropdownMenuItem(
                    value: 'Pai dos filhos',
                    child: Text('Pai dos filhos'),
                  ),
                  DropdownMenuItem(
                    value: 'Outro',
                    child: Text('Outro'),
                  ),
                ],
                onChanged: (value) => setState(() => _vinculoPadraoSelecionado = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _situacaoSelecionada,
                decoration: const InputDecoration(
                  labelText: 'Situação atual',
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'Solto',
                    child: Text('Solto'),
                  ),
                  DropdownMenuItem(
                    value: 'Preso',
                    child: Text('Preso'),
                  ),
                  DropdownMenuItem(
                    value: 'Monitorado',
                    child: Text('Monitorado'),
                  ),
                ],
                onChanged: (value) => setState(() => _situacaoSelecionada = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _possuiArmaSelecionado,
                decoration: const InputDecoration(
                  labelText: 'Possui arma de fogo?',
                ),
                items: const [
                  DropdownMenuItem(value: 'Sim', child: Text('Sim')),
                  DropdownMenuItem(value: 'Não', child: Text('Não')),
                  DropdownMenuItem(value: 'Desconhecido', child: Text('Desconhecido')),
                ],
                onChanged: (value) => setState(() => _possuiArmaSelecionado = value),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _historicoController,
                decoration: const InputDecoration(
                  labelText: 'Histórico de violência',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Já houve descumprimento de medida?'),
                value: _descumprimento,
                onChanged: (value) => setState(() => _descumprimento = value),
              ),
              if (_descumprimento) ...[
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _qtdDescumprimentos?.toString() ?? '',
                  decoration: const InputDecoration(
                    labelText: 'Quantidade de descumprimentos',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    final parsed = int.tryParse(value);
                    setState(() => _qtdDescumprimentos = parsed);
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _observacoesController,
                decoration: const InputDecoration(
                  labelText: 'Observações',
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_salvando ? 'Salvando...' : 'Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
