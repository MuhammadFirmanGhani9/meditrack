import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_data.dart';

class DatabaseService {
  final _supabase = Supabase.instance.client;

  // ==========================================
  // OBAT (MEDICINES)
  // ==========================================
  Future<List<Medicine>> getMedicines() async {
    final response = await _supabase.from('medicines').select();
    return response.map((map) => Medicine.fromMap(map)).toList();
  }

  Future<void> insertMedicine(Medicine medicine) async {
    await _supabase.from('medicines').insert(medicine.toMap());
  }

  // ==========================================
  // JADWAL OBAT (MEDICINE SCHEDULES)
  // ==========================================
  Future<List<MedicineSchedule>> getSchedules() async {
    final response = await _supabase.from('medicine_schedules').select();
    return response.map((map) => MedicineSchedule.fromMap(map)).toList();
  }

  Future<void> insertSchedule(MedicineSchedule schedule) async {
    await _supabase.from('medicine_schedules').insert(schedule.toMap());
  }

  Future<void> updateScheduleStatus(int scheduleId, bool isTaken) async {
    await _supabase
        .from('medicine_schedules')
        .update({'is_taken': isTaken})
        .eq('id', scheduleId);
  }

  // ==========================================
  // JADWAL KONTROL (APPOINTMENTS)
  // ==========================================
  Future<List<Appointment>> getAppointments() async {
    final response = await _supabase.from('appointments').select();
    return response.map((map) => Appointment.fromMap(map)).toList();
  }

  Future<void> insertAppointment(Appointment appointment) async {
    await _supabase.from('appointments').insert(appointment.toMap());
  }
}