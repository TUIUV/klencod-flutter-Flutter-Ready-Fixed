import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'state.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/exams_screen.dart';
import 'screens/books_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/profile_screen.dart';

/// مؤشر التبويب المشترك (يسمح للرئيسية بالتنقل السريع)
final ValueNotifier<int> tabIndex = ValueNotifier<int>(0);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TmxApp());
}

class TmxApp extends StatelessWidget {
  const TmxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        title: 'الثالث المتوسط الخارجي',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6366F1)),
          scaffoldBackgroundColor: const Color(0xFFF4F5FB),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF1B1E2A),
            elevation: 0,
            centerTitle: true,
          ),
          cardTheme: CardTheme(
            color: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        home: const RootShell(),
      );
  }
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  @override
  void initState() {
    super.initState();
    AppState.I.boot();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: AppState.I,
        builder: (context, _) {
          final st = AppState.I;
          if (!st.ready) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (!st.isAuthed) {
            return const AuthScreen();
          }
          final pages = [
            const HomeScreen(),
            const ExamsScreen(),
            const BooksScreen(),
            const ChatScreen(),
            const ProfileScreen(),
          ];
          return ValueListenableBuilder<int>(
            valueListenable: tabIndex,
            builder: (context, idx, _) => Scaffold(
            body: IndexedStack(index: idx, children: pages),
            bottomNavigationBar: NavigationBar(
              selectedIndex: idx,
              onDestinationSelected: (i) {
                tabIndex.value = i;
                if (i == 3) AppState.I.refreshNotifications();
              },
              destinations: [
                const NavigationDestination(
                    icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'الرئيسية'),
                const NavigationDestination(
                    icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: 'امتحني'),
                const NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'الكتب'),
                NavigationDestination(
                    icon: Badge(
                      isLabelVisible: AppState.I.unreadNotif > 0,
                      label: Text('${AppState.I.unreadNotif}'),
                      child: const Icon(Icons.chat_bubble_outline),
                    ),
                    selectedIcon: const Icon(Icons.chat_bubble),
                    label: 'الدردشة'),
                const NavigationDestination(
                    icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
              ],
            ),
          ));
        },
      ),
    );
  }
}

/// صفحة داخلية بإرجاع (ملازم/إحصائيات/إشعارات…) — تُفتح فوق القشرة.
class SubPage extends StatelessWidget {
  final String title;
  final Widget child;
  const SubPage({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: child,
      ),
    );
  }
}

void openSub(BuildContext context, String title, Widget child) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => SubPage(title: title, child: child),
  ));
}