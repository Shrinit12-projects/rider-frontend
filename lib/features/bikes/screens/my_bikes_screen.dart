import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../data/bike.dart';
import '../data/bike_controller.dart';

class MyBikesScreen extends StatefulWidget {
  const MyBikesScreen({super.key});

  @override
  State<MyBikesScreen> createState() => _MyBikesScreenState();
}

class _MyBikesScreenState extends State<MyBikesScreen> {
  late final BikeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<BikeController>();
    _controller.loadBikes();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: Get.back,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                ),
                const Expanded(
                  child: Text(
                    'My Bikes',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openBikeForm(),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Bike'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Obx(() {
                if (_controller.isLoading.value && _controller.bikes.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.lime),
                  );
                }
                if (_controller.bikes.isEmpty) {
                  return RefreshIndicator(
                    color: AppColors.lime,
                    onRefresh: _controller.loadBikes,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        AppEmptyCard(
                          icon: Icons.motorcycle_outlined,
                          title: 'No bikes added yet',
                          message:
                              'Add a bike to keep its details ready for your rides.',
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  color: AppColors.lime,
                  onRefresh: _controller.loadBikes,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: _controller.bikes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _BikeCard(
                      bike: _controller.bikes[index],
                      onView: () =>
                          _showBikeDetails(context, _controller.bikes[index]),
                      onEdit: () =>
                          _openBikeForm(bike: _controller.bikes[index]),
                      onDelete: () =>
                          _confirmDelete(context, _controller.bikes[index]),
                      onSetActive: () => AppFeedback.showMessage(
                        context,
                        'The backend does not provide an endpoint to change the active bike yet.',
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _openBikeForm({Bike? bike}) async {
    final saved = await Get.to<bool>(
      () => BikeFormScreen(bike: bike),
      transition: Transition.rightToLeft,
    );
    if (saved == true) await _controller.loadBikes();
  }

  Future<void> _confirmDelete(BuildContext context, Bike bike) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete bike?'),
        content: Text('Delete ${bike.nickname} from your garage?'),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await _controller.deleteBike(bike.id);
  }

  Future<void> _showBikeDetails(BuildContext context, Bike bike) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: FutureBuilder<Bike?>(
          future: _controller.loadBike(bike.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.lime),
                ),
              );
            }
            final details = snapshot.data;
            if (details == null) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Bike details could not be loaded.'),
                    const SizedBox(height: 16),
                    TextButton(onPressed: Get.back, child: const Text('Close')),
                  ],
                ),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.motorcycle, color: AppColors.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          details.nickname,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: Get.back,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Divider(color: AppColors.outline),
                  _BikeDetailLine(label: 'Bike ID', value: details.id),
                  _BikeDetailLine(label: 'Make', value: details.make),
                  _BikeDetailLine(label: 'Model', value: details.model),
                  _BikeDetailLine(
                    label: 'Model year',
                    value: '${details.modelYear}',
                  ),
                  _BikeDetailLine(
                    label: 'Fuel tank',
                    value: '${details.fuelTankCapacityLiters} L',
                  ),
                  _BikeDetailLine(
                    label: 'Estimated range',
                    value: details.estimatedRangeKm == null
                        ? 'Not set'
                        : '${details.estimatedRangeKm} km',
                  ),
                  _BikeDetailLine(
                    label: 'Registration',
                    value: details.registration?.isNotEmpty == true
                        ? details.registration!
                        : 'Not set',
                  ),
                  _BikeDetailLine(
                    label: 'Status',
                    value: details.isActive ? 'Active' : 'Inactive',
                  ),
                  if (details.createdAt != null)
                    _BikeDetailLine(label: 'Added', value: details.createdAt!),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BikeCard extends StatelessWidget {
  const _BikeCard({
    required this.bike,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    required this.onSetActive,
  });

  final Bike bike;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetActive;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: bike.isActive ? AppColors.lime : AppColors.outline,
        width: bike.isActive ? 1.5 : 1,
      ),
    ),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: bike.isActive
                    ? const Color(0x2235D653)
                    : AppColors.background,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.motorcycle,
                color: bike.isActive ? AppColors.lime : AppColors.muted,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        bike.nickname,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (bike.isActive) const _ActiveBadge(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${bike.make} ${bike.model} · ${bike.modelYear}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${bike.fuelTankCapacityLiters} L  ·  ${bike.estimatedRangeKm == null ? '—' : '${bike.estimatedRangeKm} km'}  ·  ${bike.registration?.isNotEmpty == true ? bike.registration : 'No registration'}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: onEdit,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.background,
              ),
              icon: const Icon(Icons.edit_outlined, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.outline),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: bike.isActive
                  ? const Text(
                      'Selected for upcoming rides',
                      style: TextStyle(
                        color: AppColors.lime,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : TextButton(
                      onPressed: onSetActive,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        alignment: Alignment.centerLeft,
                      ),
                      child: const Text(
                        'Set Active',
                        style: TextStyle(
                          color: AppColors.lime,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
            _BikeSmallButton(label: 'View', onTap: onView),
            IconButton(
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
              tooltip: 'Delete bike',
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.muted,
                size: 18,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0x2235D653),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Text(
      'Active',
      style: TextStyle(
        color: AppColors.lime,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _BikeSmallButton extends StatelessWidget {
  const _BikeSmallButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      backgroundColor: const Color(0xFF252D39),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      minimumSize: const Size(0, 32),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class _BikeDetailLine extends StatelessWidget {
  const _BikeDetailLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class BikeFormScreen extends StatefulWidget {
  const BikeFormScreen({super.key, this.bike});

  final Bike? bike;

  @override
  State<BikeFormScreen> createState() => _BikeFormScreenState();
}

class _BikeFormScreenState extends State<BikeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final BikeController _controller;
  late final TextEditingController _nickname;
  late final TextEditingController _make;
  late final TextEditingController _model;
  late final TextEditingController _year;
  late final TextEditingController _tank;
  late final TextEditingController _range;
  late final TextEditingController _registration;

  bool get _isEditing => widget.bike != null;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<BikeController>();
    final bike = widget.bike;
    _nickname = TextEditingController(text: bike?.nickname ?? '');
    _make = TextEditingController(text: bike?.make ?? '');
    _model = TextEditingController(text: bike?.model ?? '');
    _year = TextEditingController(text: bike?.modelYear.toString() ?? '');
    _tank = TextEditingController(
      text: bike?.fuelTankCapacityLiters.toString() ?? '',
    );
    _range = TextEditingController(
      text: bike?.estimatedRangeKm?.toString() ?? '',
    );
    _registration = TextEditingController(text: bike?.registration ?? '');
  }

  @override
  void dispose() {
    _nickname.dispose();
    _make.dispose();
    _model.dispose();
    _year.dispose();
    _tank.dispose();
    _range.dispose();
    _registration.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                IconButton(
                  onPressed: Get.back,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                ),
                Expanded(
                  child: Text(
                    _isEditing ? 'Edit Bike' : 'Create Bike',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                children: [
                  _BikeTextField(
                    label: 'Nickname',
                    controller: _nickname,
                    hint: 'e.g. Redline',
                    validator: _required,
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: _BikeTextField(
                          label: 'Make',
                          controller: _make,
                          hint: 'e.g. Ducati',
                          validator: _required,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BikeTextField(
                          label: 'Model',
                          controller: _model,
                          hint: 'e.g. Multistrada V4',
                          validator: _required,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: _BikeTextField(
                          label: 'Model Year',
                          controller: _year,
                          hint: 'e.g. 2024',
                          keyboardType: TextInputType.number,
                          validator: _validateBikeYear,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BikeTextField(
                          label: 'Fuel Tank (L)',
                          controller: _tank,
                          hint: 'e.g. 22',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: _validatePositiveNumber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: _BikeTextField(
                          label: 'Est. Range (km)',
                          controller: _range,
                          hint: 'e.g. 360',
                          keyboardType: TextInputType.number,
                          validator: _validateOptionalPositiveInt,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BikeTextField(
                          label: 'Registration',
                          controller: _registration,
                          hint: 'Optional',
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                        ),
                      ),
                    ],
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.outline),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Active Bike',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Use this bike for upcoming rides',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            widget.bike!.isActive
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: widget.bike!.isActive
                                ? AppColors.lime
                                : AppColors.muted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(
                  () => AppPrimaryButton(
                    label: _isEditing ? 'Save Bike Details' : 'Create Bike',
                    loading: _controller.isSaving.value,
                    onPressed: _save,
                  ),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _delete,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    label: const Text(
                      'Delete Bike',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await _controller.saveBike(
      id: widget.bike?.id,
      bike: Bike(
        id: widget.bike?.id ?? '',
        nickname: _nickname.text,
        make: _make.text,
        model: _model.text,
        modelYear: int.parse(_year.text),
        fuelTankCapacityLiters: double.parse(_tank.text),
        estimatedRangeKm: _range.text.trim().isEmpty
            ? null
            : int.parse(_range.text),
        registration: _registration.text,
        isActive: widget.bike?.isActive ?? false,
      ),
    );
    if (saved && mounted) {
      Get.back<bool>(result: true);
      AppFeedback.showToast(
        _isEditing ? 'Bike updated' : 'Bike added',
        _isEditing ? 'Your bike details were saved.' : 'Your bike was added.',
        success: true,
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete bike?'),
        content: Text('Delete ${widget.bike!.nickname} from your garage?'),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await _controller.deleteBike(widget.bike!.id);
    if (deleted && mounted) Get.back(result: true);
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  String? _validateBikeYear(String? value) {
    final year = int.tryParse(value ?? '');
    final latestYear = DateTime.now().year + 1;
    return year == null || year < 1885 || year > latestYear
        ? 'Enter a valid year'
        : null;
  }

  String? _validatePositiveNumber(String? value) {
    final number = double.tryParse(value ?? '');
    return number == null || number <= 0 ? 'Enter a value above 0' : null;
  }

  String? _validateOptionalPositiveInt(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final number = int.tryParse(value);
    return number == null || number <= 0 ? 'Enter a value above 0' : null;
  }
}

class _BikeTextField extends StatelessWidget {
  const _BikeTextField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.validator,
    this.hint,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.words,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final String? hint;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 1, bottom: 6),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
        textInputAction: textInputAction,
        onFieldSubmitted: (_) {
          if (textInputAction == TextInputAction.next) {
            FocusScope.of(context).nextFocus();
          } else {
            FocusScope.of(context).unfocus();
          }
        },
        validator: validator,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF748293), fontSize: 13),
        ),
      ),
    ],
  );
}
