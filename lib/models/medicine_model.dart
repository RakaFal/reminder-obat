import 'package:flutter/material.dart';

class MedicineModel {
  final String name;
  final String strength;

  final String doseQuantity;
  final String doseUnit;

  final DateTime? startDate;
  final DateTime? endDate;
  final bool ongoing;

  final int frequency;
  final String rule;

  final List<TimeOfDay> schedules;

  final bool reminderEnabled;
  final List<String> reminderModes;

  MedicineModel({
    required this.name,
    required this.strength,
    required this.doseQuantity,
    required this.doseUnit,
    required this.startDate,
    required this.endDate,
    required this.ongoing,
    required this.frequency,
    required this.rule,
    required this.schedules,
    required this.reminderEnabled,
    required this.reminderModes,
  });

  String get doseSummary {
    return '$doseQuantity $doseUnit';
  }

  String get scheduleSummary {
    return schedules
        .map((time) => '${time.hour.toString().padLeft(2, '0')}.'
            '${time.minute.toString().padLeft(2, '0')}')
        .join(', ');
  }
}

class MedicineLogModel {
  final String medicineName;
  final DateTime date;
  final TimeOfDay scheduledTime;
  final String status;
  final String? note;

  MedicineLogModel({
    required this.medicineName,
    required this.date,
    required this.scheduledTime,
    required this.status,
    this.note,
  });
}
