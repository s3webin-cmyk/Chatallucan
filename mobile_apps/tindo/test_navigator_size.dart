import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            Container(color: Colors.red),
            Offstage(
              offstage: false,
              child: Navigator(
                onGenerateRoute: (settings) => MaterialPageRoute(
                  builder: (context) => Scaffold(
                    backgroundColor: Colors.green,
                    body: Center(child: Text("I should cover the red screen")),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
