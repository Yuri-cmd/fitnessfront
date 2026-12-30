import 'package:flutter/material.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidad')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHero(),
          const SizedBox(height: 24),
          _buildIntro(context),
          _buildSection(
            context,
            '1. Información que recopilamos',
            null,
            bullets: [
              'Datos de cuenta: nombre, correo electrónico y contraseña (cifrada).',
              'Datos de salud y fitness: peso, altura, entrenamientos, series, repeticiones y pesos utilizados.',
              'Metas y progreso: objetivos de peso, frecuencia semanal y logros.',
              'Hidratación: registros de consumo de agua diario.',
              'Datos técnicos: tipo de dispositivo y versión del SO, sin identificación adicional.',
            ],
          ),
          _buildSection(
            context,
            '2. Cómo usamos tu información',
            'Utilizamos tus datos exclusivamente para:',
            bullets: [
              'Mostrarte tu progreso, estadísticas y récords personales.',
              'Calcular tu IMC y estado físico.',
              'Sincronizar tus entrenamientos entre dispositivos.',
              'Otorgarte logros y mantener tu racha de entrenamiento.',
              'Mejorar el rendimiento y experiencia de la aplicación.',
            ],
            footer: 'No vendemos ni compartimos tu información con terceros para fines comerciales.',
          ),
          _buildSection(
            context,
            'Nutrición con inteligencia artificial',
            'Si aceptas usar el asistente, enviamos a Google (servicio Gemini) las fotos y textos de tus comidas, tus preguntas, tu objetivo, metas diarias, restricciones alimentarias y registros recientes, solo para generar la respuesta. No enviamos tu nombre ni tu correo. Las fotos se guardan en nuestro servidor hasta que borres la comida o elimines tu cuenta.\n\nControl semanal con fotos (opcional, solo mayores de 18 años): si lo aceptas, enviamos a Google (servicio Gemini) tus fotos de frente, lado y espalda, las del control anterior, tu peso, tu objetivo y tu número de entrenamientos, solo para comparar tu progreso. No enviamos tu nombre ni tu correo. Solo tú puedes verlas en la app y se eliminan de nuestro servidor cuando borras el control o tu cuenta. La foto de la báscula no se guarda.\n\nResumen semanal (opcional): si lo aceptas, enviamos a Google (servicio Gemini) los datos de tu semana (entrenamientos, series por músculo, esfuerzo, peso, calorías, proteína y tu objetivo), solo para escribir el resumen. No enviamos tu nombre, tu correo ni tus fotos.',
          ),
          _buildSection(
            context,
            'Correos',
            'Para enviarte correos, como el código para recuperar tu contraseña o la respuesta a un mensaje de Soporte, usamos un proveedor de correo que recibe tu dirección y el contenido del mensaje. No los usamos para publicidad.',
          ),
          _buildSection(
            context,
            '3. Almacenamiento y seguridad',
            null,
            bullets: [
              'Tus datos se almacenan en servidores seguros con acceso restringido.',
              'Las contraseñas se almacenan con hash bcrypt, nunca en texto plano.',
              'La comunicación entre la app y el servidor usa HTTPS (TLS).',
              'Los tokens de autenticación se invalidan al cerrar sesión.',
            ],
          ),
          _buildSection(
            context,
            '4. Retención de datos',
            'Conservamos tus datos mientras tu cuenta esté activa. Puedes solicitar la eliminación de tu cuenta y todos sus datos escribiéndonos al correo de contacto. Los datos serán eliminados en un plazo máximo de 30 días.',
          ),
          _buildSection(
            context,
            '5. Tus derechos',
            'Tienes derecho a:',
            bullets: [
              'Acceder a todos los datos que tenemos sobre ti.',
              'Rectificar información incorrecta desde el perfil de la app.',
              'Eliminar tu cuenta y toda tu información personal.',
              'Exportar tus datos desde la plataforma web.',
              'Oponerte al procesamiento de tus datos en cualquier momento.',
            ],
          ),
          _buildSection(
            context,
            '6. Permisos de la aplicación',
            'La aplicación puede solicitar:',
            bullets: [
              'Internet: para sincronizar tus datos con el servidor.',
              'Notificaciones: para tus recordatorios de entrenamiento, comidas, agua, peso y control semanal, y tu resumen de la semana (opcional).',
            ],
            footer: 'La cámara y la galería solo se usan cuando eliges una foto de comida o de tu control semanal. No accedemos a tu micrófono, contactos ni ubicación.',
          ),
          _buildSection(
            context,
            '7. Menores de edad',
            'Power Stack está dirigida a personas mayores de 13 años. No recopilamos intencionalmente información de menores de 13 años. Si eres padre o tutor y crees que tu hijo ha proporcionado datos, contáctanos para eliminarlos de inmediato.',
          ),
          _buildSection(
            context,
            '8. Cambios a esta política',
            'Podemos actualizar esta política ocasionalmente. Te notificaremos sobre cambios significativos a través de la app o por correo electrónico.',
          ),
          const SizedBox(height: 8),
          _buildContactBox(context),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            'Power Stack',
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Política de\nPrivacidad',
            style: TextStyle(
              color: AppColors.onPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Tu privacidad es nuestra prioridad.',
            style: TextStyle(color: AppColors.onPrimary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return AppCard(
      child: Text(
        'En Power Stack nos comprometemos a proteger tu privacidad. Esta política explica qué información recopilamos, cómo la usamos y cuáles son tus derechos al usar nuestra aplicación de seguimiento de fitness.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    String? body, {
    List<String>? bullets,
    String? footer,
  }) {
    final styles = Theme.of(context).textTheme;
    final text = styles.bodyMedium?.copyWith(height: 1.6);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: styles.titleMedium)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (body != null) ...[
                    Text(body, style: text),
                    if (bullets != null) const SizedBox(height: 10),
                  ],
                  if (bullets != null)
                    ...bullets.map(
                      (b) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('• ', style: text?.copyWith(color: AppColors.brandText(context))),
                            Expanded(child: Text(b, style: text)),
                          ],
                        ),
                      ),
                    ),
                  if (footer != null) ...[
                    const SizedBox(height: 8),
                    Text(footer, style: styles.titleSmall?.copyWith(height: 1.5)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactBox(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return SizedBox(
      width: double.infinity,
      child: AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.mail_outline, color: AppColors.brandText(context), size: 28),
            const SizedBox(height: 10),
            Text('¿Tienes preguntas?', style: styles.titleMedium),
            const SizedBox(height: 4),
            Text(
              'contacto@mdcm-solutions.com',
              style: styles.titleSmall?.copyWith(color: AppColors.brandText(context)),
            ),
          ],
        ),
      ),
    );
  }
}
