import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:fit_tracker_app/core/theme/app_colors.dart';
import 'package:fit_tracker_app/core/widgets/app_card.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const _email = 'contacto@mdcm-solutions.com';

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Soporte')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Hero
          Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.1),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '¿En qué podemos ayudarte?',
            textAlign: TextAlign.center,
            style: styles.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Estamos aquí para resolver cualquier duda o problema.',
            textAlign: TextAlign.center,
            style: styles.bodyMedium,
          ),
          const SizedBox(height: 32),

          // FAQ
          const _SectionHeader(title: 'Preguntas frecuentes'),
          const SizedBox(height: 12),
          const _FaqTile(
            question: '¿Cómo recupero mi contraseña?',
            answer:
                'En la pantalla de ingreso toca «¿Olvidaste tu contraseña?» y escribe tu correo. Te enviamos un código de 6 dígitos para crear una nueva. Si no llega, mira en spam o escríbenos.',
          ),
          const _FaqTile(
            question: '¿Cómo creo una rutina?',
            answer:
                'Ve a Entrenar, toca el botón + y elige los ejercicios que deseas incluir junto con sus series y repeticiones.',
          ),
          const _FaqTile(
            question: '¿Cómo registro mi peso corporal?',
            answer:
                'Ve a Progreso → Peso y toca el botón +. Se guardará con la fecha actual.',
          ),
          const _FaqTile(
            question: '¿Cómo funciona el registro de agua?',
            answer:
                'En Inicio, toca «Agregar vaso» en la tarjeta «Agua de hoy». Puedes cambiar tu meta diaria en Perfil → Notificaciones.',
          ),
          const _FaqTile(
            question: '¿Cómo preparo los platos de mi dieta?',
            answer:
                'Ve a Nutrición → Mi dieta y toca un plato para ver sus ingredientes y los pasos. Elige para cuántas personas cocinas y las cantidades se ajustan solas.',
          ),
          const _FaqTile(
            question: '¿Cómo funciona la racha?',
            answer:
                'Suma un día cada vez que entrenas y los días de descanso no la rompen. Si te saltas un entrenamiento, puedes recuperarlo en un día de descanso antes del siguiente; si no, vuelve a cero. Elige tus días en Perfil → Notificaciones; si no eliges ninguno, aguanta hasta 2 días seguidos sin entrenar.',
          ),
          const _FaqTile(
            question: '¿Qué son los logros?',
            answer:
                'Los logros se otorgan automáticamente al cumplir metas como completar tu primera rutina, mantener una racha de entrenamiento, alcanzar tu meta diaria de agua o levantar 10\u00A0000\u00A0kg en un entrenamiento (el peso por las repeticiones de todas tus series). En Perfil → Logros ves los que te faltan y cuánto llevas.',
          ),
          const _FaqTile(
            question: '¿Puedo usar la app sin conexión?',
            answer:
                'Power Stack requiere conexión a internet para sincronizar tus datos con el servidor. Sin conexión no podrás guardar entrenamientos.',
          ),
          const _FaqTile(
            question: '¿Cómo elimino mi cuenta?',
            answer:
                'En Perfil → Eliminar cuenta. Se borran tu cuenta y todos tus datos, y no se puede deshacer. Si no puedes entrar, escríbenos y lo hacemos por ti en un plazo de 5 días hábiles.',
          ),
          const SizedBox(height: 32),

          // Contacto
          const _SectionHeader(title: 'Contacto directo'),
          const SizedBox(height: 12),
          _ContactCard(
            icon: Icons.email_outlined,
            label: 'Correo electrónico',
            value: _email,
            onTap: () {
              Clipboard.setData(const ClipboardData(text: _email));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Correo copiado al portapapeles'),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.all(16),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _ContactCard(
            icon: Icons.schedule_outlined,
            label: 'Tiempo de respuesta',
            value: 'Menos de 24 horas hábiles',
            onTap: null,
          ),
          const SizedBox(height: 32),

          // Versión
          Center(
            child: FutureBuilder(
              future: PackageInfo.fromPlatform(),
              builder: (_, info) => Text(
                info.hasData ? 'Power Stack ${info.data!.version}' : 'Power Stack',
                style: styles.bodySmall,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.titleMedium);
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;
  const _FaqTile({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Icon(Icons.help_outline, color: AppColors.brandText(context), size: 20),
          title: Text(question, style: styles.titleSmall),
          children: [Text(answer, style: styles.bodyMedium?.copyWith(height: 1.5))],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _ContactCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.brandText(context), size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: styles.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: styles.titleSmall),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.copy, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}
