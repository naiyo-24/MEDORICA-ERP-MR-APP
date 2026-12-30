import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import '../../../theme/app_theme.dart';
import '../../models/doctor.dart';
import '../../provider/doctor_provider.dart';
import '../../services/api_url.dart';

class AddEditDoctorScreen extends ConsumerStatefulWidget {
  final Doctor? doctor;

  const AddEditDoctorScreen({super.key, this.doctor});

  @override
  ConsumerState<AddEditDoctorScreen> createState() =>
      _AddEditDoctorScreenState();
}

class _AddEditDoctorScreenState extends ConsumerState<AddEditDoctorScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _specializationController;
  // Optional fields
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _birthdayController;
  late TextEditingController _photoController;
  late TextEditingController _experienceController;
  late TextEditingController _qualificationController;
  late TextEditingController _descriptionController;
  late TextEditingController _chamberNameController;
  late TextEditingController _chamberAddressController;
  late TextEditingController _chamberPhoneController;

  final _formKey = GlobalKey<FormState>();
  final _chamberPhoneKey = GlobalKey<FormFieldState<String>>();
  List<DoctorChamber> _chambers = [];
  bool _loading = false;
  XFile? _selectedPhoto;
  DateTime? _selectedBirthday;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final doctor = widget.doctor;
    _nameController = TextEditingController(text: doctor?.name ?? '');
    _phoneController = TextEditingController(text: doctor?.phoneNumber ?? '');
    _specializationController = TextEditingController(
      text: doctor?.specialization ?? '',
    );
    // Optional fields
    _emailController = TextEditingController(text: doctor?.email ?? '');
    _addressController = TextEditingController(text: doctor?.address ?? '');
    _selectedBirthday = doctor?.birthday;
    _birthdayController = TextEditingController(
      text: doctor?.birthday != null ? _formatDate(doctor!.birthday!) : '',
    );
    _photoController = TextEditingController(text: doctor?.photo ?? '');
    _experienceController = TextEditingController(
      text: doctor?.experience ?? '',
    );
    _qualificationController = TextEditingController(
      text: doctor?.qualification ?? '',
    );
    _descriptionController = TextEditingController(
      text: doctor?.description ?? '',
    );
    _chamberNameController = TextEditingController();
    _chamberAddressController = TextEditingController();
    _chamberPhoneController = TextEditingController();
    _chambers = doctor?.chambers ?? [];
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedPhoto = pickedFile;
          _photoController.text = pickedFile.path;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: ${e.toString()}')),
      );
    }
  }

  void _showPhotoSourceOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Photo Source',
                  style: AppTypography.h3.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 20),

                ListTile(
                  leading: const Icon(Iconsax.camera, color: AppColors.primary),
                  title: const Text('Take Photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickPhoto(ImageSource.camera);
                  },
                ),

                ListTile(
                  leading: const Icon(
                    Iconsax.gallery,
                    color: AppColors.primary,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickPhoto(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _birthdayController.dispose();
    _photoController.dispose();
    _specializationController.dispose();
    _experienceController.dispose();
    _qualificationController.dispose();
    _descriptionController.dispose();
    _chamberNameController.dispose();
    _chamberAddressController.dispose();
    _chamberPhoneController.dispose();
    super.dispose();
  }

  void _addChamber() {
    if (!_chamberPhoneKey.currentState!.validate()) {
      return;
    }
    if (_chamberNameController.text.isEmpty ||
        _chamberAddressController.text.isEmpty ||
        _chamberPhoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all chamber details')),
      );
      return;
    }

    setState(() {
      _chambers.add(
        DoctorChamber(
          id: DateTime.now().toString(),
          name: _chamberNameController.text,
          address: _chamberAddressController.text,
          phoneNumber: _chamberPhoneController.text,
        ),
      );
      _chamberNameController.clear();
      _chamberAddressController.clear();
      _chamberPhoneController.clear();
    });
  }

  void _removeChamber(int index) {
    setState(() => _chambers.removeAt(index));
  }

  Future<void> _selectBirthday() async {
    final DateTime now = DateTime.now();
    final DateTime initialDate =
        _selectedBirthday ?? DateTime(now.year - 30, now.month, now.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (picked == null) {
      return;
    }

    setState(() {
      _selectedBirthday = picked;
      _birthdayController.text = _formatDate(picked);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all mandatory fields')),
      );
      return;
    }

    setState(() => _loading = true);

    final doctor = Doctor(
      id: widget.doctor?.id ?? '',
      dbId: widget.doctor?.dbId,
      mrId: widget.doctor?.mrId,
      birthday: _selectedBirthday,
      name: _nameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      // Only send local file path if a new photo is selected, else send empty string
      photo: (_selectedPhoto != null && _selectedPhoto!.path.isNotEmpty)
          ? _selectedPhoto!.path
          : '',
      specialization: _specializationController.text.trim(),
      experience: _experienceController.text.trim(),
      qualification: _qualificationController.text.trim(),
      description: _descriptionController.text.trim(),
      chambers: _chambers,
    );

    if (widget.doctor == null) {
      await ref.read(doctorProvider.notifier).addDoctor(doctor);
    } else {
      await ref.read(doctorProvider.notifier).updateDoctor(doctor);
    }

    if (!mounted) return;

    final String? error = ref.read(doctorProvider).error;
    if (error != null) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _loading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.doctor == null
              ? 'Doctor added successfully'
              : 'Doctor updated successfully',
        ),
      ),
    );
    context.go('/mr/doctor');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEditing = widget.doctor != null;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF3A3A3A)
          : AppColors.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Iconsax.arrow_circle_left, color: colorScheme.onSurface),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Edit Doctor' : 'Add Doctor',
              style: AppTypography.h3.copyWith(color: colorScheme.onSurface),
            ),
            Text(
              isEditing ? 'Update doctor details' : 'Add new doctor details',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.quaternary,
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Doctor Name (mandatory)
                _buildTextFormField(
                  controller: _nameController,
                  label: 'Doctor Name',
                  icon: Iconsax.user,
                  validator: (v) =>
                      (v == null ||
                          v.trim().length < 2 ||
                          !RegExp(r"^[a-zA-Z\s.'-]+$").hasMatch(v.trim()))
                      ? 'Enter a valid doctor name'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
            
                // Phone Number (mandatory)
                _buildTextFormField(
                  controller: _phoneController,
                  label: 'Phone Number',
                  icon: Iconsax.call,
                  keyboardType: TextInputType.phone,
                  validator: (v) =>
                      (v == null || !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                      ? 'Enter a valid 10-digit phone number'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
            
                // Specialization (mandatory)
                _buildTextFormField(
                  controller: _specializationController,
                  label: 'Specialization',
                  icon: Iconsax.medal_star,
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter a valid specialization'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
            
                // Optional fields
                _buildTextFormField(
                  controller: _emailController,
                  label: 'Email',
                  icon: Iconsax.sms,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) =>
                      (v != null &&
                          v.trim().isNotEmpty &&
                          !RegExp(
                            r'^[\w.+-]+@[\w-]+\.[\w.-]+$',
                          ).hasMatch(v.trim()))
                      ? 'Enter a valid email address'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
            
                _buildTextFormField(
                  controller: _addressController,
                  label: 'Address',
                  icon: Iconsax.location,
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.md),
            
                TextFormField(
                  controller: _birthdayController,
                  readOnly: true,
                  onTap: _selectBirthday,
                  style: AppTypography.bodyLarge,
                  decoration: InputDecoration(
                    labelText: 'Birthday',
                    labelStyle: AppTypography.body.copyWith(
                      color: AppColors.quaternary,
                    ),
                    prefixIcon: const Icon(
                      Iconsax.calendar,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _selectedBirthday != null
                        ? IconButton(
                            onPressed: () {
                              setState(() {
                                _selectedBirthday = null;
                                _birthdayController.clear();
                              });
                            },
                            icon: const Icon(
                              Icons.close,
                              color: AppColors.quaternary,
                            ),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppBorderRadius.lg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppBorderRadius.lg),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppBorderRadius.lg),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
            
                _buildPhotoPickerField(),
                const SizedBox(height: AppSpacing.md),
            
                _buildTextFormField(
                  controller: _experienceController,
                  label: 'Experience (e.g., 15 years)',
                  icon: Iconsax.briefcase,
                ),
                const SizedBox(height: AppSpacing.md),
            
                _buildTextFormField(
                  controller: _qualificationController,
                  label: 'Qualification',
                  icon: Iconsax.book,
                  maxLines: 2,
                ),
                const SizedBox(height: AppSpacing.md),
            
                _buildTextFormField(
                  controller: _descriptionController,
                  label: 'Description',
                  icon: Iconsax.document,
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.lg),
            
                // Chambers Section
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppBorderRadius.lg),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.shadowColor,
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chambers',
                        style: AppTypography.bodyLarge.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
            
                      // Chamber Name
                      _buildTextFormField(
                        controller: _chamberNameController,
                        label: 'Chamber Name',
                        icon: Iconsax.hospital,
                      ),
                      const SizedBox(height: AppSpacing.md),
            
                      // Chamber Address
                      _buildTextFormField(
                        controller: _chamberAddressController,
                        label: 'Chamber Address',
                        icon: Iconsax.location,
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppSpacing.md),
            
                      // Chamber Phone
                      _buildTextFormField(
                        controller: _chamberPhoneController,
                        key: _chamberPhoneKey,
                        label: 'Chamber Phone',
                        icon: Iconsax.call,
                        keyboardType: TextInputType.phone,
                        validator: (v) =>
                            (v != null &&
                                v.trim().isNotEmpty &&
                                !RegExp(r'^\d{10}$').hasMatch(v.trim()))
                            ? 'Enter a valid 10-digit phone number'
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
            
                      // Add Chamber Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: AppButtonStyles.secondaryButton(height: 48)
                              .copyWith(
                                backgroundColor: WidgetStatePropertyAll(
                                  colorScheme.surface,
                                ),
                              ),
                          onPressed: _addChamber,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add, color: colorScheme.onSurface),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                'Add Chamber',
                                style: AppTypography.buttonMedium.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
            
                      if (_chambers.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Added Chambers (${_chambers.length})',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.quaternary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _chambers.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final chamber = _chambers[index];
                            return Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                borderRadius: BorderRadius.circular(
                                  AppBorderRadius.md,
                                ),
                                border: Border.all(color: AppColors.surface300),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          chamber.name,
                                          style: AppTypography.bodySmall.copyWith(
                                            color: colorScheme.onSurface,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          chamber.address,
                                          style: AppTypography.caption.copyWith(
                                            color: colorScheme.onSurface,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Iconsax.trash,
                                      color: AppColors.error,
                                      size: 18,
                                    ),
                                    onPressed: () => _removeChamber(index),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
            
                // Submit Button
                SizedBox(
                  width: double.infinity,
                  child: _loading
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          style: AppButtonStyles.primaryButton(height: 56),
                          onPressed: _submit,
                          child: Text(
                            isEditing ? 'Update Doctor' : 'Add Doctor',
                            style: AppTypography.buttonLarge.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
    Key? key,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: AppTypography.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTypography.body.copyWith(color: AppColors.quaternary),
        prefixIcon: Icon(icon, color: AppColors.primary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.lg),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.lg),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.lg),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      validator: validator,
    );
  }

  Widget _buildPhotoPickerField() {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Doctor Photo',
          style: AppTypography.body.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(AppBorderRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              // Photo Preview
              if (_selectedPhoto != null)
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppBorderRadius.lg - 1),
                      topRight: Radius.circular(AppBorderRadius.lg - 1),
                    ),
                    color: colorScheme.surface,
                  ),
                  child: Image.file(
                    File(_selectedPhoto!.path),
                    fit: BoxFit.cover,
                  ),
                )
              else if (_photoController.text.isNotEmpty &&
                  !_photoController.text.startsWith('/'))
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppBorderRadius.lg - 1),
                      topRight: Radius.circular(AppBorderRadius.lg - 1),
                    ),
                    color: AppColors.surface,
                  ),
                  child: Image.network(
                    ApiUrl.getFullUrl(_photoController.text),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppColors.primaryLight,
                        child: const Icon(
                          Iconsax.image,
                          size: 48,
                          color: AppColors.primary,
                        ),
                      );
                    },
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppBorderRadius.lg - 1),
                      topRight: Radius.circular(AppBorderRadius.lg - 1),
                    ),
                    color: AppColors.surface,
                  ),
                  child: const Icon(
                    Iconsax.image,
                    size: 48,
                    color: AppColors.quaternary,
                  ),
                ),
              // Pick Button
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: ListTile(
                  onTap: _showPhotoSourceOptions,
                  horizontalTitleGap: AppSpacing.md,
                  leading: const Icon(
                    Iconsax.gallery,
                    color: AppColors.primary,
                  ),
                  title: Text(
                    _selectedPhoto != null ? 'Change Photo' : 'Upload Photo',
                    style: AppTypography.body.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: const Icon(
                    Iconsax.arrow_right,
                    color: AppColors.quaternary,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime value) {
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}
