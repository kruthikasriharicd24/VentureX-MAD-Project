import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/validator.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

class AddCompanyScreen extends StatefulWidget {
  const AddCompanyScreen({super.key});

  @override
  State<AddCompanyScreen> createState() => _AddCompanyScreenState();
}

class _AddCompanyScreenState extends State<AddCompanyScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _websiteController = TextEditingController();
  String _category = SeedData.categories.first;
  final Set<String> _touched = {};
  bool _loading = false;
  String? _submitError;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  String? _error(String field) {
    if (!_touched.contains(field)) return null;
    switch (field) {
      case 'name':
        return Validator.companyName(_nameController.text);
      case 'description':
        return Validator.description(_descriptionController.text);
      case 'website':
        return Validator.website(_websiteController.text);
      default:
        return null;
    }
  }

  Future<void> _submit() async {
    setState(() {
      _touched.addAll(['name', 'description', 'website']);
      _submitError = null;
    });
    if (_error('name') != null ||
        _error('description') != null ||
        _error('website') != null) {
      setState(() =>
          _submitError = 'Check the highlighted fields and try again.');
      return;
    }
    setState(() => _loading = true);
    String? error;
    try {
      error = await context.read<AppState>().addCompany(
            name: _nameController.text,
            category: _category,
            description: _descriptionController.text,
            website: _websiteController.text,
          );
    } catch (_) {
      error = 'Could not save the company right now. Please try again.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _submitError = error;
    });
    if (error == null) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Company added to the directory'),
          backgroundColor: VxColors.positive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a company')),
      body: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: VxStagger(
                children: [
                  VxHero(
                    eyebrow: 'Directory',
                    title: 'Grow the directory',
                    subtitle: 'Entries are added to the shared directory.',
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: VxRadius.mdAll,
                          ),
                          child:
                              const Icon(Icons.business, color: Colors.white),
                        ),
                        const SizedBox(width: VxTokens.spaceSm),
                        Text(
                          'Community directory',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceMd),
                  VxSectionHeader(
                    icon: Icons.edit_outlined,
                    title: 'Company details',
                    subtitle: 'A clear description helps future evaluations.',
                  ),
                  VxTonalCard(
                    padding: const EdgeInsets.all(VxTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VxTextField(
                          label: 'Company name',
                          controller: _nameController,
                          error: _error('name'),
                          hint: 'StudyLoop',
                          prefixIcon: Icons.business_outlined,
                          onChanged: (_) =>
                              setState(() => _touched.add('name')),
                          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                        ),
                        const SizedBox(height: VxTokens.spaceMd),
                        DropdownButtonFormField<String>(
                          initialValue: _category,
                          decoration: InputDecoration(
                            labelText: 'Category',
                            filled: true,
                            fillColor: VxTokens.surface(context),
                            border: OutlineInputBorder(
                              borderRadius: VxRadius.mdAll,
                              borderSide: BorderSide(
                                color: VxTokens.outline(context),
                              ),
                            ),
                          ),
                          items: [
                            for (final category in SeedData.categories)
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
                        VxTextField(
                          label: 'Description',
                          controller: _descriptionController,
                          error: _error('description'),
                          hint: 'What does this company offer and to whom?',
                          maxLength: 600,
                          maxLines: 5,
                          onChanged: (_) =>
                              setState(() => _touched.add('description')),
                          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                        ),
                        const SizedBox(height: VxTokens.spaceMd),
                        VxTextField(
                          label: 'Website (optional)',
                          controller: _websiteController,
                          error: _error('website'),
                          hint: 'example.com',
                          keyboardType: TextInputType.url,
                          prefixIcon: Icons.link,
                          onChanged: (_) =>
                              setState(() => _touched.add('website')),
                        ),
                        if (_submitError != null) ...[
                          const SizedBox(height: VxTokens.spaceMd),
                          Text(
                            _submitError!,
                            style: const TextStyle(
                                color: VxColors.negative, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: VxTokens.spaceLg),
                        VxPrimaryButton(
                          label: 'Add company',
                          onPressed: _loading ? null : _submit,
                          loading: _loading,
                          icon: Icons.add,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
