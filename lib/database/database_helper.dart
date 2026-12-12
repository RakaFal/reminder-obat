import 'dart:convert';

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/medicine_model.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  static const String _databaseName = 'reminder_obat.db';
  static const int _databaseVersion = 1;

  // =========================================================
  // DATABASE INITIALIZATION
  // =========================================================

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  // =========================================================
  // CREATE TABLES
  // =========================================================

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        strength TEXT NOT NULL,
        dose_quantity TEXT NOT NULL,
        dose_unit TEXT NOT NULL,
        rule TEXT NOT NULL,
        start_date TEXT,
        end_date TEXT,
        ongoing INTEGER NOT NULL DEFAULT 0,
        reminder_enabled INTEGER NOT NULL DEFAULT 0,
        frequency INTEGER NOT NULL DEFAULT 1,
        reminder_modes TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        position INTEGER NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,

        FOREIGN KEY (medicine_id)
          REFERENCES medicines(id)
          ON DELETE CASCADE,

        UNIQUE(medicine_id, position)
      )
    ''');

    await db.execute('''
      CREATE TABLE intake_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        schedule_id INTEGER,
        scheduled_date TEXT NOT NULL,
        scheduled_time TEXT,
        status TEXT NOT NULL,
        recorded_at TEXT NOT NULL,
        taken_at TEXT,
        note TEXT DEFAULT '',
        barrier_reason TEXT,

        FOREIGN KEY (medicine_id)
          REFERENCES medicines(id)
          ON DELETE CASCADE,

        FOREIGN KEY (schedule_id)
          REFERENCES schedules(id)
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE barrier_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        intake_record_id INTEGER NOT NULL UNIQUE,
        medicine_id INTEGER NOT NULL,
        reason TEXT NOT NULL,
        barrier_date TEXT NOT NULL,
        recorded_at TEXT NOT NULL,

        FOREIGN KEY (intake_record_id)
          REFERENCES intake_records(id)
          ON DELETE CASCADE,

        FOREIGN KEY (medicine_id)
          REFERENCES medicines(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_schedules_medicine
      ON schedules(medicine_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_intake_date
      ON intake_records(scheduled_date)
    ''');

    await db.execute('''
      CREATE INDEX idx_barrier_date
      ON barrier_records(barrier_date)
    ''');
  }

  // =========================================================
  // MEDICINE CRUD
  // =========================================================

  Future<int> insertMedicine(MedicineModel medicine) async {
    final db = await database;

    return db.transaction((txn) async {
      final now = DateTime.now().toIso8601String();

      final data = medicine.toMap()
        ..remove('id')
        ..remove('schedules');

      data['created_at'] = now;
      data['updated_at'] = now;

      final medicineId = await txn.insert(
        'medicines',
        data,
      );

      await _insertSchedules(
        txn,
        medicineId,
        medicine.schedules,
      );

      return medicineId;
    });
  }

  Future<void> _insertSchedules(
    DatabaseExecutor txn,
    int medicineId,
    List<dynamic> schedules,
  ) async {
    for (int i = 0; i < schedules.length; i++) {
      final time = schedules[i];

      await txn.insert(
        'schedules',
        {
          'medicine_id': medicineId,
          'position': i,
          'hour': time.hour,
          'minute': time.minute,
        },
      );
    }
  }

  Future<List<MedicineModel>> getAllMedicines() async {
    final db = await database;

    final rows = await db.query(
      'medicines',
      orderBy: 'created_at DESC',
    );

    final medicines = <MedicineModel>[];

    for (final row in rows) {
      medicines.add(
        await _medicineFromRow(db, row),
      );
    }

    return medicines;
  }

  Future<MedicineModel?> getMedicineById(int id) async {
    final db = await database;

    final rows = await db.query(
      'medicines',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return _medicineFromRow(db, rows.first);
  }

  Future<MedicineModel> _medicineFromRow(
    DatabaseExecutor executor,
    Map<String, Object?> row,
  ) async {
    final scheduleRows = await executor.query(
      'schedules',
      where: 'medicine_id = ?',
      whereArgs: [row['id']],
      orderBy: 'position ASC',
    );

    final medicineMap = Map<String, Object?>.from(row);

    medicineMap['schedules'] = jsonEncode(
      scheduleRows.map((schedule) {
        return {
          'hour': schedule['hour'],
          'minute': schedule['minute'],
        };
      }).toList(),
    );

    return MedicineModel.fromMap(medicineMap);
  }

  Future<bool> updateMedicine(MedicineModel medicine) async {
    if (medicine.id == null) {
      throw ArgumentError(
        'Medicine ID tidak boleh kosong saat update.',
      );
    }

    final db = await database;

    return db.transaction((txn) async {
      final data = medicine.toMap()
        ..remove('id')
        ..remove('schedules');

      data['updated_at'] = DateTime.now().toIso8601String();

      final updated = await txn.update(
        'medicines',
        data,
        where: 'id = ?',
        whereArgs: [medicine.id],
      );

      if (updated == 0) return false;

      await txn.delete(
        'schedules',
        where: 'medicine_id = ?',
        whereArgs: [medicine.id],
      );

      await _insertSchedules(
        txn,
        medicine.id!,
        medicine.schedules,
      );

      return true;
    });
  }

  Future<int> deleteMedicine(int id) async {
    final db = await database;

    return db.delete(
      'medicines',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================================================
  // SCHEDULE CRUD / READ
  // =========================================================

  Future<List<Map<String, Object?>>> getSchedulesForMedicine(
    int medicineId,
  ) async {
    final db = await database;

    return db.query(
      'schedules',
      where: 'medicine_id = ?',
      whereArgs: [medicineId],
      orderBy: 'position ASC',
    );
  }

  // =========================================================
  // INTAKE RECORDS
  // =========================================================

  String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<int> insertIntakeRecord({
    required int medicineId,
    int? scheduleId,
    required DateTime scheduledDate,
    String? scheduledTime,
    required String status,
    required DateTime recordedAt,
    DateTime? takenAt,
    String note = '',
    String? barrierReason,
  }) async {
    final db = await database;

    return db.transaction((txn) async {
      final data = {
        'medicine_id': medicineId,
        'schedule_id': scheduleId,
        'scheduled_date': _dateOnly(scheduledDate),
        'scheduled_time': scheduledTime,
        'status': status,
        'recorded_at': recordedAt.toIso8601String(),
        'taken_at': takenAt?.toIso8601String(),
        'note': note,
        'barrier_reason': barrierReason,
      };

      final recordId = await txn.insert(
        'intake_records',
        data,
      );

      await _syncBarrierRecord(
        txn,
        recordId: recordId,
        medicineId: medicineId,
        scheduledDate: scheduledDate,
        recordedAt: recordedAt,
        reason: barrierReason,
      );

      return recordId;
    });
  }

  Future<bool> updateIntakeRecord({
    required int id,
    required int medicineId,
    int? scheduleId,
    required DateTime scheduledDate,
    String? scheduledTime,
    required String status,
    required DateTime recordedAt,
    DateTime? takenAt,
    String note = '',
    String? barrierReason,
  }) async {
    final db = await database;

    return db.transaction((txn) async {
      final updated = await txn.update(
        'intake_records',
        {
          'medicine_id': medicineId,
          'schedule_id': scheduleId,
          'scheduled_date': _dateOnly(scheduledDate),
          'scheduled_time': scheduledTime,
          'status': status,
          'recorded_at': recordedAt.toIso8601String(),
          'taken_at': takenAt?.toIso8601String(),
          'note': note,
          'barrier_reason': barrierReason,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      if (updated == 0) return false;

      await _syncBarrierRecord(
        txn,
        recordId: id,
        medicineId: medicineId,
        scheduledDate: scheduledDate,
        recordedAt: recordedAt,
        reason: barrierReason,
      );

      return true;
    });
  }

  Future<void> _syncBarrierRecord(
    DatabaseExecutor txn, {
    required int recordId,
    required int medicineId,
    required DateTime scheduledDate,
    required DateTime recordedAt,
    required String? reason,
  }) async {
    await txn.delete(
      'barrier_records',
      where: 'intake_record_id = ?',
      whereArgs: [recordId],
    );

    if (reason == null || reason.trim().isEmpty) return;

    await txn.insert(
      'barrier_records',
      {
        'intake_record_id': recordId,
        'medicine_id': medicineId,
        'reason': reason,
        'barrier_date': _dateOnly(scheduledDate),
        'recorded_at': recordedAt.toIso8601String(),
      },
    );
  }

  Future<List<Map<String, Object?>>> getIntakeRecords({
    int? medicineId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final arguments = <Object?>[];

    if (medicineId != null) {
      conditions.add('medicine_id = ?');
      arguments.add(medicineId);
    }

    if (startDate != null) {
      conditions.add('scheduled_date >= ?');
      arguments.add(_dateOnly(startDate));
    }

    if (endDate != null) {
      conditions.add('scheduled_date <= ?');
      arguments.add(_dateOnly(endDate));
    }

    return db.query(
      'intake_records',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'scheduled_date DESC, recorded_at DESC',
    );
  }

  Future<int> deleteIntakeRecord(int id) async {
    final db = await database;

    return db.delete(
      'intake_records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================================================
  // BARRIER RECORDS
  // =========================================================

  Future<List<Map<String, Object?>>> getBarrierRecords({
    DateTime? startDate,
    DateTime? endDate,
    int? medicineId,
  }) async {
    final db = await database;

    final conditions = <String>[];
    final arguments = <Object?>[];

    if (startDate != null) {
      conditions.add('br.barrier_date >= ?');
      arguments.add(_dateOnly(startDate));
    }

    if (endDate != null) {
      conditions.add('br.barrier_date <= ?');
      arguments.add(_dateOnly(endDate));
    }

    if (medicineId != null) {
      conditions.add('br.medicine_id = ?');
      arguments.add(medicineId);
    }

    final whereClause =
        conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    return db.rawQuery('''
      SELECT
        br.*,
        m.name AS medicine_name,
        ir.scheduled_time,
        ir.status
      FROM barrier_records br
      INNER JOIN medicines m
        ON m.id = br.medicine_id
      INNER JOIN intake_records ir
        ON ir.id = br.intake_record_id
      $whereClause
      ORDER BY br.barrier_date DESC, br.recorded_at DESC
    ''', arguments);
  }
}
