import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/sdk_version_loader.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _localeController = TextEditingController();
  late final SettingsNotifier _notifier;
  late final Future<String> _sdkVersion;
  late Settings _draft;

  @override
  void initState() {
    super.initState();
    _notifier = Provider.read<SettingsNotifier>(context);
    _draft = _notifier.value;
    _sdkVersion = loadAdyenSdkVersion();
    _syncControllers();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _localeController.dispose();
    super.dispose();
  }

  void _syncControllers() {
    _amountController.text = _draft.amountMinorUnits.toString();
    _localeController.text = _draft.shopperLocale;
  }

  void _resetToDefaults() {
    setState(() => _draft = Settings.defaults());
    _syncControllers();
    _formKey.currentState?.validate();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _notifier.update(_draft);
    Navigator.of(context).pop();
  }

  void _onAmountChanged(String value) {
    final amount = int.tryParse(value);
    if (amount != null) {
      setState(() => _draft = _draft.copyWith(amountMinorUnits: amount));
    }
  }

  void _onLocaleChanged(String value) =>
      setState(() => _draft = _draft.copyWith(shopperLocale: value));

  String? _validateAmount(String? value) {
    final isValid = value != null &&
        value.isNotEmpty &&
        value.length <= 9 &&
        int.tryParse(value) != null;
    return isValid ? null : "Enter an amount in minor units";
  }

  String? _validateLocale(String? value) {
    final isValid = value != null &&
        RegExp(r"^[a-zA-Z]{2,3}([-_][a-zA-Z0-9]{2,8})*$").hasMatch(value);
    return isValid ? null : "Enter a locale like en-US";
  }

  Future<void> _pickRegion() => defaultTargetPlatform == TargetPlatform.iOS
      ? _showCupertinoRegionPicker()
      : _showMaterialRegionPicker();

  Future<void> _showCupertinoRegionPicker() async {
    final controller = FixedExtentScrollController(
      initialItem: IntegrationRegion.values.indexOf(_draft.region),
    );
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => Container(
        height: 260,
        color: CupertinoColors.systemBackground.resolveFrom(sheetContext),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: CupertinoButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text("Done"),
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 32,
                scrollController: controller,
                onSelectedItemChanged: (index) => setState(
                  () => _draft =
                      _draft.copyWith(region: IntegrationRegion.values[index]),
                ),
                children: [
                  for (final region in IntegrationRegion.values)
                    Center(child: Text(region.label)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _showMaterialRegionPicker() async {
    final selected = await showDialog<IntegrationRegion>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text("Country"),
        children: [
          SizedBox(
            width: double.maxFinite,
            height: 400,
            child: ListView(
              children: [
                for (final region in IntegrationRegion.values)
                  ListTile(
                    title: Text(region.label),
                    selected: region == _draft.region,
                    trailing: region == _draft.region
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => Navigator.of(dialogContext).pop(region),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (selected != null && mounted) {
      setState(() => _draft = _draft.copyWith(region: selected));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text("Settings"),
          actions: [
            TextButton(
              key: const Key("settingsDefaultButton"),
              onPressed: _resetToDefaults,
              child: const Text("Default"),
            ),
            TextButton(
              key: const Key("settingsSaveButton"),
              onPressed: _save,
              child: const Text("Save"),
            ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              children: [
                _sectionHeader(context, "Payment"),
                _amountField(),
                _countryTile(),
                _sectionHeader(context, "Shopper"),
                _shopperLocaleField(),
                _sectionHeader(context, "Info"),
                _infoTile(const Key("settingsInfoApiVersion"), "API version",
                    Config.apiVersion),
                _infoTile(const Key("settingsInfoBaseUrl"), "Base URL",
                    Config.baseUrl),
                _infoTile(const Key("settingsInfoEnvironment"), "Environment",
                    Config.environment.name),
                FutureBuilder<String>(
                  future: _sdkVersion,
                  builder: (context, snapshot) => _infoTile(
                    const Key("settingsInfoSdkVersion"),
                    "SDK version",
                    _formatSdkVersion(snapshot.data),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _sectionHeader(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      );

  Widget _amountField() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextFormField(
          key: const Key("settingsAmountField"),
          controller: _amountController,
          decoration: InputDecoration(
            labelText: "Amount (minor units)",
            helperText:
                "${_draft.amountMinorUnits} = minor units of ${_draft.currency}",
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: _onAmountChanged,
          validator: _validateAmount,
        ),
      );

  Widget _countryTile() => ListTile(
        key: const Key("settingsCountryTile"),
        title: const Text("Country"),
        subtitle: Text(_draft.region.label),
        trailing: const Icon(Icons.chevron_right),
        onTap: _pickRegion,
      );

  Widget _shopperLocaleField() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextFormField(
          key: const Key("settingsShopperLocaleField"),
          controller: _localeController,
          decoration: const InputDecoration(
            labelText: "Shopper locale",
            hintText: "en-US",
          ),
          onChanged: _onLocaleChanged,
          validator: _validateLocale,
        ),
      );

  String _formatSdkVersion(String? version) =>
      version == null || version == "-" ? "-" : "v$version";

  Widget _infoTile(Key key, String title, String value) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: Text(title, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
