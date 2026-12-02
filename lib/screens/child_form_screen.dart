import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/children_provider.dart';
import '../utils/validators.dart';

/// Add a child, or edit one when [child] is given.
class ChildFormScreen extends StatefulWidget {
  const ChildFormScreen({super.key, this.child});
  final Child? child;
  @override
  State<ChildFormScreen> createState() => _ChildFormScreenState();
}

class _ChildFormScreenState extends State<ChildFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.child?.name ?? '');
  late String? _grade = widget.child?.grade;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final provider = context.read<ChildrenProvider>();
    final nav = Navigator.of(context);
    try {
      if (widget.child == null) {
        await provider.add(_name.text, _grade!);
      } else {
        await provider.update(widget.child!.id, _name.text, _grade!);
      }
      nav.pop();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Check your internet and try again.');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.child != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit child' : 'Add child')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: "Child's name", prefixIcon: Icon(Icons.child_care)),
                validator: Validators.name,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _grade,
                decoration: const InputDecoration(labelText: 'Grade', prefixIcon: Icon(Icons.school_outlined)),
                items: [for (final g in kGrades) DropdownMenuItem(value: g, child: Text(g))],
                onChanged: (v) => setState(() => _grade = v),
                validator: (v) => v == null ? 'Please choose a grade' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
