// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:todo/cubits/auth_cubit.dart' as _i211;
import 'package:todo/cubits/task_cubit.dart' as _i490;
import 'package:todo/services/auth_service.dart' as _i613;
import 'package:todo/services/database_service.dart' as _i342;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.lazySingleton<_i613.AuthService>(() => _i613.AuthService());
    gh.lazySingleton<_i342.DatabaseService>(() => _i342.DatabaseService());
    gh.factory<_i490.TaskCubit>(
      () => _i490.TaskCubit(gh<_i342.DatabaseService>()),
    );
    gh.factory<_i211.AuthCubit>(() => _i211.AuthCubit(gh<_i613.AuthService>()));
    return this;
  }
}
