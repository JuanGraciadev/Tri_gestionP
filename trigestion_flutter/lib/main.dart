import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/config/app_router.dart';
import 'core/config/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/auth_local_datasource.dart';
import 'features/auth/data/datasources/auth_remote_datasource.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/get_current_user_usecase.dart';
import 'features/auth/domain/usecases/login_usecase.dart';
import 'features/auth/domain/usecases/logout_usecase.dart';
import 'features/auth/domain/usecases/register_usecase.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar dependencias
  await initializeDependencies();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            final repository = AuthRepositoryImpl(
              remoteDataSource: AuthRemoteDataSourceImpl(
                apiClient: sl(),
              ),
              localDataSource: AuthLocalDataSourceImpl(
                secureStorage: sl(),
                sharedPreferences: sl(),
              ),
            );

            return AuthBloc(
              loginUseCase: LoginUseCase(repository: repository),
              logoutUseCase: LogoutUseCase(repository: repository),
              getCurrentUserUseCase: GetCurrentUserUseCase(repository: repository),
              registerUseCase: RegisterUseCase(repository: repository),
            )..add(const CheckAuthStatus());
          },
        ),
      ],
      child: MaterialApp.router(
        title: 'Trigestion',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
