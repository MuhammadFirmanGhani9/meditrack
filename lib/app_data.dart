import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'database_service.dart';

// =====================================================
// MODEL DATA OBAT
// =====================================================
class Medicine {
  final int id;
  String name;
  String type;
  String dosage;
  String usage;
  int stock;
  int minimumStock;
  bool isActive;

  Medicine({
    required this.id,
    required this.name,
    required this.type,
    required this.dosage,
    required this.usage,
    required this.stock,
    required this.minimumStock,
    this.isActive = true,
  });

  // Konversi dari Supabase (JSON) ke Object Dart
  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'],
      name: map['name'],
      type: map['type'],
      dosage: map['dosage'],
      usage: map['usage'],
      stock: map['stock'],
      minimumStock: map['minimum_stock'],
      isActive: map['is_active'] ?? true,
    );
  }

  // Konversi dari Object Dart ke JSON (untuk dikirim ke Supabase)
  Map<String, dynamic> toMap() {
    return {
      'user_id':
          Supabase.instance.client.auth.currentUser?.id, // <-- WAJIB UNTUK RLS
      'name': name,
      'type': type,
      'dosage': dosage,
      'usage': usage,
      'stock': stock,
      'minimum_stock': minimumStock,
      'is_active': isActive,
    };
  }
}

// =====================================================
// MODEL DATA JADWAL OBAT
// =====================================================
class MedicineSchedule {
  final int id;
  final int medicineId;
  String time;
  String dosage;
  DateTime date;
  bool isTaken;

  MedicineSchedule({
    required this.id,
    required this.medicineId,
    required this.time,
    required this.dosage,
    required this.date,
    this.isTaken = false,
  });

  factory MedicineSchedule.fromMap(Map<String, dynamic> map) {
    return MedicineSchedule(
      id: map['id'],
      medicineId: map['medicine_id'],
      time: map['time'],
      dosage: map['dosage'],
      // Karena di DB tipe DATE, kita parsing string menjadi DateTime
      date: DateTime.parse(map['date']),
      isTaken: map['is_taken'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id':
          Supabase.instance.client.auth.currentUser?.id, // <-- WAJIB UNTUK RLS
      'medicine_id': medicineId,
      'time': time,
      'dosage': dosage,
      // Format ke YYYY-MM-DD agar sesuai tipe DATE di Postgres
      'date':
          "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'is_taken': isTaken,
    };
  }
}

// =====================================================
// MODEL DATA JADWAL KONTROL
// =====================================================
class Appointment {
  final int id;
  String doctor;
  String hospital;
  String location;
  DateTime date;
  String time;
  String note;

  Appointment({
    required this.id,
    required this.doctor,
    required this.hospital,
    required this.location,
    required this.date,
    required this.time,
    required this.note,
  });

  factory Appointment.fromMap(Map<String, dynamic> map) {
    return Appointment(
      id: map['id'],
      doctor: map['doctor'],
      hospital: map['hospital'],
      location: map['location'],
      date: DateTime.parse(map['date']),
      time: map['time'],
      note: map['note'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id':
          Supabase.instance.client.auth.currentUser?.id, // <-- WAJIB UNTUK RLS
      'doctor': doctor,
      'hospital': hospital,
      'location': location,
      'date':
          "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'time': time,
      'note': note,
    };
  }
}

// =====================================================
// STATE MANAGEMENT (MENGHUBUNGKAN UI DENGAN SUPABASE)
// =====================================================
class AppData extends ChangeNotifier {
  AppData._() {
    _dbService = DatabaseService();
    fetchAllData(); // Ambil data otomatis saat aplikasi dibuka
  }

  static final AppData instance = AppData._();

  late final DatabaseService _dbService;

  // Data dari DB disimpan di memori (list) agar UI reaktif
  List<Medicine> medicines = [];
  List<MedicineSchedule> medicineSchedules = [];
  List<Appointment> appointments = [];

  bool isLoading = true;

  // ===================================================
  // AMBIL SEMUA DATA DARI SUPABASE
  // ===================================================
  Future<void> fetchAllData() async {
    // Jangan tarik data jika belum login
    if (Supabase.instance.client.auth.currentUser == null) return;

    isLoading = true;
    notifyListeners();

    try {
      // Tarik data secara paralel (bersamaan)
      final results = await Future.wait([
        _dbService.getMedicines(),
        _dbService.getSchedules(),
        _dbService.getAppointments(),
      ]);

      medicines = results[0] as List<Medicine>;
      medicineSchedules = results[1] as List<MedicineSchedule>;
      appointments = results[2] as List<Appointment>;
    } catch (e) {
      debugPrint('Gagal mengambil data: $e');
    } finally {
      isLoading = false;
      notifyListeners(); // Beritahu UI untuk me-render ulang
    }
  }

  // ===================================================
  // FUNGSI OBAT
  // ===================================================
  Future<void> addMedicine({
    required String name,
    required String type,
    required String dosage,
    required String usage,
    required int stock,
    required int minimumStock,
  }) async {
    final newMedicine = Medicine(
      id: 0,
      name: name,
      type: type,
      dosage: dosage,
      usage: usage,
      stock: stock,
      minimumStock: minimumStock,
    );

    await _dbService.insertMedicine(newMedicine);
    await fetchAllData(); // Refresh data setelah ditambah
  }

  // ===================================================
  // EDIT DATA OBAT
  // ===================================================
  Future<void> updateMedicine({
    required int id,
    required String name,
    required String type,
    required String dosage,
    required String usage,
    required int stock,
    required int minimumStock,
  }) async {
    final medicine = Medicine(
      id: id,
      name: name,
      type: type,
      dosage: dosage,
      usage: usage,
      stock: stock,
      minimumStock: minimumStock,
    );

    await _dbService.updateMedicine(medicine);
    await fetchAllData();
  }

  // ===================================================
  // FUNGSI JADWAL OBAT
  // ===================================================
  Future<void> addMedicineSchedule({
    required int medicineId,
    required String time,
    required String dosage,
    required DateTime date,
  }) async {
    final newSchedule = MedicineSchedule(
      id: 0,
      medicineId: medicineId,
      time: time,
      dosage: dosage,
      date: date,
    );

    await _dbService.insertSchedule(newSchedule);
    await fetchAllData();
  }

  // ===================================================
  // KONFIRMASI KONSUMSI OBAT + UPDATE STOK
  // ===================================================
  Future<void> toggleMedicineTaken(int scheduleId) async {
    final scheduleIndex = medicineSchedules.indexWhere(
      (s) => s.id == scheduleId,
    );

    if (scheduleIndex == -1) return;

    final schedule = medicineSchedules[scheduleIndex];

    final medicine = getMedicineById(schedule.medicineId);

    if (medicine == null) {
      throw Exception('Data obat tidak ditemukan.');
    }

    final oldStatus = schedule.isTaken;
    final newStatus = !oldStatus;

    // Untuk versi awal, setiap jadwal dianggap mengonsumsi
    // 1 unit stok (tablet, kapsul, atau unit).
    const int quantity = 1;

    if (newStatus && medicine.stock < quantity) {
      throw Exception('Stok obat tidak mencukupi.');
    }

    // Update status dan stok secara optimistis di UI.
    schedule.isTaken = newStatus;

    medicine.stock += newStatus ? -quantity : quantity;

    notifyListeners();

    try {
      await _dbService.updateScheduleStatus(scheduleId, newStatus);

      await _dbService.updateMedicineStock(medicine.id, medicine.stock);
    } catch (e) {
      // Kembalikan data UI jika database gagal.
      schedule.isTaken = oldStatus;
      medicine.stock += oldStatus ? quantity : -quantity;

      notifyListeners();

      rethrow;
    }
  }

  // ===================================================
  // FUNGSI JADWAL KONTROL
  // ===================================================
  Future<void> addAppointment({
    required String doctor,
    required String hospital,
    required String location,
    required DateTime date,
    required String time,
    required String note,
  }) async {
    final newAppointment = Appointment(
      id: 0,
      doctor: doctor,
      hospital: hospital,
      location: location,
      date: date,
      time: time,
      note: note,
    );

    await _dbService.insertAppointment(newAppointment);
    await fetchAllData();
  }

  // ===================================================
  // FUNGSI BANTUAN
  // ===================================================
  Medicine? getMedicineById(int id) {
    try {
      return medicines.firstWhere((medicine) => medicine.id == id);
    } catch (e) {
      return null;
    }
  }
}
