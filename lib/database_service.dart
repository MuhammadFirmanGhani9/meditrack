import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_data.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ===================================================
  // VALIDASI PENGGUNA
  // ===================================================

  String _getCurrentUserId() {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      throw Exception('Pengguna belum login.');
    }

    return userId;
  }

  // Format tanggal YYYY-MM-DD
  String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // ===================================================
  // OBAT (MEDICINES)
  // ===================================================

  // Ambil semua data obat milik pengguna yang login
  Future<List<Medicine>> getMedicines() async {
    final userId = _getCurrentUserId();

    final response = await _supabase
        .from('medicines')
        .select()
        .eq('user_id', userId)
        .order('id', ascending: false);

    return response.map<Medicine>((map) => Medicine.fromMap(map)).toList();
  }

  // Tambah data obat
  Future<void> insertMedicine(Medicine medicine) async {
    final userId = _getCurrentUserId();

    final data = medicine.toMap();
    data.remove('id');
    data['user_id'] = userId;

    await _supabase.from('medicines').insert(data);
  }

  // Edit data obat
  Future<void> updateMedicine(Medicine medicine) async {
    final userId = _getCurrentUserId();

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
    final userId = _getCurrentUserId();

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
    final userId = _getCurrentUserId();

    final response = await _supabase
        .from('medicine_schedules')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: true)
        .order('time', ascending: true);

    return response
        .map<MedicineSchedule>((map) => MedicineSchedule.fromMap(map))
        .toList();
  }

  // Tambah jadwal obat
  Future<void> insertSchedule(MedicineSchedule schedule) async {
    final userId = _getCurrentUserId();

    final data = schedule.toMap();
    data.remove('id');
    data['user_id'] = userId;
    data['date'] = _formatDate(schedule.date);

    await _supabase.from('medicine_schedules').insert(data);
  }

  // Edit jadwal obat
  Future<void> updateSchedule(MedicineSchedule schedule) async {
    final userId = _getCurrentUserId();

    await _supabase
        .from('medicine_schedules')
        .update({
          'medicine_id': schedule.medicineId,
          'time': schedule.time,
          'dosage': schedule.dosage,
          'date': _formatDate(schedule.date),
          'is_taken': schedule.isTaken,
        })
        .eq('id', schedule.id)
        .eq('user_id', userId);
  }

  // Update status konsumsi obat
  Future<void> updateScheduleStatus(int scheduleId, bool isTaken) async {
    final userId = _getCurrentUserId();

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
    final userId = _getCurrentUserId();

    final response = await _supabase
        .from('appointments')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: true)
        .order('time', ascending: true);

    return response
        .map<Appointment>((map) => Appointment.fromMap(map))
        .toList();
  }

  // Tambah jadwal kontrol
  Future<void> insertAppointment(Appointment appointment) async {
    final userId = _getCurrentUserId();

    final data = appointment.toMap();

    // ID dibuat otomatis oleh database
    data.remove('id');

    // Pastikan jadwal menjadi milik pengguna yang login
    data['user_id'] = userId;

    // Pastikan format tanggal sesuai PostgreSQL DATE
    data['date'] = _formatDate(appointment.date);

    // Insert dan minta Supabase mengembalikan data
    await _supabase.from('appointments').insert(data).select();
  }
}
