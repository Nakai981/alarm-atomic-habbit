import 'dart:ui';

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'data/habit_store.dart';
import 'screens/alarm_screen.dart';
import 'screens/habits_screen.dart';
import 'screens/history_screen.dart';
import 'screens/plans_screen.dart';
import 'services/scheduler_service.dart';
import 'theme/app_theme.dart';
import 'widgets/atoms_icons.dart';
import 'widgets/unlock_reminder_sheet.dart';

class AlarmAtomicHabitApp extends StatefulWidget {
  const AlarmAtomicHabitApp({super.key});

  @override
  State<AlarmAtomicHabitApp> createState() => _AlarmAtomicHabitAppState();
}

class _AlarmAtomicHabitAppState extends State<AlarmAtomicHabitApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Alarm Atomic Habbit',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      theme: AppTheme.light(),
      home: _AppShell(navigatorKey: _navigatorKey),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  SchedulerService? _scheduler;
  bool _reminderOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final store = context.read<HabitStore>();
    _scheduler = SchedulerService(
      store: store,
      onAlarm: (event) async {
        final nav = widget.navigatorKey.currentState;
        if (nav == null) return;
        await nav.push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => AlarmScreen(
              plan: event.plan,
              phase: event.phase,
            ),
          ),
        );
      },
    )..start();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowUnlockReminder();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<HabitStore>().autoFailOverdue();
      _maybeShowUnlockReminder();
    }
  }

  Future<void> _maybeShowUnlockReminder() async {
    if (!mounted || _reminderOpen) return;
    final store = context.read<HabitStore>();
    final pending = store.pendingPlansForReminder();
    if (pending.isEmpty) return;

    _reminderOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        builder: (_) => UnlockReminderSheet(plans: pending),
      );
    } finally {
      _reminderOpen = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scheduler?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: TweenAnimationBuilder<double>(
        key: ValueKey(_selectedIndex),
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) {
          return Opacity(
            opacity: 0.86 + 0.14 * t,
            child: Transform.translate(
              offset: Offset(0, 6 * (1 - t)),
              child: child,
            ),
          );
        },
        child: IndexedStack(
          index: _selectedIndex,
          children: const [HabitsScreen(), PlansScreen(), HistoryScreen()],
        ),
      ),
      bottomNavigationBar: _AtomsBottomDock(
        selectedIndex: _selectedIndex,
        onSelected: (idx) {
          if (idx == _selectedIndex) return;
          HapticFeedback.selectionClick();
          setState(() => _selectedIndex = idx);
        },
      ),
    );
  }
}

class _AtomsBottomDock extends StatelessWidget {
  const _AtomsBottomDock({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (AtomNavKind.habits, 'Thói quen'),
      (AtomNavKind.replace, 'Thay thế'),
      (AtomNavKind.history, 'Lịch sử'),
    ];

    final alignX = -1.0 + selectedIndex * 1.0;

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14, top: 4),
          child: Container(
            width: 232,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x361E1C1A),
                  blurRadius: 28,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.espresso.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Stack(
                    children: [
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment(alignX, 0),
                        child: Container(
                          width: 70,
                          height: 46,
                          decoration: ShapeDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFDF6B),
                                Color(0xFFFFC436),
                              ],
                            ),
                            shape: AppTheme.squircle(radius: 34),
                            shadows: const [
                              BoxShadow(
                                color: Color(0x40F59E0B),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(items.length, (i) {
                          final (kind, tooltip) = items[i];
                          final selected = i == selectedIndex;
                          return Expanded(
                            child: Tooltip(
                              message: tooltip,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onSelected(i),
                                child: Center(
                                  child: AtomNavIcon(
                                    kind: kind,
                                    selected: selected,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
