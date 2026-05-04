import 'package:flutter_test/flutter_test.dart';
import 'package:apex_core/src/app.dart';
import 'package:apex_core/src/app_services.dart';

void main() {
  testWidgets('renders empty Spark-safe feed shell', (tester) async {
    await tester.pumpWidget(ApexCoreApp(services: AppServices.test()));
    await tester.pumpAndSettle();

    expect(find.text('ApexCore'), findsOneWidget);
    expect(find.text('Noch keine Assets'), findsOneWidget);
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
