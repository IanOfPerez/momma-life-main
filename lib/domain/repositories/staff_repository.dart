import 'package:mommolife/domain/entities/staff_member.dart';

abstract interface class StaffRepository {
  Stream<List<StaffMember>> watchStaff();

  Future<void> saveStaff(StaffMember member);
  Future<void> deleteStaff(String staffId);
}