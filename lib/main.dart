import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'pages/dashboard_page.dart';
import 'pages/history_page.dart';
import 'pages/meals_tracker_page.dart';
import 'pages/steps_tracker_page.dart';
import 'pages/water_tracker_page.dart';
import 'services/firestore_service.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Skip Firebase initialization on web for now (requires manual Firebase setup)
  if (!kIsWeb) {
    await Firebase.initializeApp();
    await _verifyFirestoreConnection();
  }

  runApp(const HealthTrackerApp());
}

Future<void> _verifyFirestoreConnection() async {
  try {
    await FirebaseFirestore.instance
        .collection('health_data')
        .doc('connect_test')
        .set({
      'status': 'ok',
      'checkedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  } catch (error) {
    debugPrint('Firestore connection test failed: $error');
  }
}

class HealthTrackerApp extends StatelessWidget {
  const HealthTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Health Tracker',
        theme: ThemeData(
          scaffoldBackgroundColor: AppColors.background,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primaryAccent,
            brightness: Brightness.light,
            primary: AppColors.primaryAccent,
            surface: AppColors.background,
            onSurface: AppColors.text,
          ),
          useMaterial3: true,
        ),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Health Tracker',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Firebase Configuration Required for Web',
                    style: TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'To use this app on the web, you need to set up Firebase with your project credentials.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      debugPrint('Web Firebase setup required');
                    },
                    child: const Text('Configure Firebase'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Health Tracker',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryAccent,
          brightness: Brightness.light,
          primary: AppColors.primaryAccent,
          surface: AppColors.background,
          onSurface: AppColors.text,
        ),
        useMaterial3: true,
      ),
      home: const MainNavigationPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late final FirestoreService _firestoreService;

  int _currentIndex = 0;
  final DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _firestoreService = FirestoreService();
  }

  void _changeTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DashboardPage(
        firestoreService: _firestoreService,
        selectedDate: _selectedDate,
        onOpenWater: () => _changeTab(1),
        onOpenSteps: () => _changeTab(2),
        onOpenMeals: () => _changeTab(3),
        onOpenHistory: () => _changeTab(4),
      ),
      WaterTrackerPage(
        firestoreService: _firestoreService,
        selectedDate: _selectedDate,
      ),
      StepsTrackerPage(
        firestoreService: _firestoreService,
        selectedDate: _selectedDate,
      ),
      MealsTrackerPage(
        firestoreService: _firestoreService,
        selectedDate: _selectedDate,
      ),
      HistoryPage(
        firestoreService: _firestoreService,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _changeTab,
        selectedItemColor: AppColors.primaryAccent,
        unselectedItemColor: AppColors.navUnselected,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_drink_rounded),
            label: 'Water',
          ),
          BottomNavigationBarItem(
              icon: Icon(Icons.directions_walk), label: 'Steps'),
          BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu_rounded), label: 'Meals'),
          BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded), label: 'History'),
        ],
      ),
    );
  }
}
