import 'package:figma/core/injection/injection.dart';
import 'package:figma/presentation/providers/add_feed_provider.dart';
import 'package:figma/presentation/providers/auth_provider.dart';
import 'package:figma/presentation/providers/category_provider.dart';
import 'package:figma/presentation/providers/home_feed_provider.dart';
import 'package:figma/presentation/providers/my_feed_provider.dart';
import 'package:figma/screens/Home_Screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'login_page/login_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(repository: Injection.authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => HomeFeedProvider(repository: Injection.feedRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => MyFeedProvider(repository: Injection.feedRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider(repository: Injection.categoryRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => AddFeedProvider(repository: Injection.feedRepository),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Figma',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: const LoginScreen(),
        routes: {
          '/home': (_) => const HomeScreen(),
        },
      ),
    );
  }
}
