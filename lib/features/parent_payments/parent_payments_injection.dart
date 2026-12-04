import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/parent_payments/data/mock_payments_repository.dart';
import 'package:sahajpath_app/features/parent_payments/data/payments_repository_impl.dart';
import 'package:sahajpath_app/features/parent_payments/domain/payments.dart';
import 'package:sahajpath_app/features/parent_payments/presentation/payments_cubits.dart';

/// Registers parent payments (Step 9). Real mode uses the API (Razorpay checkout page served
/// by the backend); mock mode uses demo prices and simulated payments.
void registerParentPaymentsFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<PaymentsRepository>(MockPaymentsRepository.new);
  } else {
    sl.registerLazySingleton<PaymentsRepository>(
      () => PaymentsRepositoryImpl(sl()),
    );
  }
  sl
    ..registerFactoryParam<ChildPlanCubit, String, void>(
      (studentId, _) => ChildPlanCubit(sl(), studentId),
    )
    ..registerFactory(() => PaymentHistoryCubit(sl(), sl()));
}
