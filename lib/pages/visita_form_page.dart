import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/assistida.dart';
import '../models/visita.dart';
import '../services/visita_service.dart';

class VisitaFormPage extends StatefulWidget {
  final Assistida assistida;

  const VisitaFormPage({
    super.key,
    required this.assistida,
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

  final List<String> _situacoesPadrao = [
    'Assistida localizada - situação normal',
    'Assistida localizada - sinais de vulnerabilidade',
    'Assistida não localizada - residência fechada',
    'Assistida não localizada - mudou-se',
    'Autor presente - cumprindo medida',
    'Autor presente - descumprimento de medida',
    'Situação de risco iminente',
  ];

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
          content: Text('Assistida sem ID não pode receber visita.'),
        ),
      );
      return;
    }

    if (widget.assistida.ativa == false &&
        !_confirmarVisitaEmAssistidaInativa) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Assistida está INATIVA. Confirme no topo do formulário para registrar a visita.',
          ),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final visita = Visita(
        idAssistida: widget.assistida.id!,
        idAutor: null, // se quiser vincular autor depois, ajuste aqui
        dataHora: _dataHora,
        guarnicao: _guarnicaoSelecionada,
        situacaoEncontrada: _situacaoSelecionada,
        houveDescumprimento: _houveDescumprimento,
        observacoesGerais: _observacoesController.text.trim().isEmpty
            ? null
            : _observacoesController.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
      );

      await _visitaService.criarVisita(visita);

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar visita: $e')),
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

  @override
  Widget build(BuildContext context) {
    final assistida = widget.assistida;

    return Scaffold(
      appBar: AppBar(
        title: Text('Registrar visita - ${assistida.nomeCompleto}'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (assistida.ativa == false) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.pause_circle_filled,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Assistida INATIVA',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Esta assistida está marcada como inativa. '
                                'Para registrar uma visita mesmo assim, confirme abaixo.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _confirmarVisitaEmAssistidaInativa,
                  onChanged: (v) {
                    setState(() {
                      _confirmarVisitaEmAssistidaInativa = v ?? false;
                    });
                  },
                  title: const Text('Confirmo que devo registrar visita mesmo com a assistida INATIVA'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 12),
              ],

              // Cabeçalho Assistida
              Text(
                'Assistida',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                assistida.nomeCompleto,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if ((assistida.bairro ?? '').isNotEmpty ||
                  (assistida.cidade ?? '').isNotEmpty)
                Text(
                  [
                    if ((assistida.bairro ?? '').isNotEmpty)
                      'Bairro: ${assistida.bairro}',
                    if ((assistida.cidade ?? '').isNotEmpty)
                      'Cidade: ${assistida.cidade}',
                  ].join(' • '),
                ),
              const SizedBox(height: 16),

              // Data / hora
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Data e horário da visita'),
                subtitle: Text(_formatarDataHora(_dataHora)),
                trailing: IconButton(
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _selecionarDataHora,
                ),
              ),
              const SizedBox(height: 16),

              // Guarnição (dropdown)
              DropdownButtonFormField<String>(
                value: _guarnicaoSelecionada,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Guarnição (PMP Alfa / Bravo / Charlie / Delta)',
                  border: OutlineInputBorder(),
                ),
                items: _guarnicoes
                    .map(
                      (g) => DropdownMenuItem<String>(
                        value: g,
                        child: Text(g),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _guarnicaoSelecionada = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecione a guarnição responsável';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Situação encontrada (dropdown)
              DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Situação encontrada',
                  border: OutlineInputBorder(),
                ),
                items: _situacoesPadrao
                    .map(
                      (s) => DropdownMenuItem<String>(
                        value: s,
                        child: Text(s),
                      ),
                    )
                    .toList(),
                value: _situacaoSelecionada,
                onChanged: (value) {
                  setState(() {
                    _situacaoSelecionada = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecione a situação encontrada';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Descumprimento
              SwitchListTile(
                title:
                    const Text('Houve descumprimento da medida protetiva?'),
                value: _houveDescumprimento,
                onChanged: (value) {
                  setState(() {
                    _houveDescumprimento = value;
                  });
                },
              ),
              const SizedBox(height: 8),

              // Observações
              TextFormField(
                controller: _observacoesController,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // GPS
              Card(
                elevation: 1,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Localização da guarnição (GPS)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      if (_latitude != null && _longitude != null)
                        Text(
                          'Lat: ${_latitude!.toStringAsFixed(6)}  •  '
                          'Lng: ${_longitude!.toStringAsFixed(6)}',
                        )
                      else
                        const Text(
                          'Toque em "Obter localização atual" para registrar '
                          'onde a guarnição está durante a visita.',
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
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

              // Botão salvar
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _salvando ? null : _salvar,
                  icon: _salvando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Salvar visita'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
