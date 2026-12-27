import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/models.dart';
import 'screens/call_history_screen.dart';
import 'screens/contact_details_screen.dart';
import 'screens/contact_form_screen.dart';
import 'screens/contacts_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/group_call_screen.dart';
import 'screens/login_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EcmsApp());
}

class EcmsApp extends StatelessWidget {
  final AppState? appState;
  final bool showSplash;

  const EcmsApp({super.key, this.appState, this.showSplash = true});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) {
        final state = appState ?? AppState();
        if (appState == null) {
          state.initialize();
        }
        return state;
      },
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: 'Kawach 360',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: state.themeMode,
            home: _AppEntryGate(
              showSplash: showSplash && appState == null,
              state: state,
            ),
          );
        },
      ),
    );
  }
}

class _AppEntryGate extends StatefulWidget {
  final bool showSplash;
  final AppState state;

  const _AppEntryGate({required this.showSplash, required this.state});

  @override
  State<_AppEntryGate> createState() => _AppEntryGateState();
}

class _AppEntryGateState extends State<_AppEntryGate> {
  late bool _splashDone = !widget.showSplash;

  @override
  void initState() {
    super.initState();
    if (widget.showSplash) {
      Future<void>.delayed(const Duration(milliseconds: 850), () {
        if (mounted) setState(() => _splashDone = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashDone) {
      return const SplashScreen();
    }
    if (!widget.state.isUnlocked && widget.state.loginEnabled) {
      return const LoginScreen();
    }
    return const MainShell();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  void _openAddContact() {
    Navigator.of(context).push(
      MaterialPageRoute<Contact>(
        builder: (_) => const ContactFormScreen(),
      ),
    );
  }

  void _openEditContact(Contact contact) {
    Navigator.of(context).push(
      MaterialPageRoute<Contact>(
        builder: (_) => ContactFormScreen(existing: contact),
      ),
    );
  }

  void _openContactDetails(Contact contact) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContactDetailsScreen(contactId: contact.id),
      ),
    );
  }

  void _openGroupCall({int? categoryId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GroupCallScreen(initialCategoryId: categoryId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final width = MediaQuery.of(context).size.width;
    final useRail = width >= 880;

    final screens = [
      DashboardScreen(
        onAddContact: _openAddContact,
        onViewContacts: () => setState(() => _selectedIndex = 1),
        onViewHistory: () => setState(() => _selectedIndex = 3),
        onOpenSettings: () => setState(() => _selectedIndex = 4),
        onOpenContact: _openContactDetails,
        onStartGroupCall: _openGroupCall,
      ),
      ContactsScreen(
        onAddContact: _openAddContact,
        onOpenContact: _openContactDetails,
        onEditContact: _openEditContact,
        onOpenSettings: () => setState(() => _selectedIndex = 4),
        onStartGroupCall: _openGroupCall,
      ),
      const GroupCallScreen(embedded: true),
      CallHistoryScreen(
        onOpenSettings: () => setState(() => _selectedIndex = 4),
      ),
      const SettingsScreen(),
    ];

    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.contacts_outlined),
        selectedIcon: Icon(Icons.contacts_rounded),
        label: 'Contacts',
      ),
      NavigationDestination(
        icon: Icon(Icons.phone_in_talk_outlined),
        selectedIcon: Icon(Icons.phone_in_talk_rounded),
        label: 'Group Call',
      ),
      NavigationDestination(
        icon: Icon(Icons.history_outlined),
        selectedIcon: Icon(Icons.history_rounded),
        label: 'History',
      ),
      NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        selectedIcon: Icon(Icons.settings_rounded),
        label: 'Settings',
      ),
    ];

    return Scaffold(
      appBar: useRail
          ? null
          : AppBar(
              title: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.asset(
                      'assets/kawach_360_icon.png',
                      width: 28,
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.shield_rounded, size: 22),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Kawach 360'),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: state.refreshAll,
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: Row(
        children: [
          if (useRail)
            Container(
              width: 230,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF24324B)
                        : AppTheme.borderLight,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.borderLight),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                'assets/kawach_360_icon.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.shield_rounded,
                                  color: AppTheme.primaryNavy,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kawach 360',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'Emergency Contacts',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    _RailItem(
                      icon: Icons.home_outlined,
                      selectedIcon: Icons.home_rounded,
                      label: 'Home',
                      selected: _selectedIndex == 0,
                      onTap: () => setState(() => _selectedIndex = 0),
                    ),
                    _RailItem(
                      icon: Icons.contacts_outlined,
                      selectedIcon: Icons.contacts_rounded,
                      label: 'Contacts',
                      selected: _selectedIndex == 1,
                      onTap: () => setState(() => _selectedIndex = 1),
                    ),
                    _RailItem(
                      icon: Icons.phone_in_talk_outlined,
                      selectedIcon: Icons.phone_in_talk_rounded,
                      label: 'Group Call',
                      selected: _selectedIndex == 2,
                      onTap: () => setState(() => _selectedIndex = 2),
                    ),
                    _RailItem(
                      icon: Icons.history_outlined,
                      selectedIcon: Icons.history_rounded,
                      label: 'Call History',
                      selected: _selectedIndex == 3,
                      onTap: () => setState(() => _selectedIndex = 3),
                    ),
                    _RailItem(
                      icon: Icons.settings_outlined,
                      selectedIcon: Icons.settings_rounded,
                      label: 'Settings',
                      selected: _selectedIndex == 4,
                      onTap: () => setState(() => _selectedIndex = 4),
                    ),
                    const Spacer(),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Icon(
                            Icons.storage_rounded,
                            size: 14,
                            color: state.backendOnline
                                ? AppTheme.callEmerald
                                : AppTheme.primaryNavy,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              state.backendOnline
                                  ? 'Local DB (${state.databaseMode})'
                                  : 'Local Database',
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Refresh',
                            iconSize: 18,
                            onPressed: state.refreshAll,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: destinations,
            ),
      floatingActionButton: (!useRail && _selectedIndex == 1)
          ? FloatingActionButton.extended(
              onPressed: _openAddContact,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            )
          : null,
    );
  }
}

class _RailItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RailItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          dense: true,
          leading: Icon(
            selected ? selectedIcon : icon,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
          title: Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? scheme.primary : scheme.onSurface,
            ),
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
