import 'package:flutter/material.dart';

import '../models/habit.dart';
import 'design_tokens.dart';

abstract final class DailyStatusPresentation {
  static Color color(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => DesignColors.green,
      DailyBreakfastStatus.missed => DesignColors.error,
      DailyBreakfastStatus.pending => DesignColors.mutedInk,
    };
  }

  static Color background(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => DesignColors.softGreen,
      DailyBreakfastStatus.missed => const Color(0xFFFCE8E6),
      DailyBreakfastStatus.pending => DesignColors.cream,
    };
  }

  static IconData icon(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => Icons.check_rounded,
      DailyBreakfastStatus.missed => Icons.close_rounded,
      DailyBreakfastStatus.pending => Icons.schedule_outlined,
    };
  }

  static String label(DailyBreakfastStatus status) {
    return switch (status) {
      DailyBreakfastStatus.completed => 'Completed',
      DailyBreakfastStatus.missed => 'Missed',
      DailyBreakfastStatus.pending => 'Pending',
    };
  }
}
