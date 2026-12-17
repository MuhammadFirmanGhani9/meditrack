import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_data.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ===================================================
  // OBAT (MEDICINES)
  // ===================================================

  // Ambil semua data obat milik pengguna yang login
  Future<List<Medicine>> getMedicines() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    final response = await _supabase
        .from('medicines')
        .select()
        .eq('user_id', userId);

    return response.map((map) => Medicine.fromMap(map)).toList();
  }

  // Tambah data obat
  Future<void> insertMedicine(Medicine medicine) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    final data = medicine.toMap();
    data['user_id'] = userId;

    await _supabase.from('medicines').insert(data);
  }

  // Edit data obat
  Future<void> updateMedicine(Medicine medicine) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _supabase
        .from('medicines')
        .update({
          'name': medicine.name,
          'type': medicine.type,
          'dosage': medicine.dosage,
          'usage': medicine.usage,
          'stock': medicine.stock,
          'minimum_stock': medicine.minimumStock,
          'is_active': medicine.isActive,
        })
        .eq('id', medicine.id)
        .eq('user_id', userId);
  }

  // Update stok obat
  Future<void> updateMedicineStock(int medicineId, int newStock) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _supabase
        .from('medicines')
        .update({'stock': newStock})
        .eq('id', medicineId)
        .eq('user_id', userId);
  }

  // ===================================================
  // JADWAL OBAT (MEDICINE SCHEDULES)
  // ===================================================

  // Ambil semua jadwal obat milik pengguna
  Future<List<MedicineSchedule>> getSchedules() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    final response = await _supabase
        .from('medicine_schedules')
        .select()
        .eq('user_id', userId);

    return response.map((map) => MedicineSchedule.fromMap(map)).toList();
  }

  // Tambah jadwal obat
  Future<void> insertSchedule(MedicineSchedule schedule) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    final data = schedule.toMap();
    data['user_id'] = userId;

    await _supabase.from('medicine_schedules').insert(data);
  }

  // Edit jadwal obat
  Future<void> updateSchedule(MedicineSchedule schedule) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _supabase
        .from('medicine_schedules')
        .update({
          'medicine_id': schedule.medicineId,
          'time': schedule.time,
          'dosage': schedule.dosage,
          'date':
              "${schedule.date.year}-${schedule.date.month.toString().padLeft(2, '0')}-${schedule.date.day.toString().padLeft(2, '0')}",
          'is_taken': schedule.isTaken,
        })
        .eq('id', schedule.id)
        .eq('user_id', userId);
  }

  // Update status konsumsi obat
  Future<void> updateScheduleStatus(int scheduleId, bool isTaken) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    await _supabase
        .from('medicine_schedules')
        .update({'is_taken': isTaken})
        .eq('id', scheduleId)
        .eq('user_id', userId);
  }

  // ===================================================
  // JADWAL KONTROL (APPOINTMENTS)
  // ===================================================

  // Ambil semua jadwal kontrol milik pengguna
  Future<List<Appointment>> getAppointments() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    final response = await _supabase
        .from('appointments')
        .select()
        .eq('user_id', userId);

    return response.map((map) => Appointment.fromMap(map)).toList();
  }

  // Tambah jadwal kontrol
  Future<void> insertAppointment(Appointment appointment) async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    final data = appointment.toMap();
    data['user_id'] = userId;

    await _supabase.from('appointments').insert(data);
  }
}
