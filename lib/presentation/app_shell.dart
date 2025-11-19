// lib/presentation/app_shell.dart
import 'package:flutter/material.dart';
import 'views/home/home_view.dart';
import 'views/appointments/appointments_view.dart';
import 'views/profile/profile_view.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  final _pages = const [
    HomeView(),
    AppointmentsView(),
    ProfileView(),
  ];

  @override
  Widget build(BuildContext context) {
    const homeLabel = 'Inicio';
    const apptsLabel = 'Mis citas';
    const profileLabel = 'Perfil';
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: homeLabel),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: apptsLabel),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: profileLabel),
        ],
        onDestinationSelected: (i) => setState(() => _index = i),
        // Usamos NavigationBarTheme a través de labels dinámicos usando semanticsLabel no es posible,
        // por lo que reconstruimos el widget con etiquetas memorizadas.
      ),
    );
  }
}