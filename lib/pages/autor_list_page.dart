import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/autor.dart';
import '../services/autor_service.dart';
import '../ui/eva_widgets.dart';

import 'autor_form_page.dart';
import 'autor_detail_page.dart';

class AutorListPage extends StatefulWidget {
  const AutorListPage({super.key});

  @override
  State<AutorListPage> createState() => _AutorListPageState();
}

class _AutorListPageState extends State<AutorListPage> {
  final _service = AutorService();
  // Uma única consulta enquanto a tela estiver aberta (a busca filtra local).
  late final Stream<List<Autor>> _stream = _service.listarAutores();
  String _filtroNome = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Autores')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AutorFormPage()));
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Novo autor'),
      ),
      body: StreamBuilder<List<Autor>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EvaEmptyState(
              icone: Icons.error_outline,
              titulo: 'Erro ao carregar',
              texto: '${snapshot.error}',
            );
          }

          final carregando = !snapshot.hasData;
          final lista = snapshot.data ?? const <Autor>[];
          final filtro = _filtroNome.toLowerCase();
          final filtrados = filtro.isEmpty
              ? lista
              : lista.where((a) {
                  return a.nomeCompleto.toLowerCase().contains(filtro) ||
                      (a.alcunha ?? '').toLowerCase().contains(filtro);
                }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Buscar por nome ou alcunha',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) =>
                      setState(() => _filtroNome = value.trim()),
                ),
              ),
              if (!carregando)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      filtro.isEmpty
                          ? '${lista.length} autores cadastrados'
                          : '${filtrados.length} de ${lista.length} autores',
                      style: const TextStyle(
                        fontSize: 13,
                        color: EvaColors.textMuted,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: carregando
                    ? const Center(child: CircularProgressIndicator())
                    : filtrados.isEmpty
                    ? const EvaEmptyState(
                        icone: Icons.person_search_outlined,
                        titulo: 'Nenhum autor encontrado',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                        itemCount: filtrados.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) =>
                            _CartaoAutor(autor: filtrados[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartaoAutor extends StatelessWidget {
  final Autor autor;

  const _CartaoAutor({required this.autor});

  @override
  Widget build(BuildContext context) {
    final a = autor;
    final linha2 = [
      if ((a.alcunha ?? '').isNotEmpty) '"${a.alcunha}"',
      if ((a.vinculoPadrao ?? '').isNotEmpty) a.vinculoPadrao!,
      if ((a.bairro ?? '').isNotEmpty) a.bairro!,
    ].join(' · ');
    final arma = (a.possuiArmaFogo ?? '').toLowerCase().startsWith('s');

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EvaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => AutorDetailPage(autor: a))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: EvaColors.neutralSoft,
                backgroundImage: a.fotoUrl != null
                    ? NetworkImage(a.fotoUrl!)
                    : null,
                child: a.fotoUrl == null
                    ? const Icon(Icons.person, color: EvaColors.textMuted)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.nomeCompleto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: EvaColors.text,
                      ),
                    ),
                    if (linha2.isNotEmpty)
                      Text(
                        linha2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: EvaColors.textMuted,
                        ),
                      ),
                    if ((a.situacao ?? '').isNotEmpty ||
                        arma ||
                        a.flagDescumprimentoMedida == true) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if ((a.situacao ?? '').isNotEmpty)
                            EvaBadge(a.situacao!),
                          if (arma)
                            const EvaBadge(
                              'Arma de fogo',
                              tom: EvaTom.perigo,
                              icone: Icons.warning_amber_rounded,
                            ),
                          if (a.flagDescumprimentoMedida == true)
                            const EvaBadge('Já descumpriu', tom: EvaTom.alerta),
                        ],
                      ),
                    ],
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
