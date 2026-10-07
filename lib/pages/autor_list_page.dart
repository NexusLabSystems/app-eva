import 'package:flutter/material.dart';

import '../models/autor.dart';
import '../services/autor_service.dart';

import 'autor_form_page.dart';
import 'autor_detail_page.dart';

class AutorListPage extends StatefulWidget {
  const AutorListPage({super.key});

  @override
  State<AutorListPage> createState() => _AutorListPageState();
}

class _AutorListPageState extends State<AutorListPage> {
  final _service = AutorService();
  // Criado uma vez: recriar no build() refazia o listener a cada tecla.
  late final Stream<List<Autor>> _autores$ = _service.listarAutores();
  String _filtroNome = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Autores'),
      ),
      body: Column(
        children: [
          // Campo de pesquisa
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Pesquisar autor pelo nome',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _filtroNome = value.trim();
                });
              },
            ),
          ),
          const Divider(height: 1),
          // Lista
          Expanded(
            child: StreamBuilder<List<Autor>>(
              stream: _autores$,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erro ao carregar: ${snapshot.error}'),
                  );
                }

                final lista = snapshot.data ?? [];

                final filtro = _filtroNome.toLowerCase();
                final filtrados = filtro.isEmpty
                    ? lista
                    : lista
                        .where((a) =>
                            a.nomeCompleto.toLowerCase().contains(filtro))
                        .toList();

                if (filtrados.isEmpty) {
                  return const Center(
                    child: Text('Nenhum autor encontrado.'),
                  );
                }

                return ListView.separated(
                  itemCount: filtrados.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final a = filtrados[index];

                    final infoSecundaria = <String>[];
                    if ((a.vinculoPadrao ?? '').isNotEmpty) {
                      infoSecundaria.add('Vínculo: ${a.vinculoPadrao}');
                    }
                    if ((a.situacao ?? '').isNotEmpty) {
                      infoSecundaria.add('Situação: ${a.situacao}');
                    }

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: a.fotoUrl != null
                            ? NetworkImage(a.fotoUrl!)
                            : null,
                        child: a.fotoUrl == null
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(a.nomeCompleto),
                      subtitle: infoSecundaria.isEmpty
                          ? null
                          : Text(infoSecundaria.join(' • ')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AutorDetailPage(autor: a),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AutorFormPage(),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
