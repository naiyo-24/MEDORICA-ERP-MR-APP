import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import '../../../theme/app_theme.dart';
import '../../models/doctor.dart';
import '../../provider/doctor_provider.dart';
import '../../cards/doctor/doctor_header_card.dart';
import '../../cards/doctor/doctor_experience_card.dart';
import '../../cards/doctor/doctor_specialization_card.dart';
import '../../cards/doctor/doctor_qualification_card.dart';
import '../../cards/doctor/doctor_description_card.dart';
import '../../cards/doctor/doctor_contact_card.dart';
import '../../cards/doctor/doctor_chambers_card.dart';

class DoctorDetailScreen extends ConsumerWidget {
  final String doctorId;

  const DoctorDetailScreen({super.key, required this.doctorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final doctorAsync = ref.watch(doctorDetailProvider(doctorId));

    return doctorAsync == null
        ? Scaffold(
            appBar: AppBar(
              
              backgroundColor: colorScheme.surface,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
  Iconsax.arrow_circle_left,
  color: colorScheme.onSurface,
),
                onPressed: () => context.pop(),
              ),
            ),
            body: const Center(child: Text('Doctor not found')),
          )
        : _buildDoctorDetail(context, ref, doctorAsync);
  }

  Widget _buildDoctorDetail(
    BuildContext context,
    WidgetRef ref,
    Doctor doctor,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
  Iconsax.arrow_circle_left,
  color: colorScheme.onSurface,
),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(Iconsax.edit, color: colorScheme.onSurface,),
            onPressed: () =>
                context.go('/mr/doctor/edit/${doctor.id}', extra: doctor),
          ),
          IconButton(
            icon: const Icon(Iconsax.trash, color: AppColors.error),
            onPressed: () => _showDeleteDialog(context, ref, doctor),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/mr/appointments/schedule?doctorId=${doctor.id}');
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Iconsax.calendar, color: AppColors.white),
        label: Text(
          'Book Appointment',
          style: AppTypography.buttonMedium.copyWith(color: AppColors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Doctor Header Card
              DoctorHeaderCard(doctor: doctor),
              const SizedBox(height: AppSpacing.lg),
          
              // Experience and Specialization Side by Side
              SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: DoctorExperienceCard(experience: doctor.experience),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: DoctorSpecializationCard(
                        specialization: doctor.specialization,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
          
              // Qualification
              DoctorQualificationCard(qualification: doctor.qualification),
              const SizedBox(height: AppSpacing.lg),
          
              // Description
              DoctorDescriptionCard(
                description: doctor.description,
                birthday: doctor.birthday,
              ),
              const SizedBox(height: AppSpacing.lg),
          
              // Contact Information
              DoctorContactCard(
                phoneNumber: doctor.phoneNumber,
                email: doctor.email,
                address: doctor.address,
              ),
              const SizedBox(height: AppSpacing.lg),
          
              // Chambers
              DoctorChambersCard(chambers: doctor.chambers),
              const SizedBox(height: 100), // Bottom padding for FAB
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref, Doctor doctor) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Doctor'),
        content: Text('Are you sure you want to delete ${doctor.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              await ref.read(doctorProvider.notifier).deleteDoctor(doctor.id);
              final String? error = ref.read(doctorProvider).error;
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              if (error != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(error)));
                return;
              }
              context.pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Doctor deleted successfully')),
              );
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.white),
            ),
          ),
        ],
      ),
    );
  }
}
