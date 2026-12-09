import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:vegetable_product_app/src/configs/injector/injector.dart';

final getIt = GetIt.I;

void configureDepedencies() {
  getIt.registerLazySingleton<Dio>(() {
    final dio = Dio(
      BaseOptions(
        validateStatus: (status) => status != null && status < 400,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );

    dio.interceptors.add(ApiInterceptor(dio));
    return dio;
  });

  /// App Essentials
  getIt.registerLazySingleton(() => ThemeBloc());

  getIt.registerLazySingleton(() => TranslateBloc());

  getIt.registerLazySingleton(() => AppRouteConf());

  getIt.registerFactory(() => SplashBloc());

  /// Login & OTP
  getIt.registerLazySingleton<SendOtpUseCase>(() => SendOtpUseCase(getIt<Repository>()));
  getIt.registerFactory<SendOtpBloc>(() => SendOtpBloc(getIt<SendOtpUseCase>()));
  getIt.registerFactory<SendOtpFormBloc>(() => SendOtpFormBloc());

  getIt.registerLazySingleton<VerifyOtpUseCase>(() => VerifyOtpUseCase(getIt<Repository>()));
  getIt.registerFactory<VerifyOtpBloc>(
    () => VerifyOtpBloc(
      getIt<VerifyOtpUseCase>(),
      getIt<SendOtpUseCase>(),
    ),
  );
  getIt.registerFactory<VerifyOtpFormBloc>(() => VerifyOtpFormBloc());

  /// Register
  getIt.registerLazySingleton<RegisterUseCase>(() => RegisterUseCase(getIt<Repository>()));
  getIt.registerFactory<RegisterBloc>(() => RegisterBloc(getIt<RegisterUseCase>()));
  getIt.registerFactory<RegisterFormBloc>(() => RegisterFormBloc());

  /// Address
  getIt.registerLazySingleton<AddressListUseCase>(() => AddressListUseCase(getIt<Repository>()));
  getIt.registerFactory<AddressListBloc>(() => AddressListBloc(getIt<AddressListUseCase>()));
  getIt.registerLazySingleton<AddAddressUseCase>(() => AddAddressUseCase(getIt<Repository>()));
  getIt.registerFactory<AddAddressBloc>(() => AddAddressBloc(getIt<AddAddressUseCase>()));
  getIt.registerFactory<AddAddressFormBloc>(() => AddAddressFormBloc());
  getIt.registerLazySingleton<EditAddressUseCase>(() => EditAddressUseCase(getIt<Repository>()));
  getIt.registerFactory<EditAddressBloc>(() => EditAddressBloc(getIt<EditAddressUseCase>()));
  getIt.registerFactory<EditAddressFormBloc>(() => EditAddressFormBloc());
  getIt.registerLazySingleton<DeleteAddressUseCase>(() => DeleteAddressUseCase(getIt<Repository>()));
  getIt.registerFactory<DeleteAddressBloc>(() => DeleteAddressBloc(getIt<DeleteAddressUseCase>()));

  /// Wallet
  getIt.registerLazySingleton<WalletSummaryUseCase>(() => WalletSummaryUseCase(getIt<Repository>()));
  getIt.registerFactory<WalletSummaryBloc>(() => WalletSummaryBloc(getIt<WalletSummaryUseCase>()));

  /// Home
  getIt.registerLazySingleton<HomeUseCase>(() => HomeUseCase(getIt<Repository>()));
  getIt.registerFactory<HomeBloc>(() => HomeBloc(getIt<HomeUseCase>()));

  /// Profile
  getIt.registerLazySingleton<ProfileDetailsUseCase>(() => ProfileDetailsUseCase(getIt<Repository>()));
  getIt.registerFactory<ProfileDetailsBloc>(() => ProfileDetailsBloc(getIt<ProfileDetailsUseCase>()));

  /// API Helper

  getIt.registerLazySingleton(() => NetworkInfo());

  getIt.registerLazySingleton<Repository>(() => AuthRepositoryImpl(getIt<RemoteDataSourceImpl>(), getIt<NetworkInfo>()));
  getIt.registerLazySingleton(() => AuthRepositoryImpl(getIt<RemoteDataSourceImpl>(), getIt<NetworkInfo>()),);

  getIt.registerLazySingleton(() => RemoteDataSourceImpl(getIt<ApiHelper>()));

  getIt.registerLazySingleton(() => ApiHelper(getIt<Dio>()));
}
