import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _result;
  bool _isRunning = false;

  // ---------- Isolate Task ----------
  Future<void> _runIsolateTask() async {
    if (_isRunning) return;

    setState(() {
      _isRunning = true;
      _result = null;
    });

    final results = await Future.wait([
      _runHeavyTaskInIsolate(500000000),
      _runHeavyTaskInIsolate(500000000),
    ]);

    setState(() {
      _result = 'Sum results (Isolates): ${results[0]} and ${results[1]}';
      _isRunning = false;
    });
  }

  Future<int> _runHeavyTaskInIsolate(int count) async {
    final receivePort = ReceivePort();

    await Isolate.spawn(_heavyTask, receivePort.sendPort);

    final sendPort = await receivePort.first as SendPort;

    final response = ReceivePort();
    sendPort.send([count, response.sendPort]);

    return await response.first as int;
  }

  static Future<void> _heavyTask(SendPort mainSendPort) async {
    final port = ReceivePort();
    mainSendPort.send(port.sendPort);

    await for (final message in port) {
      final int count = message[0];
      final SendPort replyTo = message[1];

      var sum = 0;
      for (var i = 0; i < count; i++) {
        sum += i % 10;
      }

      replyTo.send(sum);
    }
  }

  // ---------- Main Thread Task ----------
  Future<void> _runSingleThreadTask() async {
    if (_isRunning) return;

    setState(() {
      _isRunning = true;
      _result = null;
    });

    await Future.delayed(const Duration(microseconds: 10));

    final sum1 = _heavyTaskSync(500000000);
    final sum2 = _heavyTaskSync(500000000);

    setState(() {
      _result = 'Sum results (Single Thread): $sum1 and $sum2';
      _isRunning = false;
    });
  }

  int _heavyTaskSync(int count) {
    var sum = 0;
    for (var i = 0; i < count; i++) {
      sum += i % 10;
    }
    return sum;
  }

  // ---------- Compute Task ----------
  Future<void> _runComputeTask() async {
    if (_isRunning) return;

    setState(() {
      _isRunning = true;
      _result = null;
    });

    final results = await Future.wait([
      compute(_heavyTaskCompute, 500000000),
      compute(_heavyTaskCompute, 500000000),
    ]);

    setState(() {
      _result = 'Sum results (Compute): ${results[0]} and ${results[1]}';
      _isRunning = false;
    });
  }

  static int _heavyTaskCompute(int count) {
    var sum = 0;
    for (var i = 0; i < count; i++) {
      sum += i % 10;
    }
    return sum;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Multi-Isolate vs Single Thread vs Compute'),
      ),
      body: Center(
        child: _isRunning
            ? const CircularProgressIndicator()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: _isRunning ? null : _runSingleThreadTask,
                    child: const Text('Run Main Thread Task'),
                  ),

                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isRunning ? null : _runIsolateTask,
                    child: const Text('Run Isolate Spawn Task'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isRunning ? null : _runComputeTask,
                    child: const Text('Run Compute Task'),
                  ),
                  const SizedBox(height: 40),
                  if (_result != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        _result!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
