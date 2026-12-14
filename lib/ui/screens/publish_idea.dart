import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/data/backend.dart';
import 'package:venturex/state/discovery_state.dart';

/// Multi-step publishing flow for founders. Every field maps to a real column
/// in `startup_ideas`; nothing is a decorative placeholder.
class PublishIdeaScreen extends StatefulWidget {
  const PublishIdeaScreen({super.key});

  @override
  State<PublishIdeaScreen> createState() => _PublishIdeaScreenState();
}

class _PublishIdeaScreenState extends State<PublishIdeaScreen> {
  int _step = 0;
  final _title = TextEditingController();
  final _tagline = TextEditingController();
  final _description = TextEditingController();
  final _problem = TextEditingController();
  final _solution = TextEditingController();
  final _audience = TextEditingController();
  final _feature = TextEditingController();
  final _features = <String>[];
  String _category = 'EdTech';
  String? _error;
  XFile? _image;
  String? _imageUrl;
  bool _uploading = false;

  static const String _pickImageLabel = 'Choose image';

  static const _categories = [
    'EdTech',
    'FinTech',
    'Food Delivery',
    'HealthTech',
    'E-Commerce',
    'Mobility',
    'SaaS',
  ];

  @override
  void dispose() {
    for (final controller in [
      _title, _tagline, _description, _problem, _solution, _audience, _feature,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (picked != null && mounted) {
      setState(() {
        _image = picked;
        _imageUrl = null;
        _error = null;
      });
    }
  }

  Future<void> _uploadImage() async {
    if (_image == null) return;
    final backend = context.read<Backend>();
    if (!backend.isCloud) {
      setState(() => _error =
          'Image upload requires a connected Supabase workspace. The idea can still be published without a cover.');
      return;
    }
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final url = await backend.uploadIdeaImage(File(_image!.path));
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String? _validateStep() {
    if (_step == 0) {
      final titleError = Validator.companyName(_title.text.trim());
      if (titleError != null) return titleError;
      if (_tagline.text.trim().length < 8) {
        return 'Add a short tagline of at least 8 characters';
      }
      return Validator.description(_description.text.trim());
    }
    if (_step == 1) {
      if (_problem.text.trim().length < 10) {
        return 'Describe the problem in at least 10 characters';
      }
      if (_solution.text.trim().length < 10) {
        return 'Describe the solution in at least 10 characters';
      }
      if (_audience.text.trim().length < 4) {
        return 'Tell us who this is for';
      }
    }
    return null;
  }

  Future<void> _next(DiscoveryState state) async {
    final error = _validateStep();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (_step < 2) {
      setState(() {
        _step++;
        _error = null;
      });
      return;
    }
    final created = await state.publish(
      title: _title.text.trim(),
      tagline: _tagline.text.trim(),
      description: _description.text.trim(),
      category: _category,
      problem: _problem.text.trim(),
      solution: _solution.text.trim(),
      targetAudience: _audience.text.trim(),
      features: List.unmodifiable(_features),
      imageUrl: _imageUrl,
    );
    if (!mounted) return;
    if (!created) {
      setState(() => _error = state.error ?? 'Could not publish your idea.');
      return;
    }
    final id = state.openIdeaId;
    if (id != null) {
      context.go(VxRoutes.startupDetail(id));
    } else {
      context.go(VxRoutes.discover);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Publish your idea'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(VxRoutes.discover),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VxHero(
                    eyebrow: VxConfig.workspaceLabel,
                    title: 'Tell the community what you are building',
                    subtitle:
                        'A clear story attracts useful feedback. Three short steps, no publishing jargon.',
                    child: VxStepProgress(
                      current: _step,
                      steps: const ['Story', 'Details', 'Review'],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  VxTonalCard(
                    padding: const EdgeInsets.all(VxTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_step == 0) ...[
                          _field(
                            label: 'Idea name',
                            hint: 'e.g. StudyLoop',
                            controller: _title,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          _field(
                            label: 'One-line tagline',
                            hint: 'What it does in a single sentence',
                            controller: _tagline,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          DropdownButtonFormField<String>(
                            initialValue: _category,
                            decoration: const InputDecoration(
                                labelText: 'Category',
                                border: OutlineInputBorder()),
                            items: [
                              for (final category in _categories)
                                DropdownMenuItem(
                                    value: category, child: Text(category)),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _category = value);
                              }
                            },
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          _field(
                            label: 'Description',
                            hint: 'Explain the idea in a few sentences',
                            controller: _description,
                            maxLines: 5,
                          ),
                        ] else if (_step == 1) ...[
                          _field(
                            label: 'Problem',
                            hint: 'What pain are you solving?',
                            controller: _problem,
                            maxLines: 3,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          _field(
                            label: 'Proposed solution',
                            hint: 'How does your idea solve it?',
                            controller: _solution,
                            maxLines: 3,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          _field(
                            label: 'Target audience',
                            hint: 'Who is it for?',
                            controller: _audience,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          TextField(
                            controller: _feature,
                            decoration: InputDecoration(
                              labelText: 'Product feature',
                              suffixIcon: IconButton(
                                tooltip: 'Add feature',
                                icon: const Icon(Icons.add),
                                onPressed: () {
                                  final value = _feature.text.trim();
                                  if (value.isEmpty) return;
                                  setState(() {
                                    _features.add(value);
                                    _feature.clear();
                                  });
                                },
                              ),
                            ),
                            onSubmitted: (_) {
                              final value = _feature.text.trim();
                              if (value.isEmpty) return;
                              setState(() {
                                _features.add(value);
                                _feature.clear();
                              });
                            },
                          ),
                          const SizedBox(height: VxTokens.spaceSm),
                          Wrap(
                            spacing: VxTokens.spaceXs,
                            children: [
                              for (final feature in _features)
                                Chip(
                                  label: Text(feature),
                                  onDeleted: () =>
                                      setState(() => _features.remove(feature)),
                                ),
                            ],
                          ),
                        ] else ...[
                          VxSectionHeader(
                            title: 'Cover image',
                            subtitle: state.isCloud
                                ? 'Optional · uploaded to your Storage folder'
                                : 'Optional · requires a connected workspace',
                            icon: Icons.image_outlined,
                          ),
                          const SizedBox(height: VxTokens.spaceSm),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    _uploading || !state.isCloud ? null : _pickImage,
                                icon: const Icon(Icons.add_photo_alternate_outlined),
                                label: const Text(_pickImageLabel),
                              ),
                              const SizedBox(width: VxTokens.spaceSm),
                              if (_image != null)
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _uploading || _imageUrl != null
                                        ? null
                                        : _uploadImage,
                                    icon: const Icon(Icons.cloud_upload_outlined),
                                    label: Text(_imageUrl != null
                                        ? 'Cover uploaded'
                                        : _uploading
                                            ? 'Uploading…'
                                            : 'Upload cover'),
                                  ),
                                ),
                            ],
                          ),
                          if (_image != null) ...[
                            const SizedBox(height: VxTokens.spaceSm),
                            ClipRRect(
                              borderRadius: VxRadius.mdAll,
                              child: Image.file(
                                File(_image!.path),
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: VxTokens.spaceLg),
                          Text(
                            _title.text.trim().isEmpty ? 'Untitled idea' : _title.text.trim(),
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: VxTokens.spaceSm),
                          Text(
                            '$_category · ${_tagline.text.trim()}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: VxTokens.spaceMd),
                          Text(
                            _description.text.trim(),
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  height: 1.6,
                                ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: VxTokens.spaceMd),
                            child: VxSentimentPill(
                              label: state.isCloud
                                  ? 'Saved to your workspace'
                                  : 'Saved to the local demo workspace',
                              icon: state.isCloud
                                  ? Icons.cloud_done_outlined
                                  : Icons.info_outline,
                              color: state.isCloud
                                  ? VxColors.positive
                                  : VxColors.warning,
                            ),
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: VxTokens.spaceMd),
                          Text(
                            _error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ],
                        const SizedBox(height: VxTokens.spaceLg),
                        Row(
                          children: [
                            if (_step > 0)
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () =>
                                      setState(() => _step--),
                                  child: const Text('Back'),
                                ),
                              ),
                            if (_step > 0) const SizedBox(width: VxTokens.spaceSm),
                            Expanded(
                              flex: 2,
                              child: VxPrimaryButton(
                                label: _step == 2 ? 'Publish idea' : 'Continue',
                                loading: state.busy,
                                onPressed: () => _next(state),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
  }) =>
      TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(labelText: label, hintText: hint),
      );
}
