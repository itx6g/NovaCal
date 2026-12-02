import 'package:flutter/material.dart';

void main() => runApp(const NovaCalApp());

class NovaCalApp extends StatelessWidget {
  const NovaCalApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NovaCal',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.white,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
        ),
        home: const CalculatorPage(),
      );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  String display = '0';
  String stored = '';
  String operation = '';
  bool newInput = false;

  String format(double n) {
    if (!n.isFinite) return 'Error';
    return n == n.roundToDouble() ? n.toInt().toString() : n.toString();
  }

  void press(String key) {
    setState(() {
      if (key == 'AC') {
        display = '0'; stored = ''; operation = ''; newInput = false;
      } else if (key == '⌫') {
        if (!newInput) display = display.length > 1 ? display.substring(0, display.length - 1) : '0';
      } else if (key == '%') {
        display = format((double.tryParse(display) ?? 0) / 100);
        newInput = true;
      } else if (['+', '−', '×', '÷'].contains(key)) {
        stored = display; operation = key; newInput = true;
      } else if (key == '=') {
        if (stored.isEmpty || operation.isEmpty) return;
        final a = double.tryParse(stored) ?? 0;
        final b = double.tryParse(display) ?? 0;
        double result;
        switch (operation) {
          case '+': result = a + b; break;
          case '−': result = a - b; break;
          case '×': result = a * b; break;
          case '÷':
            if (b == 0) { display = 'Error'; stored = ''; operation = ''; newInput = true; return; }
            result = a / b; break;
          default: return;
        }
        display = format(result); stored = ''; operation = ''; newInput = true;
      } else if (key == '.') {
        if (newInput) { display = '0.'; newInput = false; }
        else if (!display.contains('.')) { display += '.'; }
      } else {
        if (newInput || display == '0' || display == 'Error') {
          display = key; newInput = false;
        } else {
          display += key;
        }
      }
    });
  }

  Widget button(String label, {int flex = 1}) => Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: SizedBox(
            height: 68,
            child: ElevatedButton(
              onPressed: () => press(label),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: const Color(0xFFE9E9E9),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
              ),
              child: Text(label),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['AC', '⌫', '%', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('NovaCal'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: double.infinity,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(display, style: const TextStyle(fontSize: 64, color: Colors.black, fontWeight: FontWeight.w300)),
              ),
            ),
            ...rows.map((row) => Row(children: row.map((k) => button(k)).toList())),
            Row(children: [button('0', flex: 2), button('.'), button('=')]),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
