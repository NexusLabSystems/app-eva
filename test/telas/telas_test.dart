// Gera imagens PNG das telas com dados de exemplo (nada real).
//
// Uso:  EVA_TELAS_DIR=/caminho flutter test test/telas
// Sem a variável, o teste só confere que as telas montam sem erro.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:patrulha_maria_da_penha/app_theme.dart';
import 'package:patrulha_maria_da_penha/models/app_user_profile.dart';
import 'package:patrulha_maria_da_penha/pages/guarnicao_agenda_page.dart';
import 'package:patrulha_maria_da_penha/pages/main_shell_page.dart';
import 'package:patrulha_maria_da_penha/pages/session_scope.dart';
import 'package:patrulha_maria_da_penha/services/app_firestore.dart';

import 'dados_exemplo.dart';

final _saida = Platform.environment['EVA_TELAS_DIR'];

Future<void> _carregarFontes() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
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
  await tester.pumpWidget(RepaintBoundary(key: _chave, child: w));
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> salvar(WidgetTester tester, String nome) async {
  final dir = _saida;
  if (dir == null) return;
  await tester.runAsync(() async {
    final rb = _chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await rb.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$nome.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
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

  testWidgets('Mais', (tester) async {
    await mostrar(tester, app(const MainShellPage()));
    await tester.tap(find.text('Mais').last);
    await tester.pump(const Duration(milliseconds: 400));
    await salvar(tester, 'mais');
  });
}
