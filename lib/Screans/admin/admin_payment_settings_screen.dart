import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AdminPaymentSettingsScreen extends StatefulWidget {
  const AdminPaymentSettingsScreen({super.key});

  @override
  State<AdminPaymentSettingsScreen> createState() =>
      _AdminPaymentSettingsScreenState();
}

class _AdminPaymentSettingsScreenState
    extends State<AdminPaymentSettingsScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);
  static const Color _dangerColor = Color(0xFFEF5A56);

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _walletNumberController = TextEditingController();
  final TextEditingController _walletOwnerController = TextEditingController();
  final TextEditingController _instaPayHandleController =
      TextEditingController();
  final TextEditingController _instaPayLinkController = TextEditingController();
  final TextEditingController _defaultShippingFeeController =
      TextEditingController(text: '0');
  final TextEditingController _freeShippingThresholdController =
      TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAuthorized = false;
  bool _vodafoneCashEnabled = false;
  bool _instaPayEnabled = false;
  bool _cashOnDeliveryEnabled = true;
  Map<String, double> _governorateShippingFees = {};
  String? _loadError;
  String? _saveError;

  DocumentReference<Map<String, dynamic>> get _settingsDocument =>
      FirebaseFirestore.instance.collection('settings').doc('payment_shipping');

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _walletNumberController.dispose();
    _walletOwnerController.dispose();
    _instaPayHandleController.dispose();
    _instaPayLinkController.dispose();
    _defaultShippingFeeController.dispose();
    _freeShippingThresholdController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  String _asText(dynamic value) => value?.toString() ?? '';

  double _asDouble(dynamic value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
      _isAuthorized = false;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _isLoading = false;
          _loadError = 'Please sign in with an administrator account.';
        });
        return;
      }

      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final role = userSnapshot.data()?['role'] as String?;
      if (role != 'super_admin' && role != 'admin') {
        setState(() {
          _isLoading = false;
          _loadError = 'You do not have permission to manage payment and shipping settings.';
        });
        return;
      }

      final settingsSnapshot = await _settingsDocument.get();
      final data = settingsSnapshot.data() ?? <String, dynamic>{};
      final vodafoneCash = _asMap(data['vodafoneCash']);
      final instaPay = _asMap(data['instaPay']);
      final rawGovernorateFees = _asMap(data['governorateShippingFees']);
      final governorateFees = <String, double>{};
      for (final entry in rawGovernorateFees.entries) {
        final name = entry.key.trim();
        if (name.isNotEmpty) {
          governorateFees[name] = _asDouble(entry.value);
        }
      }

      if (!mounted) return;
      setState(() {
        _isAuthorized = true;
        _vodafoneCashEnabled = vodafoneCash['enabled'] == true;
        _walletNumberController.text = _asText(vodafoneCash['walletNumber']);
        _walletOwnerController.text = _asText(vodafoneCash['accountName']);
        _instaPayEnabled = instaPay['enabled'] == true;
        _instaPayHandleController.text = _asText(instaPay['handle']);
        _instaPayLinkController.text = _asText(instaPay['paymentLink']);
        _cashOnDeliveryEnabled = data['cashOnDeliveryEnabled'] != false;
        _defaultShippingFeeController.text = _asText(
          data['defaultShippingFee'] ?? 0,
        );
        _freeShippingThresholdController.text =
            data['freeShippingThreshold'] == null
            ? ''
            : _asText(data['freeShippingThreshold']);
        _governorateShippingFees = governorateFees;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load payment and shipping settings: $error';
      });
    }
  }

  String? _validateNonNegativeNumber(String? value, {bool optional = false}) {
    final text = value?.trim() ?? '';
    if (optional && text.isEmpty) return null;
    final number = double.tryParse(text);
    if (number == null || number < 0) {
      return 'Enter a valid amount greater than or equal to zero.';
    }
    return null;
  }

  Future<void> _saveSettings() async {
    if (!_isAuthorized || _isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_vodafoneCashEnabled &&
        (_walletNumberController.text.trim().isEmpty ||
            _walletOwnerController.text.trim().isEmpty)) {
      setState(() {
        _saveError =
            'Enter the wallet number and account name to enable Vodafone Cash.';
      });
      return;
    }
    if (_instaPayEnabled && _instaPayHandleController.text.trim().isEmpty) {
      setState(() {
        _saveError = 'Enter an InstaPay handle or number to enable InstaPay.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final freeShippingThreshold = _freeShippingThresholdController.text.trim();
    final payload = <String, dynamic>{
      'vodafoneCash': {
        'enabled': _vodafoneCashEnabled,
        'walletNumber': _walletNumberController.text.trim(),
        'accountName': _walletOwnerController.text.trim(),
      },
      'instaPay': {
        'enabled': _instaPayEnabled,
        'handle': _instaPayHandleController.text.trim(),
        'paymentLink': _instaPayLinkController.text.trim(),
      },
      'cashOnDeliveryEnabled': _cashOnDeliveryEnabled,
      'defaultShippingFee': double.parse(
        _defaultShippingFeeController.text.trim(),
      ),
      'governorateShippingFees': _governorateShippingFees.map(
        (name, fee) => MapEntry(name, fee),
      ),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (freeShippingThreshold.isNotEmpty) {
      payload['freeShippingThreshold'] = double.parse(freeShippingThreshold);
    } else {
      payload['freeShippingThreshold'] = FieldValue.delete();
    }

    try {
      await _settingsDocument.set(payload, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Payment and shipping settings saved.'),
            backgroundColor: _primaryColor,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveError = 'Could not save payment and shipping settings: $error';
      });
    }
  }

  Future<void> _editGovernorate({
    String? currentName,
    double? currentFee,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: currentName ?? '');
    final feeController = TextEditingController(
      text: currentFee == null ? '' : '$currentFee',
    );
    final result = await showDialog<MapEntry<String, double>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          currentName == null ? 'Add governorate fee' : 'Edit governorate fee',
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Governorate',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Enter a governorate name.';
                  final duplicate = _governorateShippingFees.keys.any(
                    (existing) =>
                        existing.toLowerCase() == name.toLowerCase() &&
                        existing.toLowerCase() !=
                            (currentName ?? '').toLowerCase(),
                  );
                  if (duplicate) return 'This governorate already exists.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: feeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Shipping fee',
                  border: OutlineInputBorder(),
                ),
                validator: _validateNonNegativeNumber,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!(formKey.currentState?.validate() ?? false)) return;
              Navigator.pop(
                dialogContext,
                MapEntry(
                  nameController.text.trim(),
                  double.parse(feeController.text.trim()),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameController.dispose();
    feeController.dispose();
    if (result == null || !mounted) return;

    setState(() {
      if (currentName != null) {
        _governorateShippingFees.remove(currentName);
      }
      _governorateShippingFees[result.key] = result.value;
      _saveError = null;
    });
  }

  Future<void> _deleteGovernorate(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove governorate'),
        content: Text('Remove the shipping fee for "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: _dangerColor),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _governorateShippingFees.remove(name);
      _saveError = null;
    });
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Open Sans',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _paymentMethodFields({
    required String label,
    required bool enabled,
    required ValueChanged<bool> onEnabledChanged,
    required List<Widget> fields,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeThumbColor: _primaryColor,
          title: Text(label),
          value: enabled,
          onChanged: _isSaving ? null : onEnabledChanged,
        ),
        if (enabled) ...fields,
      ],
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF9F9F9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primaryColor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFFFF),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Payment & Shipping',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            color: _textColor,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
        actions: [
          IconButton(
            tooltip: 'Retry loading settings',
            onPressed: _isLoading ? null : _loadSettings,
            icon: const Icon(Icons.refresh, color: _primaryColor),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _primaryColor))
          : !_isAuthorized
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 52,
                      color: _subtitleColor,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _loadError ?? 'Access denied.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _textColor),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      _sectionCard(
                        title: 'Vodafone Cash',
                        child: _paymentMethodFields(
                          label: 'Enable Vodafone Cash',
                          enabled: _vodafoneCashEnabled,
                          onEnabledChanged: (value) =>
                              setState(() => _vodafoneCashEnabled = value),
                          fields: [
                            TextFormField(
                              controller: _walletNumberController,
                              enabled: !_isSaving,
                              keyboardType: TextInputType.phone,
                              decoration: _inputDecoration('Wallet number'),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _walletOwnerController,
                              enabled: !_isSaving,
                              decoration: _inputDecoration(
                                'Account holder name',
                              ),
                            ),
                          ],
                        ),
                      ),
                      _sectionCard(
                        title: 'InstaPay',
                        child: _paymentMethodFields(
                          label: 'Enable InstaPay',
                          enabled: _instaPayEnabled,
                          onEnabledChanged: (value) =>
                              setState(() => _instaPayEnabled = value),
                          fields: [
                            TextFormField(
                              controller: _instaPayHandleController,
                              enabled: !_isSaving,
                              decoration: _inputDecoration('Handle or number'),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _instaPayLinkController,
                              enabled: !_isSaving,
                              keyboardType: TextInputType.url,
                              decoration: _inputDecoration(
                                'Payment link (optional)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      _sectionCard(
                        title: 'Cash on Delivery',
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeThumbColor: _primaryColor,
                          title: const Text('Enable cash on delivery'),
                          value: _cashOnDeliveryEnabled,
                          onChanged: _isSaving
                              ? null
                              : (value) => setState(
                                  () => _cashOnDeliveryEnabled = value,
                                ),
                        ),
                      ),
                      _sectionCard(
                        title: 'Shipping',
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _defaultShippingFeeController,
                              enabled: !_isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: _inputDecoration(
                                'Default shipping fee',
                              ),
                              validator: _validateNonNegativeNumber,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _freeShippingThresholdController,
                              enabled: !_isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: _inputDecoration(
                                'Free shipping threshold (optional)',
                              ),
                              validator: (value) => _validateNonNegativeNumber(
                                value,
                                optional: true,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Governorate fees',
                                    style: TextStyle(
                                      fontFamily: 'Open Sans',
                                      fontWeight: FontWeight.w600,
                                      color: _textColor,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _isSaving
                                      ? null
                                      : () => _editGovernorate(),
                                  icon: const Icon(
                                    Icons.add,
                                    color: _primaryColor,
                                  ),
                                  label: const Text(
                                    'Add',
                                    style: TextStyle(color: _primaryColor),
                                  ),
                                ),
                              ],
                            ),
                            if (_governorateShippingFees.isEmpty)
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'No governorate-specific fees.',
                                  style: TextStyle(color: _subtitleColor),
                                ),
                              )
                            else
                              ...(_governorateShippingFees.entries.toList()
                                    ..sort(
                                      (a, b) => a.key.toLowerCase().compareTo(
                                        b.key.toLowerCase(),
                                      ),
                                    ))
                                  .map(
                                    (entry) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(entry.key),
                                      subtitle: Text(
                                        'Shipping fee: ${entry.value}',
                                      ),
                                      trailing: Wrap(
                                        children: [
                                          IconButton(
                                            tooltip: 'Edit fee',
                                            onPressed: _isSaving
                                                ? null
                                                : () => _editGovernorate(
                                                    currentName: entry.key,
                                                    currentFee: entry.value,
                                                  ),
                                            color: _primaryColor,
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Remove fee',
                                            onPressed: _isSaving
                                                ? null
                                                : () => _deleteGovernorate(
                                                    entry.key,
                                                  ),
                                            color: _dangerColor,
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                      if (_saveError != null) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _saveError!,
                            style: const TextStyle(color: _dangerColor),
                          ),
                        ),
                      ],
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveSettings,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Save Settings'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
