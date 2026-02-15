import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/chat_provider.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

class OmagamesApp extends StatelessWidget {
  const OmagamesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer3<ThemeProvider, AuthProvider, ChatProvider>(
      builder: (context, themeProvider, authProvider, chatProvider, child) {
        // Initialiser le ChatProvider dès que l'utilisateur est connecté
        if (authProvider.isAuthenticated && 
            authProvider.userId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            chatProvider.init(
              authProvider.userId!,
              authProvider.user!.displayName,
            );
          });
        }

        return MaterialApp(
          title: 'Omagames Authenticator',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          home: authProvider.isAuthenticated 
              ? const HomeScreen() 
              : const LoginScreen(),
        );
      },
    );
  }
}
