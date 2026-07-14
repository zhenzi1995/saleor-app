import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/address.dart';
import '../models/dial_code.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/address_input.dart';
import '../utils/app_messenger.dart';
import '../utils/auth_redirect.dart';
import '../widgets/common_widgets.dart';

class AddressEditorScreen extends ConsumerStatefulWidget {
  const AddressEditorScreen({super.key, this.address});

  final UserAddress? address;

  @override
  ConsumerState<AddressEditorScreen> createState() =>
      _AddressEditorScreenState();
}

class _AddressEditorScreenState extends ConsumerState<AddressEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _areaController;
  late final TextEditingController _postalController;
  late final TextEditingController _phoneController;
  late DialCode _selectedDial;
  bool _saving = false;
  bool _dialSynced = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _firstNameController = TextEditingController(text: address?.firstName ?? '');
    _lastNameController = TextEditingController(text: address?.lastName ?? '');
    _streetController =
        TextEditingController(text: address?.streetAddress1 ?? '');
    _cityController = TextEditingController(text: address?.city ?? '');
    _areaController = TextEditingController(text: address?.countryArea ?? '');
    _postalController = TextEditingController(text: address?.postalCode ?? '');

    final parsed = DialCode.parsePhone(address?.phone);
    _selectedDial = parsed ?? DialCode.defaults.first;
    _phoneController = TextEditingController(
      text: parsed != null
          ? DialCode.localNumber(address?.phone, parsed)
          : (address?.phone ?? ''),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dialSynced || widget.address != null) return;
    _dialSynced = true;

    final marketCode =
        _marketCountryCode(ref.read(currentMarketProvider).countryCode);
    final marketDial = DialCode.forCountry(marketCode);
    if (_selectedDial.countryCode != marketDial.countryCode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _selectedDial = marketDial);
      });
    }
  }

  static String _marketCountryCode(String code) => switch (code) {
        'EU' => 'DE',
        _ => code,
      };

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _areaController.dispose();
    _postalController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _input() {
    final city = _cityController.text.trim();
    final countryArea = _areaController.text.trim();
    final street = normalizeStreetAddress(
      _streetController.text.trim(),
      city: city,
      countryArea: countryArea,
    );
    final phone = _selectedDial.formatPhone(_phoneController.text.trim());
    return {
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'streetAddress1': street,
      'city': city,
      'countryArea': countryArea,
      'postalCode': _postalController.text.trim(),
      'phone': phone,
      'country': widget.address?.countryCode ?? _selectedDial.countryCode,
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final strings = ref.read(stringsProvider);
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await ref.read(bootstrapProvider.future);
      final auth = ref.read(authServiceProvider);
      auth.applyTokenTo(ref.read(graphQLClientProvider));
      if (!auth.isAuthenticated) {
        if (mounted) {
          await redirectToLoginOnSessionExpired(context, ref);
        }
        return;
      }
      final repo = ref.read(repositoryProvider);
      if (widget.address == null) {
        await repo.createAddress(_input());
      } else {
        await repo.updateAddress(widget.address!.id, _input());
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      if (await redirectToLoginOnSessionExpired(context, ref, error: e)) {
        return;
      }
      setState(
        () => _saveError = localizeGraphQLError(e.toString(), strings),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final isEdit = widget.address != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? strings.editAddress : strings.addAddress)),
      body: NeonPage(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _firstNameController,
                    decoration: InputDecoration(
                      labelText: strings.firstName,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? strings.firstNameRequired : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _lastNameController,
                    decoration: InputDecoration(
                      labelText: strings.lastName,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? strings.lastNameRequired : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _streetController,
                    decoration: InputDecoration(
                      labelText: strings.streetAddress,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? strings.streetRequired : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cityController,
                    decoration: InputDecoration(
                      labelText: strings.city,
                      hintText: strings.cityHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? strings.cityRequired : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _areaController,
                    decoration: InputDecoration(
                      labelText: strings.stateProvince,
                      hintText: strings.stateProvinceHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _postalController,
                    decoration: InputDecoration(
                      labelText: strings.postalCode,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 132,
                        child: DropdownButtonFormField<DialCode>(
                          value: _selectedDial,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: strings.dialCode,
                            border: const OutlineInputBorder(),
                          ),
                          items: DialCode.defaults
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(
                                    item.labelFor(lang),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedDial = value);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _phoneController,
                          decoration: InputDecoration(
                            labelText: strings.phone,
                            hintText: strings.phoneHint,
                            border: const OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? strings.phoneRequired
                              : null,
                        ),
                      ),
                    ],
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _saveError!,
                      style: TextStyle(
                        color: Colors.red.shade300,
                        height: 1.4,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(isEdit ? strings.saveAddress : strings.addAddress),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
