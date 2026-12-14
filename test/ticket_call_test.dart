import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_mi_ficha/features/tickets/presentation/screens/ticket_list_screen.dart';
import 'package:flutter_application_mi_ficha/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final resume in [false, true]) {
    final scenario = resume ? 'al volver a la aplicación' : 'en primer plano';
    testWidgets('avisa una sola vez cuando el médico llama $scenario', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view.physicalSize = const Size(440, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      AuthService.accessToken = 'patient-token';
      addTearDown(AuthService.logout);

      final messenger = tester.binding.defaultBinaryMessenger;
      const sound = MethodChannel('mificha/ticket_call');
      final signals = <String>[];
      messenger.setMockMethodCallHandler(sound, (call) async {
        signals.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(sound, null));

      var status = 'EN_ESPERA';
      var unavailable = false;
      var ticketReads = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: TicketListScreen()));
          await tester.pumpAndSettle();
          expect(find.text('EN COLA'), findsOneWidget);
          expect(find.text('Es tu turno'), findsNothing);

          unavailable = true;
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();
          expect(find.text('EN COLA'), findsOneWidget);
          unavailable = false;

          if (resume) {
            for (final state in [
              AppLifecycleState.inactive,
              AppLifecycleState.hidden,
              AppLifecycleState.paused,
            ]) {
              tester.binding.handleAppLifecycleStateChanged(state);
            }
            final readsBeforePause = ticketReads;
            status = 'ATENDIENDO';
            await tester.pump(const Duration(seconds: 16));
            expect(ticketReads, readsBeforePause);
            expect(signals, isEmpty);

            for (final state in [
              AppLifecycleState.hidden,
              AppLifecycleState.inactive,
              AppLifecycleState.resumed,
            ]) {
              tester.binding.handleAppLifecycleStateChanged(state);
            }
            await tester.pump();
            expect(ticketReads, readsBeforePause + 1);
            await tester.pump(const Duration(milliseconds: 350));
          } else {
            status = 'ATENDIENDO';
            await tester.pump(const Duration(seconds: 8));
          }
          await tester.pumpAndSettle();
          expect(signals, ['play']);
          expect(find.text('Es tu turno'), findsOneWidget);
          expect(find.textContaining('ficha 12'), findsOneWidget);
          expect(
            find.textContaining('Dirígete a Consultorio B-02'),
            findsOneWidget,
          );

          await tester.tap(find.text('Entendido'));
          await tester.pumpAndSettle();
          expect(find.text('FICHA LLAMADA'), findsOneWidget);
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();
          expect(find.text('Es tu turno'), findsNothing);
          expect(signals, ['play']);

          status = 'ATENDIDO';
          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();
          expect(find.text('FICHA LLAMADA'), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          final path = request.url.path;
          if (path == '/api/v1/appointments/mi-fichas') {
            ticketReads++;
            expectSync(
              request.headers['authorization'],
              'Bearer patient-token',
            );
            if (unavailable) return http.Response('', 503);
            return http.Response(
              jsonEncode([
                {
                  'id': 'ficha-12',
                  'estado': status,
                  'token_number': 12,
                  'target_date': '2026-12-14',
                  'consultorio': 'Consultorio B-02',
                },
              ]),
              200,
            );
          }
          if (path == '/api/v1/services') return http.Response('[]', 200);
          return http.Response('{}', 200);
        }),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }
}
