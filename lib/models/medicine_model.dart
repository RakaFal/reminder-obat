import 'dart:convert';

import 'package:flutter/material.dart';

class MedicineModel {
  final int? id;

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
    this.id,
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

  MedicineModel copyWith({
    int? id,
  }) {
    return MedicineModel(
      id: id ?? this.id,
      name: name,
      strength: strength,
      doseQuantity: doseQuantity,
      doseUnit: doseUnit,
      rule: rule,
      startDate: startDate,
      endDate: endDate,
      ongoing: ongoing,
      reminderEnabled: reminderEnabled,
      frequency: frequency,
      schedules: schedules,
      reminderModes: reminderModes,
    );
  }

  // RINGKASAN DOSIS

  String get doseSummary => '$doseQuantity $doseUnit setiap kali minum';

  // RINGKASAN JADWAL

  String get scheduleSummary {
    return schedules.map((time) {
      return '${time.hour.toString().padLeft(2, '0')}.'
          '${time.minute.toString().padLeft(2, '0')}';
    }).join(', ');
  }

  // KONVERSI MODEL KE MAP SQLITE

  Map<String, Object?> toMap() {
    final map = <String, Object?>{
      'name': name,
      'strength': strength,
      'dose_quantity': doseQuantity,
      'dose_unit': doseUnit,
      'rule': rule,
      'start_date': startDate?.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'ongoing': ongoing ? 1 : 0,
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'frequency': frequency,

      // Menyimpan jadwal sebagai JSON.
      'schedules': jsonEncode(
        schedules.map((time) {
          return {
            'hour': time.hour,
            'minute': time.minute,
          };
        }).toList(),
      ),

      // Menyimpan mode pengingat sebagai JSON.
      'reminder_modes': jsonEncode(reminderModes),
    };

    // ID hanya disertakan jika obat sudah memiliki ID.
    if (id != null) {
      map['id'] = id;
    }

    return map;
  }

  // KONVERSI MAP SQLITE KE MODEL

  factory MedicineModel.fromMap(Map<String, Object?> map) {
    DateTime? readDate(Object? value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    bool readBool(Object? value) {
      return value == 1 || value == true;
    }

    final rawSchedules = jsonDecode(
      map['schedules'] as String? ?? '[]',
    ) as List<dynamic>;

    final rawReminderModes = jsonDecode(
      map['reminder_modes'] as String? ?? '[]',
    ) as List<dynamic>;

    return MedicineModel(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String? ?? '',
      strength: map['strength'] as String? ?? '',
      doseQuantity: map['dose_quantity'] as String? ?? '',
      doseUnit: map['dose_unit'] as String? ?? '',
      rule: map['rule'] as String? ?? '',
      startDate: readDate(map['start_date']),
      endDate: readDate(map['end_date']),
      ongoing: readBool(map['ongoing']),
      reminderEnabled: readBool(map['reminder_enabled']),
      frequency: (map['frequency'] as num?)?.toInt() ?? 1,
      schedules: rawSchedules.map((item) {
        final schedule = Map<String, dynamic>.from(item as Map);

        return TimeOfDay(
          hour: (schedule['hour'] as num).toInt(),
          minute: (schedule['minute'] as num).toInt(),
        );
      }).toList(),
      reminderModes: rawReminderModes.map((item) => item.toString()).toList(),
    );
  }
}
