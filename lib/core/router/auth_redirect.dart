import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

String? authRedirect({required AuthState state, required String location}) {
  final isPublic = AppRoutes.isPublic(location);
  if (state is AuthAuthenticated) return isPublic ? AppRoutes.wallet : null;
  if (!isPublic) return AppRoutes.login;
  return null;
}
