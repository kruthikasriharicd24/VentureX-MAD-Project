import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/theme.dart';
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
      return;
    }
    setState(() => _loading = true);
    final error = await context.read<AppState>().addCompany(
          name: _nameController.text,
          category: _category,
          description: _descriptionController.text,
          website: _websiteController.text,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _submitError = error;
    });
    if (error == null) {
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Company added to your local directory'),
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
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          GradientCard(
            padding: const EdgeInsets.all(VxSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.business, color: Colors.white),
                ),
                const SizedBox(width: VxSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Grow the directory',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: Colors.white)),
                      Text('Entries are stored only on this device.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            padding: const EdgeInsets.all(VxSpacing.lg),
            child: Column(
              children: [
                VxTextField(
                  label: 'Company name',
                  controller: _nameController,
                  error: _error('name'),
                  hint: 'StudyLoop',
                  prefixIcon: Icons.business_outlined,
                  onChanged: (_) => setState(() => _touched.add('name')),
                ),
                const SizedBox(height: VxSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .outline
                              .withValues(alpha: 0.35)),
                    ),
                  ),
                  items: [
                    for (final category in SeedData.categories)
                      DropdownMenuItem(value: category, child: Text(category)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: VxSpacing.md),
                VxTextField(
                  label: 'Description',
                  controller: _descriptionController,
                  error: _error('description'),
                  hint: 'What does this company offer and to whom?',
                  maxLength: 600,
                  maxLines: 5,
                  onChanged: (_) => setState(() => _touched.add('description')),
                ),
                const SizedBox(height: VxSpacing.md),
                VxTextField(
                  label: 'Website (optional)',
                  controller: _websiteController,
                  error: _error('website'),
                  hint: 'example.com',
                  keyboardType: TextInputType.url,
                  prefixIcon: Icons.link,
                  onChanged: (_) => setState(() => _touched.add('website')),
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: VxSpacing.md),
                  Text(_submitError!,
                      style: const TextStyle(color: VxColors.negative, fontSize: 13),
                      textAlign: TextAlign.center),
                ],
                const SizedBox(height: VxSpacing.lg),
                VxGradientButton(
                  label: 'Add company',
                  onPressed: _submit,
                  enabled: !_loading,
                  icon: Icons.add,
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
    );
  }
}
