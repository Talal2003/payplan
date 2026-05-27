import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/payment_plan_provider.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = StorageService();
  await storageService.init();

  final notificationService = NotificationService.instance;
  await notificationService.init();
  await notificationService.requestPermissions();

  runApp(PayPlanApp(storageService: storageService));
}

class PayPlanApp extends StatelessWidget {
  const PayPlanApp({super.key, required this.storageService});

  final StorageService storageService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PaymentPlanProvider(
        storageService: storageService,
        notificationService: NotificationService.instance,
      )..loadPlans(),
      child: MaterialApp(
        title: 'PayPlan',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomeScreen(),
      ),
    );
  }
}
