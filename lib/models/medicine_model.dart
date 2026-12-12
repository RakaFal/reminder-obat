import 'package:flutter/material.dart';

class MedicineModel {
  final String name;
  final String strength;
  final String doseQuantity;
  final String doseUnit;
  final String rule;

  final DateTime? startDate;
  final DateTime? endDate;

  final bool ongoing;
  final bool reminderEnabled;

  final int frequency;

  final List<TimeOfDay> schedules;
  final List<String> reminderModes;

  const MedicineModel({
    required this.name,
    required this.strength,
    required this.doseQuantity,
    required this.doseUnit,
    required this.rule,
    required this.startDate,
    required this.endDate,
    required this.ongoing,
    required this.reminderEnabled,
    required this.frequency,
    required this.schedules,
    required this.reminderModes,
  });

  String get doseSummary => '$doseQuantity $doseUnit setiap kali minum';

  String get scheduleSummary {
    return schedules.map((time) {
      return '${time.hour.toString().padLeft(2, '0')}.'
          '${time.minute.toString().padLeft(2, '0')}';
    }).join(', ');
  }
}
