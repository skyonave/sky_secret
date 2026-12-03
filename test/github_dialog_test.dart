import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skysecret/i18n/translations.g.dart';
import 'package:skysecret/ui/github/github_dialog.dart';
import 'package:skysecret/ui/shared/app_theme.dart';

void main() {
  for (final locale in [AppLocale.en, AppLocale.ru]) {
    for (final problem in <String?>[null, 'authorization']) {
      testWidgets('replace token focuses the form and shows $problem in ${locale.name}', (tester) async {
        tester.view.physicalSize = const Size(460, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await LocaleSettings.setLocale(locale);
        const token = 'github_pat_SYNTHETIC_REPLACEMENT_1234567890';
        const address = 'https://github.com/fixture/backup';
        final response = Completer<Map<String, dynamic>>();
        final state = <String, dynamic>{
          'address': address,
          'busy': false,
          'usable': true,
          'signedIn': true,
          'status': 'ready',
          'problem': null,
          'login': 'fixture',
          'repository': 'fixture/backup',
          'remote': [
            for (var index = 0; index < 30; index++)
              {'id': index.toRadixString(16).padLeft(32, '0'), 'blob': '0' * 40, 'size': 100},
          ],
        };
        var requests = 0;
        await tester.pumpWidget(
          TranslationProvider(
            child: MaterialApp(
              theme: AppTheme.theme,
              home: GitHubDialog(
                initial: state,
                restore: (_, _) async => false,
                action: (method, arguments) async {
                  if (method == 'state') return state;
                  expect(method, 'connectToken');
                  expect(arguments, {'token': token, 'repository': address, 'initialize': false});
                  requests++;
                  final result = await response.future;
                  state.addAll(result);
                  return state;
                },
              ),
            ),
          ),
        );
        await tester.ensureVisible(find.text(t.githubReplaceToken));
        await tester.tap(find.text(t.githubReplaceToken));
        await tester.pumpAndSettle();
        final tokenField = find.byWidgetPredicate((widget) => widget is TextField && widget.obscureText);
        final field = tester.widget<TextField>(tokenField);
        expect(field.focusNode?.hasFocus, isTrue);
        expect(tokenField.hitTestable(), findsOneWidget);
        expect(tester.widgetList<TextField>(find.byType(TextField)).first.controller!.text, address);
        await tester.enterText(tokenField, token);
        final permissions = find.byType(CheckboxListTile).first;
        await tester.ensureVisible(permissions);
        await tester.tap(permissions);
        await tester.pump();
        await tester.ensureVisible(find.text(t.githubConnect));
        await tester.tap(find.text(t.githubConnect));
        await tester.pump();
        expect(requests, 1);
        expect(field.controller!.text, isEmpty);
        expect(find.text(t.githubWorking).hitTestable(), findsOneWidget);
        response.complete({...state, 'status': problem == null ? 'ready' : 'failed', 'problem': problem});
        await tester.pumpAndSettle();
        expect(find.text(problem == null ? t.githubReady : t.githubAuthError).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
