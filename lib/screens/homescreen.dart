import 'dart:async';

import 'package:flutter/material.dart';
import 'package:salawati/models/prayers_model.dart';
import 'package:salawati/services/prayer_api.dart';
import 'package:salawati/widgits/custom_app_bar.dart';
import 'package:salawati/widgits/next_prayer.dart';
import 'package:salawati/widgits/quranic_verse.dart';
import 'package:timezone/timezone.dart' as tz;

class Homescreen extends StatefulWidget {
  const Homescreen({super.key, this.fetchDay, this.clock = DateTime.now});

  final FetchDay? fetchDay;
  final DateTime Function() clock;

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> with WidgetsBindingObserver {
  final _api = PrayerApi();
  late tz.TZDateTime _now;
  Timer? _timer;
  Schedule? _today;
  Schedule? _tomorrow;
  bool _failed = false;
  bool _loading = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _now = egyptDate(widget.clock());
    _refresh();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _tick();
      if (_failed && !_loading) _refresh();
      _startTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _api.close();
    super.dispose();
  }

  void _tick() {
    final now = egyptDate(widget.clock());
    if (!DateUtils.isSameDay(_now, now)) {
      _now = now;
      final cached = _tomorrow;
      _tomorrow = null;
      _today = cached != null && DateUtils.isSameDay(cached[Prayer.fajr], now)
          ? cached
          : null;
      _refresh();
      return;
    }
    _now = now;
    if (_today == null) return;
    setState(() {});
    if (!_loading &&
        !_failed &&
        _tomorrow == null &&
        nextPrayer(_today!, now) == null) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final request = ++_request;
    final day = _now;
    final fetch = widget.fetchDay ?? _api.fetchDay;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final today = await fetch(day);
      if (!mounted || request != _request) return;
      setState(() => _today = today);
      if (nextPrayer(today, _now) == null) {
        final tomorrow = await fetch(nextDay(day));
        if (!mounted || request != _request) return;
        _tomorrow = tomorrow;
      }
    } catch (_) {
      if (mounted && request == _request) _failed = true;
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = _today;
    final next = today == null ? null : nextPrayer(today, _now);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide =
                bounds.maxWidth >= 700 &&
                MediaQuery.textScalerOf(context).scale(20) <= 30;
            final side = bounds.maxWidth < 360 ? 12.0 : 20.0;
            final card = NextPrayer(
              now: _now,
              prayer: next ?? Prayer.fajr,
              time: next == null ? (_tomorrow?[Prayer.fajr]) : (today?[next]),
              tomorrow: next == null,
              failed: _failed,
              onRetry: _refresh,
            );
            final timetable = today == null
                ? null
                : Prayers(
                    prayerTimes: today,
                    next: next,
                    compact: bounds.maxHeight < 720,
                  );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wide ? 1024 : 580,
                      minHeight: bounds.maxHeight,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(side, 8, side, 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CustomAppBar(day: _now),
                          const SizedBox(height: 12),
                          if (today == null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: _failed
                                  ? RetryMessage(onRetry: _refresh)
                                  : const CircularProgressIndicator(),
                            )
                          else if (wide)
                            Row(
                              key: const ValueKey('two-columns'),
                              children: [
                                Expanded(child: card),
                                const SizedBox(width: 20),
                                Expanded(child: timetable!),
                              ],
                            )
                          else ...[
                            card,
                            const SizedBox(height: 14),
                            timetable!,
                          ],
                          if (_failed && next != null)
                            RetryMessage(onRetry: _refresh),
                          const SizedBox(height: 16),
                          const QuranicVerse(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
