import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/models/app_user_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/auth_validators.dart';
import '../../utils/firebase_error_handler.dart';

import '../../widgets/app_logo_widget.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final UserRole initialPortal;

  const LoginScreen({
    Key? key,
    this.initialPortal = UserRole.student,
  }) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late UserRole _selectedPortal;
  bool _obscurePassword = true;
  bool _autoValidate = false;

  @override
  void initState() {
    super.initState();
    _selectedPortal = widget.initialPortal;
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPortal != widget.initialPortal) {
      _selectedPortal = widget.initialPortal;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchPortal(UserRole portal) {
    if (_selectedPortal == portal) return;
    setState(() {
      _selectedPortal = portal;
      _autoValidate = false;
      _passwordController.clear();
    });
  }

  Future<void> _login() async {
    setState(() => _autoValidate = true);

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      if (_selectedPortal == UserRole.admin) {
        await ref
            .read(authControllerProvider.notifier)
            .signInAsAdmin(_passwordController.text);
      } else {
        await ref.read(authControllerProvider.notifier).signIn(
              _emailController.text.trim(),
              _passwordController.text,
              expectedRole: _selectedPortal,
            );
      }
    }
  }

  Future<void> _loginWithGoogle() async {
    FocusScope.of(context).unfocus();
    await ref.read(authControllerProvider.notifier).signInWithGoogle();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;
    final isAdminPortal = _selectedPortal == UserRole.admin;
    final isTeacherPortal = _selectedPortal == UserRole.teacher;

    ref.listen<AsyncValue<void>>(authControllerProvider, (_, state) {
      state.whenOrNull(
        error: (error, stackTrace) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(FirebaseErrorHandler.getMessage(error)),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        },
      );
    });

    return Scaffold(
      backgroundColor: context.appRootBg,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [context.appRootBg, context.appSurfaceAlt],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(context).width < 420 ? 12.0 : 20.0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.maxFormWidth,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: context.appBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: EdgeInsets.all(
                  MediaQuery.sizeOf(context).width < 420 ? 20.0 : 32.0,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autoValidate
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // App Logo + Name
                      const Center(child: AppLogoWidget(size: 48)),
                      const SizedBox(height: 24),
                      Text(
                        'Welcome back!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: context.appTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isAdminPortal
                            ? 'Enter the administrator secret password to continue'
                            : (isTeacherPortal
                                  ? 'Sign in with your approved teacher account'
                                  : 'Sign in to continue your placement preparation'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: context.appTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Minimal Portal Selector (Student / Teacher / Admin)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: context.appSurfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.appBorder),
                        ),
                        child: Row(
                          children: [
                            _PortalTabButton(
                              label: 'Student',
                              selected: _selectedPortal == UserRole.student,
                              onTap: isLoading
                                  ? null
                                  : () => _switchPortal(UserRole.student),
                            ),
                            _PortalTabButton(
                              label: 'Teacher',
                              selected: _selectedPortal == UserRole.teacher,
                              onTap: isLoading
                                  ? null
                                  : () => _switchPortal(UserRole.teacher),
                            ),
                            _PortalTabButton(
                              label: 'Admin',
                              selected: _selectedPortal == UserRole.admin,
                              onTap: isLoading
                                  ? null
                                  : () => _switchPortal(UserRole.admin),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Email Field (Student & Teacher only; Admin is password-only)
                      if (!isAdminPortal) ...[
                        TextFormField(
                          controller: _emailController,
                          style: TextStyle(color: context.appTextPrimary),
                          decoration: InputDecoration(
                            labelText: 'Email Address',
                            labelStyle: TextStyle(color: context.appTextMuted),
                            prefixIcon: const Icon(
                              Icons.mail_outline,
                              color: AppColors.primary,
                            ),
                            filled: true,
                            fillColor: context.appSurfaceAlt,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: context.appBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: context.appBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: AuthValidators.validateEmail,
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Password Field
                      TextFormField(
                        controller: _passwordController,
                        style: TextStyle(color: context.appTextPrimary),
                        decoration: InputDecoration(
                          labelText: isAdminPortal
                              ? 'Admin Secret Password'
                              : 'Password',
                          labelStyle: TextStyle(color: context.appTextMuted),
                          prefixIcon: Icon(
                            isAdminPortal
                                ? Icons.admin_panel_settings_outlined
                                : Icons.lock_outline,
                            color: AppColors.primary,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: context.appTextMuted,
                            ),
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                            },
                          ),
                          filled: true,
                          fillColor: context.appSurfaceAlt,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: context.appBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: context.appBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isLoading) _login();
                        },
                        validator: isAdminPortal
                            ? (v) => (v == null || v.isEmpty)
                                  ? 'Please enter the admin password'
                                  : null
                            : AuthValidators.validateLoginPassword,
                        enabled: !isLoading,
                      ),
                      const SizedBox(height: 8),

                      // Forgot Password Link (Student & Teacher only)
                      if (!isAdminPortal)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isLoading
                                ? null
                                : () {
                                    final typedEmail = _emailController.text
                                        .trim();
                                    final uri = Uri(
                                      path: '/forgot-password',
                                      queryParameters: typedEmail.isNotEmpty
                                          ? {'email': typedEmail}
                                          : null,
                                    );
                                    context.go(uri.toString());
                                  },
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Full-width LOGIN button with arrow icon
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          onPressed: isLoading ? null : _login,
                          child: isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isAdminPortal
                                          ? 'ADMIN LOGIN'
                                          : (isTeacherPortal
                                                ? 'TEACHER LOGIN'
                                                : 'LOGIN'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward, size: 18),
                                  ],
                                ),
                        ),
                      ),

                      if (_selectedPortal == UserRole.student) ...[
                        const SizedBox(height: 16),

                        // Google Sign-In Button (Student)
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: context.appSurfaceAlt,
                              foregroundColor: context.appTextPrimary,
                              side: BorderSide(color: context.appBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: isLoading ? null : _loginWithGoogle,
                            icon: const Icon(
                              Icons.g_mobiledata,
                              size: 28,
                              color: Colors.redAccent,
                            ),
                            label: Text(
                              'Sign in with Google',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: context.appTextPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],

                      if (!isAdminPortal) ...[
                        const SizedBox(height: 24),

                        // Registration Link (Student or Teacher only — never Admin)
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              isTeacherPortal
                                  ? 'New teacher? '
                                  : 'New student? ',
                              style: TextStyle(
                                color: context.appTextSecondary,
                                fontSize: 14,
                              ),
                            ),
                            GestureDetector(
                              onTap: isLoading
                                  ? null
                                  : () => context.go(
                                      isTeacherPortal
                                          ? '/teacher/register'
                                          : '/signup',
                                    ),
                              child: Text(
                                isTeacherPortal
                                    ? 'Register as Teacher'
                                    : 'Create account',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PortalTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _PortalTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? Colors.white : context.appTextSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
