import 'package:mommolife/domain/entities/clinic_service.dart';
import 'package:mommolife/domain/entities/maternity_package.dart';

abstract interface class ServicesRepository {
  Stream<List<ClinicService>> watchServices();

  Future<void> saveService(ClinicService service);
  Future<void> deleteService(String serviceId);
}

abstract interface class PackagesRepository {
  Stream<List<MaternityPackage>> watchPackages();

  Future<void> savePackage(MaternityPackage package);
  Future<void> deletePackage(String packageId);
}