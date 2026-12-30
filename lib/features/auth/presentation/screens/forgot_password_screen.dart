import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_icon_badge.dart';
import 'package:fit_tracker_app/core/widgets/neon_button.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';
import 'support_screen.dart';

/// Paso 1 de recuperar la contraseña: a qué correo enviamos el código.
class ForgotPasswordScreen extends StatefulWidget {
  /// Lo que la persona ya había escrito al intentar entrar.
  final String email;

  const ForgotPasswordScreen({super.key, this.email = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final error = await Get.find<AuthController>().sendPasswordCode(email);
    if (!mounted) return;
    if (error != null) return _showMessage(context, error, isError: true);
    Get.to(() => ResetPasswordScreen(email: email));
  }

  @override
  Widget build(BuildContext context) {
    return _RecoveryPage(
      formKey: _formKey,
      icon: Icons.lock_reset_rounded,
      title: '¿Olvidaste tu contraseña?',
      text: const TextSpan(
          text: 'Escribe el correo de tu cuenta y te enviamos un código para crear una nueva.'),
      children: [
        const _Label('Correo electrónico'),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autocorrect: false,
          autofillHints: const [AutofillHints.email],
          onFieldSubmitted: (_) => _send(),
          decoration: _decoration('ejemplo@correo.com', Icons.alternate_email_rounded),
          validator: (v) => GetUtils.isEmail(v?.trim() ?? '') ? null : 'Escribe un correo válido',
        ),
        const SizedBox(height: 28),
        Obx(() => NeonButton(
              label: 'Enviar código',
              onTap: _send,
              isLoading: Get.find<AuthController>().isLoading.value,
            )),
      ],
    );
  }
}

/// Paso 2: el código que llegó por correo y la contraseña nueva.
class ResetPasswordScreen extends StatefulWidget {
  final String email;

  /// Cuánto hay que esperar para pedir otro código.
  final Duration resendAfter;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    this.resendAfter = const Duration(seconds: 60),
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscure = true;

  // Con la hora y no con un contador: sigue bien aunque salga a leer el correo.
  late DateTime _resendAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _waitToResend();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _waitToResend() {
    _resendAt = DateTime.now().add(widget.resendAfter);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft == 0) timer.cancel();
      setState(() {});
    });
  }

  int get _secondsLeft {
    final left = _resendAt.difference(DateTime.now()).inMilliseconds;
    return left <= 0 ? 0 : (left / 1000).ceil();
  }

  Future<void> _resend() async {
    final error = await Get.find<AuthController>().sendPasswordCode(widget.email);
    if (!mounted) return;
    if (error != null) return _showMessage(context, error, isError: true);
    _code.clear();
    setState(_waitToResend);
    _showMessage(context, 'Te enviamos otro código. El anterior ya no sirve.');
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final error = await Get.find<AuthController>().resetPassword(
      email: widget.email,
      code: _code.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (error != null) return _showMessage(context, error, isError: true);
    _showMessage(context, 'Listo, tu nueva contraseña quedó guardada.');
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = Get.find<AuthController>();
    final seconds = _secondsLeft;
    final codeStyle = theme.textTheme.headlineLarge?.copyWith(letterSpacing: 10);

    return _RecoveryPage(
      formKey: _formKey,
      icon: Icons.mark_email_unread_outlined,
      title: 'Revisa tu correo',
      text: TextSpan(children: [
        const TextSpan(text: 'Si hay una cuenta con '),
        TextSpan(
          text: widget.email,
          style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
        ),
        const TextSpan(text: ', te enviamos un código de 6 dígitos. Vence en 15 minutos.'),
      ]),
      children: [
        const _Label('Código'),
        TextFormField(
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          textAlign: TextAlign.center,
          style: codeStyle,
          decoration: InputDecoration(
            hintText: '000000',
            hintStyle: codeStyle?.copyWith(
                fontWeight: FontWeight.w400,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.25)),
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onChanged: (v) {
            if (v.length == 6) _passwordFocus.requestFocus();
          },
          validator: (v) => v?.length == 6 ? null : 'Escribe los 6 dígitos del código',
        ),
        const SizedBox(height: 20),
        const _Label('Nueva contraseña'),
        TextFormField(
          controller: _password,
          focusNode: _passwordFocus,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onFieldSubmitted: (_) => _save(),
          decoration: _decoration('Mínimo 8 caracteres', Icons.lock_outline_rounded).copyWith(
            suffixIcon: IconButton(
              tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
              icon: Icon(
                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
          validator: (v) => (v?.length ?? 0) >= 8 ? null : 'Usa al menos 8 caracteres',
        ),
        const SizedBox(height: 28),
        Obx(() => NeonButton(
              label: 'Guardar y entrar',
              onTap: _save,
              isLoading: auth.isLoading.value,
            )),
        const SizedBox(height: 24),
        Text(
          '¿No te llegó? Mira en spam y revisa que el correo esté bien escrito.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        Obx(() => TextButton(
              onPressed: auth.isLoading.value || seconds > 0 ? null : _resend,
              child: Text(seconds > 0
                  ? 'Pedir otro código en ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
                  : 'Pedir otro código'),
            )),
        TextButton(
          onPressed: () => Get.to(() => const SupportScreen()),
          child: const Text('Escribir a Soporte'),
        ),
      ],
    );
  }
}

/// Lo que comparten los dos pasos: encabezado, explicación y formulario.
class _RecoveryPage extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final IconData icon;
  final String title;
  final TextSpan text;
  final List<Widget> children;

  const _RecoveryPage({
    required this.formKey,
    required this.icon,
    required this.title,
    required this.text,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Volver',
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => Get.back(),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Center(child: AppIconBadge(icon: icon, size: 96)),
                  const SizedBox(height: 24),
                  Text(title, textAlign: TextAlign.center, style: styles.headlineMedium),
                  const SizedBox(height: 8),
                  Text.rich(text, textAlign: TextAlign.center, style: styles.bodyMedium?.copyWith(height: 1.5)),
                  const SizedBox(height: 28),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}

InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );

void _showMessage(BuildContext context, String text, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: isError ? AppColors.error.withValues(alpha: 0.9) : null,
      margin: const EdgeInsets.all(16),
    ));
}
