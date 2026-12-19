import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('Test Get.close(2) removes all modal barriers', (WidgetTester tester) async {
    // 1. Build a basic GetMaterialApp
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Center(
                child: ElevatedButton(
                  key: const Key('openSheet1'),
                  onPressed: () {
                    Get.bottomSheet(
                      Container(
                        key: const Key('sheet1'),
                        height: 200,
                        color: Colors.white,
                        child: ElevatedButton(
                          key: const Key('openSheet2'),
                          onPressed: () {
                            Get.bottomSheet(
                              Container(
                                key: const Key('sheet2'),
                                height: 200,
                                color: Colors.blue,
                                child: ElevatedButton(
                                  key: const Key('closeSheets'),
                                  onPressed: () {
                                    Get.close(2);
                                  },
                                  child: const Text('Close'),
                                ),
                              ),
                            );
                          },
                          child: const Text('Next'),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              );
            },
          ),
        ),
      ),
    );

    // Initial state: One transparent modal barrier from the default PageRoute
    expect(find.byType(ModalBarrier), findsOneWidget);

    // 2. Open first sheet
    await tester.tap(find.byKey(const Key('openSheet1')));
    await tester.pumpAndSettle();

    // Verify first sheet is open and TWO modal barriers exist
    expect(find.byKey(const Key('sheet1')), findsOneWidget);
    expect(find.byType(ModalBarrier), findsNWidgets(2));

    // 3. Open second sheet
    await tester.tap(find.byKey(const Key('openSheet2')));
    await tester.pumpAndSettle();

    // Verify second sheet is open and THREE modal barriers exist
    expect(find.byKey(const Key('sheet2')), findsOneWidget);
    expect(find.byType(ModalBarrier), findsNWidgets(3));

    // 4. Close both sheets using Navigator.pop
    // We need a BuildContext, so let's find the 'closeSheets' button's context
    final BuildContext closeContext = tester.element(find.byKey(const Key('closeSheets')));
    Navigator.of(closeContext).pop();
    Navigator.of(closeContext).pop();
    
    await tester.pumpAndSettle();

    // Verify both sheets are closed and only the default modal barrier remains
    expect(find.byKey(const Key('sheet1')), findsNothing);
    expect(find.byKey(const Key('sheet2')), findsNothing);
    expect(find.byType(ModalBarrier), findsOneWidget);
  });
}
