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

  Map<String, dynamic> toMap() {
    return {
      'user_id': Supabase.instance.client.auth.currentUser?.id,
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
      date: DateTime.parse(map['date']),
      isTaken: map['is_taken'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': Supabase.instance.client.auth.currentUser?.id,
      'medicine_id': medicineId,
      'time': time,
      'dosage': dosage,
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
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
      'user_id': Supabase.instance.client.auth.currentUser?.id,
      'doctor': doctor,
      'hospital': hospital,
      'location': location,
      'date':
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'time': time,
      'note': note,
    };
  }
}

// =====================================================
// STATE MANAGEMENT
// =====================================================
class AppData extends ChangeNotifier {
  AppData._() {
    _dbService = DatabaseService();
  }

  static final AppData instance = AppData._();

  late final DatabaseService _dbService;

  // Data dari database
  List<Medicine> medicines = [];
  List<MedicineSchedule> medicineSchedules = [];
  List<Appointment> appointments = [];

  bool isLoading = false;

  // ===================================================
  // AMBIL SEMUA DATA DARI SUPABASE
  // ===================================================
  Future<void> fetchAllData() async {
    final currentUser = Supabase.instance.client.auth.currentUser;

    // Jika belum login, kosongkan data pengguna
    if (currentUser == null) {
      medicines = [];
      medicineSchedules = [];
      appointments = [];

      isLoading = false;
      notifyListeners();
      return;
    }

    isLoading = true;
    notifyListeners();

    try {
      final results = await Future.wait([
        _dbService.getMedicines(),
        _dbService.getSchedules(),
        _dbService.getAppointments(),
      ]);

      medicines = results[0] as List<Medicine>;
      medicineSchedules = results[1] as List<MedicineSchedule>;
      appointments = results[2] as List<Appointment>;
    } catch (e, stackTrace) {
      debugPrint('Gagal mengambil data MediTrack: $e');
      debugPrintStack(stackTrace: stackTrace);

      // Error diteruskan agar pemanggil bisa menanganinya
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ===================================================
  // FUNGSI TAMBAH OBAT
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
    await fetchAllData();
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
    final existingMedicine = getMedicineById(id);

    if (existingMedicine == null) {
      throw Exception('Data obat tidak ditemukan.');
    }

    final updatedMedicine = Medicine(
      id: id,
      name: name,
      type: type,
      dosage: dosage,
      usage: usage,
      stock: stock,
      minimumStock: minimumStock,
      isActive: existingMedicine.isActive,
    );

    await _dbService.updateMedicine(updatedMedicine);
    await fetchAllData();
  }

  // ===================================================
  // FUNGSI TAMBAH JADWAL OBAT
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
  // EDIT JADWAL OBAT
  // ===================================================
  Future<void> updateMedicineSchedule({
    required int scheduleId,
    required int medicineId,
    required String time,
    required String dosage,
    required DateTime date,
  }) async {
    final existingSchedule = medicineSchedules.firstWhere(
      (schedule) => schedule.id == scheduleId,
      orElse: () => throw Exception('Jadwal obat tidak ditemukan.'),
    );

    final updatedSchedule = MedicineSchedule(
      id: existingSchedule.id,
      medicineId: medicineId,
      time: time,
      dosage: dosage,
      date: date,
      isTaken: existingSchedule.isTaken,
    );

    await _dbService.updateSchedule(updatedSchedule);
    await fetchAllData();
  }

  // ===================================================
  // KONFIRMASI KONSUMSI OBAT + UPDATE STOK
  // ===================================================
  Future<void> toggleMedicineTaken(int scheduleId) async {
    final scheduleIndex = medicineSchedules.indexWhere(
      (schedule) => schedule.id == scheduleId,
    );

    if (scheduleIndex == -1) {
      throw Exception('Jadwal obat tidak ditemukan.');
    }

    final schedule = medicineSchedules[scheduleIndex];
    final medicine = getMedicineById(schedule.medicineId);

    if (medicine == null) {
      throw Exception('Data obat tidak ditemukan.');
    }

    final oldStatus = schedule.isTaken;
    final newStatus = !oldStatus;

    // Satu jadwal dianggap mengonsumsi satu unit stok
    const int quantity = 1;

    if (newStatus && medicine.stock < quantity) {
      throw Exception('Stok obat tidak mencukupi.');
    }

    final oldStock = medicine.stock;
    final newStock = oldStock + (newStatus ? -quantity : quantity);

    // Update tampilan sementara
    schedule.isTaken = newStatus;
    medicine.stock = newStock;
    notifyListeners();

    try {
      await _dbService.updateMedicineStock(medicine.id, newStock);
      await _dbService.updateScheduleStatus(scheduleId, newStatus);
    } catch (e) {
      // Kembalikan tampilan jika proses database gagal
      schedule.isTaken = oldStatus;
      medicine.stock = oldStock;
      notifyListeners();

      // Refresh untuk memastikan data sesuai database
      try {
        await fetchAllData();
      } catch (refreshError) {
        debugPrint('Gagal refresh setelah update stok: $refreshError');
      }

      rethrow;
    }
  }

  // ===================================================
  // FUNGSI TAMBAH JADWAL KONTROL
  // ===================================================
  Future<void> addAppointment({
    required String doctor,
    required String hospital,
    required String location,
    required DateTime date,
    required String time,
    required String note,
  }) async {
    final currentUser = Supabase.instance.client.auth.currentUser;

    if (currentUser == null) {
      throw Exception('Silakan login terlebih dahulu.');
    }

    final newAppointment = Appointment(
      id: 0,
      doctor: doctor.trim(),
      hospital: hospital.trim(),
      location: location.trim(),
      date: date,
      time: time,
      note: note.trim(),
    );

    // Simpan data kontrol ke Supabase
    await _dbService.insertAppointment(newAppointment);

    // Muat ulang agar data terbaru muncul di halaman
    await fetchAllData();
  }

  // ===================================================
  // FUNGSI BANTUAN
  // ===================================================
  Medicine? getMedicineById(int id) {
    try {
      return medicines.firstWhere((medicine) => medicine.id == id);
    } catch (_) {
      return null;
    }
  }
}
