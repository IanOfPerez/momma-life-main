import 'package:mommolife/data/datasources/firestore_references_datasource.dart';
import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';
import 'package:mommolife/domain/entities/staff_member.dart';
import 'package:mommolife/domain/repositories/services_repository.dart';
import 'package:mommolife/domain/repositories/staff_repository.dart';

class FirestoreServicesRepository implements ServicesRepository {
  final FirestoreReferenceDataSource _dataSource;

  FirestoreServicesRepository(this._dataSource);

  @override
  Stream<List<ClinicService>> watchServices() => _dataSource.watchServices();

  @override
  Future<void> saveService(ClinicService service) =>
      _dataSource.saveService(service);

  @override
  Future<void> deleteService(String serviceId) =>
      _dataSource.deleteService(serviceId);
}

class FirestorePackagesRepository implements PackagesRepository {
  final FirestoreReferenceDataSource _dataSource;

  FirestorePackagesRepository(this._dataSource);

  @override
  Stream<List<MaternityPackage>> watchPackages() => _dataSource.watchPackages();

  @override
  Future<void> savePackage(MaternityPackage package) =>
      _dataSource.savePackage(package);

  @override
  Future<void> deletePackage(String packageId) =>
      _dataSource.deletePackage(packageId);
}

class FirestoreStaffRepository implements StaffRepository {
  final FirestoreReferenceDataSource _dataSource;

  FirestoreStaffRepository(this._dataSource);

  @override
  Stream<List<StaffMember>> watchStaff() => _dataSource.watchStaff();

  @override
  Future<void> saveStaff(StaffMember member) => _dataSource.saveStaff(member);

  @override
  Future<void> deleteStaff(String staffId) => _dataSource.deleteStaff(staffId);
}