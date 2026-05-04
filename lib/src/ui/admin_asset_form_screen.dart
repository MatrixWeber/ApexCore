import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:apex_core/src/app_services.dart';
import 'package:apex_core/src/models/admin_asset_draft.dart';
import 'package:apex_core/src/models/apex_asset.dart';
import 'package:apex_core/src/ui/common.dart';

class AdminAssetFormScreen extends StatefulWidget {
  const AdminAssetFormScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<AdminAssetFormScreen> createState() => _AdminAssetFormScreenState();
}

class _AdminAssetFormScreenState extends State<AdminAssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _previewImageUrl = TextEditingController();
  final _previewVideoUrl = TextEditingController();
  final _categories = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _packageUrl = TextEditingController();

  late Future<bool> _adminCheck;
  AssetType _type = AssetType.image;
  bool _isFeatured = false;
  bool _isActive = true;
  bool _isPaid = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _adminCheck = widget.services.adminAssets.isCurrentUserAdmin();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _previewImageUrl.dispose();
    _previewVideoUrl.dispose();
    _categories.dispose();
    _price.dispose();
    _packageUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final draft = AdminAssetDraft(
      title: _title.text,
      description: _description.text,
      type: _type,
      previewImageUrl: _previewImageUrl.text,
      previewVideoUrl: _previewVideoUrl.text,
      categories: parseCategories(_categories.text),
      isFeatured: _isFeatured,
      isActive: _isActive,
      price: double.tryParse(_price.text.replaceAll(',', '.')) ?? 0,
      isPaid: _isPaid,
      packageUrl: _packageUrl.text,
    );

    final validationErrors = draft.validate();
    if (validationErrors.isNotEmpty) {
      _showMessage(validationErrors.join('\n'));
      return;
    }

    setState(() => _saving = true);

    try {
      final id = await widget.services.adminAssets.createAsset(draft);
      if (!mounted) {
        return;
      }
      _showMessage('Asset created: $id');
      _formKey.currentState!.reset();
      _title.clear();
      _description.clear();
      _previewImageUrl.clear();
      _previewVideoUrl.clear();
      _categories.clear();
      _price.text = '0';
      _packageUrl.clear();
      setState(() {
        _type = AssetType.image;
        _isFeatured = false;
        _isActive = true;
        _isPaid = false;
        _saving = false;
      });
    } on FirebaseException catch (error) {
      _showSubmitError(error.message ?? error.code);
    } on ArgumentError catch (error) {
      _showSubmitError(error.message.toString());
    } on StateError catch (error) {
      _showSubmitError(error.message);
    }
  }

  void _showSubmitError(String message) {
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin asset entry')),
      body: FutureBuilder<bool>(
        future: _adminCheck,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }

          if (snapshot.data != true) {
            final uid = widget.services.auth.currentUser?.uid ?? 'unknown';
            return ApexEmptyState(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Admin access required',
              message: 'Create an admin allow-list document at config/admins/uids/$uid, then reopen this screen.',
            );
          }

          return _buildForm(context);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'URL-only asset metadata',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No upload runs here. Host images/videos externally over HTTPS, then paste the URLs.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Title'),
            maxLength: 120,
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _description,
            decoration: const InputDecoration(labelText: 'Description'),
            maxLines: 4,
            maxLength: 2000,
          ),
          const SizedBox(height: 12),
          SegmentedButton<AssetType>(
            segments: const [
              ButtonSegment(
                value: AssetType.image,
                icon: Icon(Icons.image_outlined),
                label: Text('Image'),
              ),
              ButtonSegment(
                value: AssetType.motion,
                icon: Icon(Icons.play_arrow_rounded),
                label: Text('Motion'),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (selection) {
              setState(() => _type = selection.single);
            },
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _previewImageUrl,
            decoration: const InputDecoration(
              labelText: 'Preview image URL',
              hintText: 'https://...',
            ),
            keyboardType: TextInputType.url,
            validator: _requiredHttps,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _previewVideoUrl,
            decoration: InputDecoration(
              labelText: _type == AssetType.motion
                  ? 'Preview video URL'
                  : 'Preview video URL (optional)',
              hintText: 'https://...',
            ),
            keyboardType: TextInputType.url,
            validator: (value) {
              if (_type == AssetType.motion) {
                return _requiredHttps(value);
              }
              if (value != null && value.trim().isNotEmpty) {
                return _requiredHttps(value);
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _categories,
            decoration: const InputDecoration(
              labelText: 'Categories',
              hintText: 'abstract, loop, texture',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _packageUrl,
            decoration: const InputDecoration(
              labelText: 'Package URL (optional, post-payment-ready)',
              hintText: 'https://...',
            ),
            keyboardType: TextInputType.url,
            validator: (value) {
              if (value != null && value.trim().isNotEmpty) {
                return _requiredHttps(value);
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _price,
            decoration: const InputDecoration(
              labelText: 'Price EUR',
              helperText: 'Payment is not active in the MVP.',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (value) {
              final number = double.tryParse((value ?? '').replaceAll(',', '.'));
              if (number == null || number < 0) {
                return 'Enter a non-negative number.';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _isFeatured,
            onChanged: (value) => setState(() => _isFeatured = value),
            title: const Text('Featured'),
          ),
          SwitchListTile(
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
            title: const Text('Active in public feed'),
          ),
          SwitchListTile(
            value: _isPaid,
            onChanged: (value) => setState(() => _isPaid = value),
            title: const Text('Paid metadata flag'),
            subtitle: const Text('No checkout/download gating in MVP.'),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: const Text('Create Firestore asset'),
          ),
        ],
      ),
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required.';
    }
    return null;
  }

  String? _requiredHttps(String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return 'Required.';
    }
    final uri = Uri.tryParse(input);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) {
      return 'Use a valid HTTPS URL.';
    }
    return null;
  }
}
