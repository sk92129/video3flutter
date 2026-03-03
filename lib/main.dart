import 'package:flutter/material.dart';
import 'package:video3flutter/analyze_screen.dart';
import 'package:video3flutter/predict_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Video 3 Flutter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _selectedIndex = 0;

  Future<void> _onDestinationSelected(int index) async {
    setState(() {
      _selectedIndex = index;
    });

    if (index == 0) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (context) => const PredictScreen()),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const AnalyzeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Weather Tools'),
      ),
      body: const Center(child: Text('Choose Predict or Analyze')),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome),
            label: 'Predict',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            label: 'Analyze',
          ),
        ],
      ),
    );
  }
}
