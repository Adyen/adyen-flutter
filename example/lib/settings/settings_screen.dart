import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/sdk_version_loader.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/settings/shopper_locale.dart';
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
    super.dispose();
  }

  void _syncControllers() {
    _amountController.text = _draft.amountMinorUnits.toString();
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

  String? _validateAmount(String? value) {
    final isValid = value != null &&
        value.isNotEmpty &&
        value.length <= 9 &&
        int.tryParse(value) != null;
    return isValid ? null : "Enter an amount in minor units";
  }

  Future<void> _pickRegion() => _pickOption<IntegrationRegion>(
        title: "Country",
        options: IntegrationRegion.values,
        selected: _draft.region,
        labelOf: (region) => region.label,
        onSelected: (region) =>
            setState(() => _draft = _draft.copyWith(region: region)),
      );

  Future<void> _pickShopperLocale() => _pickOption<ShopperLocale>(
        title: "Shopper locale",
        options: ShopperLocale.values,
        selected: ShopperLocale.values
            .where((locale) => locale.tag == _draft.shopperLocale)
            .firstOrNull,
        labelOf: (locale) => locale.label,
        onSelected: (locale) =>
            setState(() => _draft = _draft.copyWith(shopperLocale: locale.tag)),
      );

  Future<void> _pickOption<T>({
    required String title,
    required List<T> options,
    required T? selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelected,
  }) =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? _showCupertinoPicker(options, selected, labelOf, onSelected)
          : _showMaterialPicker(title, options, selected, labelOf, onSelected);

  Future<void> _showCupertinoPicker<T>(
    List<T> options,
    T? selected,
    String Function(T) labelOf,
    ValueChanged<T> onSelected,
  ) async {
    final controller = FixedExtentScrollController(
      initialItem: selected == null ? 0 : options.indexOf(selected),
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
                onSelectedItemChanged: (index) => onSelected(options[index]),
                children: [
                  for (final option in options)
                    Center(child: Text(labelOf(option))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _showMaterialPicker<T>(
    String title,
    List<T> options,
    T? selected,
    String Function(T) labelOf,
    ValueChanged<T> onSelected,
  ) async {
    final result = await showDialog<T>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(title),
        children: [
          SizedBox(
            width: double.maxFinite,
            height: 400,
            child: ListView(
              children: [
                for (final option in options)
                  ListTile(
                    title: Text(labelOf(option)),
                    selected: option == selected,
                    trailing:
                        option == selected ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(dialogContext).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (result != null && mounted) {
      onSelected(result);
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
            child: CustomScrollView(
              slivers: [
                SliverList.list(
                  children: [
                    _sectionHeader(context, "Payment"),
                    _amountField(),
                    _countryTile(),
                    _sectionHeader(context, "Shopper"),
                    _shopperLocaleTile(),
                  ],
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 32, bottom: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _sectionHeader(context, "Info"),
                        _infoTile(const Key("settingsInfoApiVersion"),
                            "API version", Config.apiVersion),
                        _infoTile(const Key("settingsInfoBaseUrl"), "Base URL",
                            Config.baseUrl),
                        _infoTile(const Key("settingsInfoEnvironment"),
                            "Environment", Config.environment.name),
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

  Widget _shopperLocaleTile() => ListTile(
        key: const Key("settingsShopperLocaleTile"),
        title: const Text("Shopper locale"),
        subtitle: Text(ShopperLocale.labelFor(_draft.shopperLocale)),
        trailing: const Icon(Icons.chevron_right),
        onTap: _pickShopperLocale,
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
