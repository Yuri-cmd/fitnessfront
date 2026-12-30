import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fit_tracker_app/features/auth/presentation/controllers/auth_controller.dart';

void showChangePasswordDialog(BuildContext context) {
  final currentCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  final obscureCurrent = ValueNotifier(true);
  final obscureNew = ValueNotifier(true);
  final obscureConfirm = ValueNotifier(true);
  final errorMsg = ValueNotifier<String?>(null);
  final isLoading = ValueNotifier(false);

  Get.dialog(
    StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: const Text('Cambiar contraseña'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: obscureCurrent,
                builder: (_, hide, __) => TextField(
                  controller: currentCtrl,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: 'Contraseña actual',
                    suffixIcon: IconButton(
                      icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => obscureCurrent.value = !hide,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<bool>(
                valueListenable: obscureNew,
                builder: (_, hide, __) => TextField(
                  controller: newCtrl,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: 'Nueva contraseña',
                    helperText: 'Mínimo 8 caracteres',
                    suffixIcon: IconButton(
                      icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => obscureNew.value = !hide,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<bool>(
                valueListenable: obscureConfirm,
                builder: (_, hide, __) => TextField(
                  controller: confirmCtrl,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: 'Confirmar nueva contraseña',
                    suffixIcon: IconButton(
                      icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => obscureConfirm.value = !hide,
                    ),
                  ),
                ),
              ),
              ValueListenableBuilder<String?>(
                valueListenable: errorMsg,
                builder: (_, msg, __) => msg != null
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(msg,
                            style: const TextStyle(
                                color: Colors.red, fontSize: 12)),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancelar'),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: isLoading,
            builder: (_, loading, __) => ElevatedButton(
              onPressed: loading
                  ? null
                  : () async {
                      errorMsg.value = null;
                      if (currentCtrl.text.isEmpty ||
                          newCtrl.text.isEmpty ||
                          confirmCtrl.text.isEmpty) {
                        errorMsg.value = 'Completa todos los campos.';
                        return;
                      }
                      if (newCtrl.text.length < 8) {
                        errorMsg.value =
                            'La nueva contraseña debe tener al menos 8 caracteres.';
                        return;
                      }
                      if (newCtrl.text != confirmCtrl.text) {
                        errorMsg.value = 'Las contraseñas no coinciden.';
                        return;
                      }
                      isLoading.value = true;
                      final error =
                          await Get.find<AuthController>().changePassword(
                        currentPassword: currentCtrl.text,
                        newPassword: newCtrl.text,
                      );
                      isLoading.value = false;
                      if (error != null) {
                        errorMsg.value = error;
                      } else {
                        Get.back();
                        Get.snackbar(
                          '¡Listo!',
                          'Contraseña actualizada correctamente.',
                          snackPosition: SnackPosition.BOTTOM,
                          margin: const EdgeInsets.all(16),
                          borderRadius: 12,
                        );
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Guardar'),
            ),
          ),
        ],
      ),
    ),
  );
}

void showDeleteAccountDialog(BuildContext context) {
  final confirmController = TextEditingController();
  final confirmed = false.obs;

  Get.dialog(
    barrierDismissible: false,
    AlertDialog(
      title: const Text('Eliminar cuenta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Esta acción es irreversible. Escribe «Eliminar» para confirmar:',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmController,
            decoration: const InputDecoration(
              hintText: 'Eliminar',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => confirmed.value = v.trim().toLowerCase() == 'eliminar',
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            confirmController.dispose();
            Get.back();
          },
          child: const Text('Cancelar'),
        ),
        Obx(() => ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: confirmed.value
                  ? () async {
                      confirmController.dispose();
                      Get.back();
                      final ok = await Get.find<AuthController>().deleteAccount();
                      if (!ok) {
                        Get.snackbar(
                          'Error',
                          'No se pudo eliminar la cuenta. Intenta de nuevo.',
                          snackPosition: SnackPosition.BOTTOM,
                          margin: const EdgeInsets.all(16),
                          borderRadius: 12,
                        );
                      }
                    }
                  : null,
              child: const Text('Eliminar',
                  style: TextStyle(color: Colors.white)),
            )),
      ],
    ),
  );
}
