import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AlarmPage extends StatefulWidget {
  final String title;
  final Future<void> Function() onStop;
  final Future<void> Function() onSnooze;

  const AlarmPage({
    super.key,
    required this.title,
    required this.onStop,
    required this.onSnooze,
  });

  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage>
    with SingleTickerProviderStateMixin {
  static const Color alarmOrange = Color(0xFFFF9500);
  static const Color alarmBlack = Color(0xFF000000);
  static const Color buttonGray = Color(0xFF1C1C1E);
  static const Color alarmWhite = Colors.white;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  DateTime _now = DateTime.now();

  Timer? _clockTimer;
  bool _processing = false;

  @override
  void initState() {
    super.initState();

    _clockTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (!mounted) return;

        setState(() {
          _now = DateTime.now();
        });
      },
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _shakeAnimation = Tween<double>(
      begin: -0.25,
      end: 0.25,
    ).animate(
      CurvedAnimation(
        parent: _shakeController,
        curve: Curves.easeInOut,
      ),
    );

    _shakeController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _shakeController.dispose();
    ;
    super.dispose();
  }

  String get _formattedTime {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  Future<void> _handleAction({
    required bool snooze,
  }) async {
    if (_processing) return;

    setState(() {
      _processing = true;
    });

    try {
      if (snooze) {
        await widget.onSnooze();
      } else {
        await widget.onStop();
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengatur alarm: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: alarmBlack,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 24,
              ),
              child: Column(
                children: [
                  const Spacer(),

                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _shakeAnimation.value,
                        child: child,
                      );
                    },
                    child: const Icon(
                      Icons.alarm_rounded,
                      size: 72,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    'Pengingat Minum Obat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: alarmWhite,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    _formattedTime,
                    style: const TextStyle(
                      fontSize: 88,
                      fontWeight: FontWeight.w200,
                      color: alarmWhite,
                      height: 1.1,
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: alarmWhite,
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Sudah waktunya minum obat.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: alarmWhite,
                    ),
                  ),

                  const Spacer(),

                  // Tombol Snooze
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: ElevatedButton(
                      onPressed: _processing
                          ? null
                          : () => _handleAction(
                                snooze: true,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: alarmOrange,
                        foregroundColor: alarmWhite,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Snooze',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tombol Matikan
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: ElevatedButton(
                      onPressed: _processing
                          ? null
                          : () => _handleAction(
                                snooze: false,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: buttonGray,
                        foregroundColor: alarmWhite,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Matikan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
