// Gera imagens PNG das telas com dados de exemplo (nada real).
//
// Uso:  EVA_TELAS_DIR=/caminho flutter test test/telas
// Sem a variável, o teste só confere que as telas montam sem erro.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:patrulha_maria_da_penha/pages/abertura.dart';
import 'package:patrulha_maria_da_penha/app_theme.dart';
import 'package:patrulha_maria_da_penha/models/app_user_profile.dart';
import 'package:patrulha_maria_da_penha/models/assistida.dart';
import 'package:patrulha_maria_da_penha/pages/assistida_detail_page.dart';
import 'package:patrulha_maria_da_penha/pages/guarnicao_agenda_page.dart';
import 'package:patrulha_maria_da_penha/pages/guarnicao_planejada_page.dart';
import 'package:patrulha_maria_da_penha/pages/admin_users_page.dart';
import 'package:patrulha_maria_da_penha/pages/visita_list_page.dart';
import 'package:patrulha_maria_da_penha/pages/mapa_visitas_page.dart';
import 'package:patrulha_maria_da_penha/pages/vinculo_assistida_autor_page.dart';
import 'package:patrulha_maria_da_penha/pages/agenda_planejada_form_page.dart';
import 'package:patrulha_maria_da_penha/pages/complete_profile_page.dart';
import 'package:patrulha_maria_da_penha/pages/access_pending_page.dart';
import 'package:patrulha_maria_da_penha/pages/autor_form_page.dart';
import 'package:patrulha_maria_da_penha/pages/assistida_form_page.dart';
import 'package:patrulha_maria_da_penha/pages/relatorio_servico_dia_form_page.dart';
import 'package:patrulha_maria_da_penha/models/relatorio_servico_dia.dart';
import 'package:patrulha_maria_da_penha/pages/autor_list_page.dart';
import 'package:patrulha_maria_da_penha/pages/autor_detail_page.dart';
import 'package:patrulha_maria_da_penha/models/autor.dart';
import 'package:patrulha_maria_da_penha/pages/relatorio_servico_dia_list_page.dart';
import 'package:patrulha_maria_da_penha/pages/visita_form_page.dart';
import 'package:patrulha_maria_da_penha/pages/login_page.dart';
import 'package:patrulha_maria_da_penha/pages/mapa_assistidas_page.dart';
import 'package:patrulha_maria_da_penha/pages/main_shell_page.dart';
import 'package:patrulha_maria_da_penha/pages/session_scope.dart';
import 'package:patrulha_maria_da_penha/services/app_firestore.dart';
import 'package:patrulha_maria_da_penha/services/versao_service.dart';
import 'package:patrulha_maria_da_penha/ui/foto_ampliada.dart';
import 'package:patrulha_maria_da_penha/services/visita_service.dart';

import 'dados_exemplo.dart';

final _saida = Platform.environment['EVA_TELAS_DIR'];

Future<void> _carregarFontes() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  Future<void> fam(String nome, List<String> arquivos) async {
    final loader = FontLoader(nome);
    for (final a in arquivos) {
      final bytes = File(a).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await fam('Inter', [
    for (final p in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      'assets/fonts/Inter-$p.ttf',
  ]);
  await fam('PlusJakartaSans', [
    'assets/fonts/PlusJakartaSans-Bold.ttf',
    'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
  ]);
  await fam('MaterialIcons', [
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}

const perfilExemplo = AppUserProfile(
  uid: 'u1',
  role: 'admin',
  ativo: true,
  nomeGuerra: 'Tallysson',
  numeroOrdem: '000000',
  versaoApp: 2,
);

Widget app(Widget home, {AppUserProfile perfil = perfilExemplo}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: SessionScope(profile: perfil, child: home),
  );
}

final _chave = GlobalKey();

Future<void> mostrar(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 24 * 2);
  tester.view.viewPadding = const FakeViewPadding(top: 24 * 2);
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  await tester.pumpWidget(RepaintBoundary(key: _chave, child: w));
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> salvar(WidgetTester tester, String nome) async {
  final dir = _saida;
  if (dir == null) return;
  await tester.runAsync(() async {
    final rb =
        _chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await rb.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$nome.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Cliente HTTP mínimo que devolve sempre a mesma imagem.
class _ClienteFoto extends Fake implements HttpClient {
  _ClienteFoto(this.bytes);
  final List<int> bytes;
  @override
  set autoUncompress(bool v) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PedidoFoto(bytes);
}

class _PedidoFoto extends Fake implements HttpClientRequest {
  _PedidoFoto(this.bytes);
  final List<int> bytes;
  @override
  HttpHeaders get headers => _Cabecalhos();
  @override
  Future<HttpClientResponse> close() async => _RespostaFoto(bytes);
}

class _Cabecalhos extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _RespostaFoto extends Fake implements HttpClientResponse {
  _RespostaFoto(this.bytes);
  final List<int> bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}

void main() {
  late FakeFirebaseFirestore db;

  setUpAll(() async {
    PackageInfo.setMockInitialValues(
      appName: 'Eva',
      packageName: 'x',
      version: '1.0.1',
      buildNumber: '2',
      buildSignature: '',
    );
    await _carregarFontes();
    GuarnicaoAgendaPage.semMapaNativo = true;
    MapaAssistidasPage.semMapaNativo = true;
    AdminUsersPage.uidSubstituto = 'u1';
    MapaVisitasPage.semMapaNativo = true;
    // As telas são montadas direto, sem a abertura por cima.
    AberturaEva.revelando.value = true;
  });

  setUp(() async {
    db = FakeFirebaseFirestore();
    AppFirestore.substituto = db;
    await semear(db);
  });

  testWidgets('Início', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await salvar(tester, 'inicio');
  });

  testWidgets('Agenda', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await tester.tap(find.text('Agenda').last);
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'agenda');
  });

  Future<Assistida> assistida(WidgetTester tester, String id) async {
    final snap = await tester.runAsync(
      () => db.collection('assistidas').doc(id).get(),
    );
    return Assistida.fromMap(id, snap!.data()!);
  }

  testWidgets('Nova visita', (tester) async {
    final a = await assistida(tester, 'a3');
    await mostrar(tester, app(VisitaFormPage(assistida: a)));
    await salvar(tester, 'visita');
    await tester.tap(find.text('Bravo'));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Autor presente').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await salvar(tester, 'visita2');
  });

  for (final (tipo, opcao, valor, situacao) in [
    (
      'Telefone',
      'Não atendeu',
      'Contato Telefônico',
      'Contato telefônico - não atendeu',
    ),
    ('Ronda', 'Sem alterações', 'Rondas', 'Ronda - sem alterações'),
  ]) {
    testWidgets('Registro por $tipo grava o tipo', (tester) async {
      final a = await assistida(tester, 'a3');
      await mostrar(tester, app(VisitaFormPage(assistida: a)));
      await tester.tap(find.text(tipo));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Bravo'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text(opcao));
      await tester.tap(find.text(opcao));
      await tester.pump(const Duration(milliseconds: 400));
      await salvar(tester, 'registro_$tipo');
      await tester.tap(find.text('Salvar registro'));
      await tester.pump();
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)),
      );
      final snap = await tester.runAsync(
        () => db
            .collection('visitas')
            .where('tipoVisita', isEqualTo: valor)
            .get(),
      );
      expect(snap!.docs.single['situacaoEncontrada'], situacao);
      expect(snap.docs.single['houveDescumprimento'], false);
    });
  }

  testWidgets('Trocar o tipo desfaz a situação e o descumprimento', (
    tester,
  ) async {
    final a = await assistida(tester, 'a3');
    await mostrar(tester, app(VisitaFormPage(assistida: a)));
    await tester.tap(find.text('Ronda'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('Descumprimento de medida'));
    await tester.tap(find.text('Descumprimento de medida'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<Switch>(find.byType(Switch)).value, true);
    await tester.drag(find.byType(ListView), const Offset(0, 1500));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Telefone'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    expect(find.byIcon(Icons.radio_button_checked), findsNothing);
  });

  test('Limite das consultas é aceito pelo Firestore', () {
    // 20.000 dava invalid-argument no aparelho; o banco falso não acusa.
    expect(AppFirestore.limiteConsulta, lessThanOrEqualTo(9000));
  });

  test('Contagem de visitas não para no limite', () async {
    final todas = (await db.collection('visitas').get()).docs.length;
    expect(todas, greaterThan(20));
    expect(await VisitaService().contarVisitas(limite: 10), todas);
    expect(await VisitaService().contarVisitas(), todas);
    final desc =
        (await db
                .collection('visitas')
                .where('houveDescumprimento', isEqualTo: true)
                .get())
            .docs
            .length;
    expect(
      await VisitaService().contarVisitas(
        somenteDescumprimento: true,
        limite: 2,
      ),
      desc,
    );
  });

  testWidgets('Ficha da assistida', (tester) async {
    final a = await assistida(tester, 'a3');
    await mostrar(tester, app(AssistidaDetailPage(assistida: a)));
    await salvar(tester, 'assistida');
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'assistida2');
  });

  testWidgets('Tocar na foto da assistida abre a foto grande', (tester) async {
    // PNG servido no lugar da internet, para a foto carregar de verdade.
    final png = File('assets/icon/eva_icon.png').readAsBytesSync();
    await HttpOverrides.runZoned(() async {
      final dados = (await tester.runAsync(
        () => db.collection('assistidas').doc('a3').get(),
      ))!.data()!;
      final a = Assistida.fromMap('a3', {
        ...dados,
        'fotoUrl': 'https://exemplo.invalid/foto.png',
      });
      await mostrar(tester, app(AssistidaDetailPage(assistida: a)));
      await tester.tap(find.byType(CircleAvatar).first);
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.byType(FotoAmpliada), findsOneWidget);
      expect(find.textContaining('Não foi possível'), findsNothing);
      await salvar(tester, 'foto_ampliada');

      double zoom() => tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      Future<void> doisToques() async {
        final centro = tester.getCenter(find.byType(InteractiveViewer));
        await tester.tapAt(centro);
        await tester.pump(const Duration(milliseconds: 80));
        await tester.tapAt(centro);
        await tester.pump(const Duration(milliseconds: 400));
      }

      await doisToques();
      expect(zoom(), closeTo(2.5, .01));
      await doisToques();
      expect(zoom(), closeTo(1, .01));

      await tester.tap(find.byType(CloseButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(FotoAmpliada), findsNothing);
    }, createHttpClient: (_) => _ClienteFoto(png));
  });

  testWidgets('Assistida sem foto não abre nada ao tocar', (tester) async {
    final a = await assistida(tester, 'a3');
    await mostrar(tester, app(AssistidaDetailPage(assistida: a)));
    await tester.tap(find.byType(CircleAvatar).first, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FotoAmpliada), findsNothing);
  });

  testWidgets('Login', (tester) async {
    await mostrar(
      tester,
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const LoginPage(),
      ),
    );
    await salvar(tester, 'login');
  });

  testWidgets('Abertura e transições', (tester) async {
    AberturaEva.pronto.value = false;
    AberturaEva.revelando.value = false;
    addTearDown(() => AberturaEva.revelando.value = true);
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    tester.view.viewPadding = const FakeViewPadding(top: 24 * 2);
    await tester.pumpWidget(
      RepaintBoundary(
        key: _chave,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          builder: (context, child) => AberturaEva(child: child!),
          home: const MarcaPronto(child: LoginPage()),
        ),
      ),
    );
    // Carrega a imagem do logo.
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 200)),
    );
    var t = 0;
    // Com EVA_VIDEO=1, salva um quadro a cada 33 ms (30 fps) em vez de só
    // os instantes listados — dá para montar um vídeo da abertura.
    final video = Platform.environment['EVA_VIDEO'] == '1';
    var quadro = 0;
    Future<void> ate(int ms, String nome) async {
      if (video) {
        while (t + 33 <= ms) {
          await tester.pump(const Duration(milliseconds: 33));
          t += 33;
          await salvar(
            tester,
            'video_${(quadro++).toString().padLeft(4, '0')}',
          );
        }
        return;
      }
      await tester.pump(Duration(milliseconds: ms - t));
      t = ms;
      await salvar(tester, 'abertura_$nome');
    }

    for (final ms in [80, 250, 450, 700, 1000, 1450]) {
      await ate(ms, '${ms}ms');
    }
    for (final ms in [1650, 1850, 2050, 2250, 2450, 2700, 3200, 3800]) {
      await ate(ms, '${ms}ms');
    }
    expect(find.text('PATRULHA MARIA DA PENHA · 3º BPM'), findsOneWidget);

    await tester.tap(find.text('Quero criar uma conta'));
    t = 0;
    for (final ms in [120, 300, 600, 1300, 1800]) {
      await ate(ms, 'cadastro_${ms}ms');
    }

    // Transição entre telas: abre uma tela por cima e volta.
    final nav = Navigator.of(tester.element(find.byType(LoginPage)));
    nav.push(
      MaterialPageRoute<void>(builder: (_) => const AccessPendingPage()),
    );
    t = 0;
    for (final ms in [60, 140, 220, 420, 1000]) {
      await ate(ms, 'tela_${ms}ms');
    }
    nav.pop();
    t = 0;
    for (final ms in [80, 160, 400, 700]) {
      await ate(ms, 'volta_${ms}ms');
    }
  });

  testWidgets('Aviso de atualização', (tester) async {
    await mostrar(
      tester,
      app(
        const DialogoAtualizacao(
          url: 'https://exemplo/eva.apk',
          versao: 4,
          mensagem: 'Novidades: correções no mapa e no relatório.',
          obrigatoria: false,
        ),
      ),
    );
    await salvar(tester, 'atualizacao');
  });

  testWidgets('Assistidas', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await tester.tap(find.text('Assistidas').last);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'assistidas');
  });

  testWidgets('Mapa', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await tester.tap(find.text('Mapa').last);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'mapa');
  });

  testWidgets('Mais', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await tester.tap(find.text('Mais').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await salvar(tester, 'mais');
  });

  testWidgets('Planejar escala', (tester) async {
    await mostrar(tester, app(const GuarnicaoPlanejadaPage()));
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'planejar');
  });

  testWidgets('Relatórios', (tester) async {
    await mostrar(tester, app(const RelatorioServicoDiaListPage()));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
    await salvar(tester, 'relatorios');
    await tester.tap(find.text('PMP Alfa').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await salvar(tester, 'relatorio');
  });

  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('Autores', (tester) async {
    await mostrar(tester, app(const AutorListPage()));
    await esperar(tester);
    await salvar(tester, 'autores');
  });

  testWidgets('Ficha do autor', (tester) async {
    final snap = await tester.runAsync(
      () => db.collection('autores').doc('r3').get(),
    );
    final autor = Autor.fromMap('r3', snap!.data()!);
    await mostrar(tester, app(AutorDetailPage(autor: autor)));
    await esperar(tester);
    await salvar(tester, 'autor');
  });

  testWidgets('Usuários', (tester) async {
    await mostrar(tester, app(const AdminUsersPage()));
    await esperar(tester);
    await salvar(tester, 'usuarios');
  });

  testWidgets('Formulário de relatório', (tester) async {
    final snaps = await tester.runAsync(
      () => db.collection('relatorios_servico').get(),
    );
    final d = snaps!.docs.firstWhere((d) => d.id.endsWith('PMP_ALFA'));
    final rel = RelatorioServicoDia.fromMap(d.id, d.data());
    await mostrar(tester, app(RelatorioServicoDiaFormPage(existing: rel)));
    await esperar(tester);
    await salvar(tester, 'relform1');
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await esperar(tester);
    await salvar(tester, 'relform2');
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await esperar(tester);
    await salvar(tester, 'relform3');
  });

  testWidgets('Visitas', (tester) async {
    await mostrar(tester, app(const VisitaListPage()));
    await esperar(tester);
    await salvar(tester, 'visitas');
  });

  testWidgets('Mapa de visitas', (tester) async {
    await mostrar(tester, app(const MapaVisitasPage()));
    await esperar(tester);
    await salvar(tester, 'mapavisitas');
  });

  testWidgets('Novo vínculo', (tester) async {
    await mostrar(tester, app(const VinculoAssistidaAutorPage()));
    await esperar(tester);
    await salvar(tester, 'vinculo');
    await tester.tap(find.text('Toque para escolher').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await salvar(tester, 'vinculo2');
  });

  testWidgets('Adicionar ponto', (tester) async {
    await mostrar(
      tester,
      app(AgendaPlanejadaFormPage(guarnicao: 'PMP Alfa', data: DateTime.now())),
    );
    await esperar(tester);
    await tester.tap(find.text('Assistida 12'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await salvar(tester, 'addponto');
  });

  testWidgets('Primeiro acesso', (tester) async {
    await mostrar(tester, app(const CompleteProfilePage()));
    await salvar(tester, 'completar');
    await mostrar(tester, app(const AccessPendingPage()));
    await salvar(tester, 'pendente');
  });

  testWidgets('Cadastro de autor', (tester) async {
    final snap = await tester.runAsync(
      () => db.collection('autores').doc('r5').get(),
    );
    final autor = Autor.fromMap('r5', snap!.data()!);
    await mostrar(tester, app(AutorFormPage(initial: autor)));
    await salvar(tester, 'autorform');
  });

  testWidgets('Cadastro de assistida', (tester) async {
    final a = await assistida(tester, 'a3');
    await mostrar(tester, app(AssistidaFormPage(initial: a)));
    await salvar(tester, 'assistidaform');
    await tester.drag(find.byType(ListView).first, const Offset(0, -1100));
    await tester.pump(const Duration(milliseconds: 400));
    await salvar(tester, 'assistidaform2');
  });
}
