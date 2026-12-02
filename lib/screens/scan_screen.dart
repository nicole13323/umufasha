import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/children_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/tutor_provider.dart';
import '../services/ocr_service.dart';
import '../services/tutor_service.dart';
import '../utils/validators.dart';
import '../widgets/async_views.dart';
import 'explanation_screen.dart';

/// Photograph (or type) a problem, fix the text, choose child/subject/language, then explain.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();
  final _picker = ImagePicker();
  OcrService? _ocr; // only created on Android/iOS

  String? _childId;
  String _subject = 'Math';
  String? _lang; // null = use profile default
  bool _reading = false;
  String? _readError;
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _ocr = OcrService();
  }

  @override
  void dispose() {
    _text.dispose();
    _ocr?.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final tutorService = context.read<TutorService>();
    try {
      final x = await _picker.pickImage(source: source, imageQuality: 85, maxWidth: 2000);
      if (x == null) return;
      setState(() {
        _imagePath = x.path;
        _reading = true;
        _readError = null;
      });

      var t = '';
      // 1) On-device OCR (Android/iOS only, free and works offline)
      if (_ocr != null) {
        try {
          t = await _ocr!.read(x.path);
        } catch (_) {}
      }
      // 2) Fallback: let Gemini read the photo (works everywhere, better for handwriting)
      if (t.isEmpty) {
        final bytes = await x.readAsBytes();
        t = await tutorService.transcribeImage(bytes, x.mimeType ?? 'image/jpeg');
      }

      if (!mounted) return;
      setState(() {
        _reading = false;
        if (t.isEmpty) {
          _readError = "We couldn't read any text. Try a clearer photo, or type the problem below.";
        } else {
          _text.text = t;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _reading = false;
          _readError = "Couldn't read the photo. Try again, or type the problem below.";
        });
      }
    }
  }

  void _submit(List<Child> kids, String lang) {
    if (!_form.currentState!.validate()) return;
    final uid = context.read<AuthProvider>().user!.uid;
    final child = kids.firstWhere((c) => c.id == _childId);
    final id = context.read<TutorProvider>().createProblem(
        uid: uid, child: child, subject: _subject, text: _text.text, language: lang);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ExplanationScreen(problemId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final kids = context.watch<ChildrenProvider>();
    final profileLang = context.select<ProfileProvider, String>((p) => p.language);
    final lang = _lang ?? profileLang;

    Widget body;
    if (kids.loading) {
      body = const LoadingView();
    } else if (kids.error != null) {
      body = ErrorView(message: kids.error!, onRetry: kids.retry);
    } else if (kids.children.isEmpty) {
      body = const EmptyView(
        icon: Icons.child_care,
        title: 'Add a child first',
        message: 'Go back to Home and add your child, then scan their homework.',
      );
    } else {
      _childId ??= kids.children.first.id;
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(
              initialValue: _childId,
              decoration: const InputDecoration(labelText: 'Which child?', prefixIcon: Icon(Icons.child_care)),
              items: [for (final c in kids.children) DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.grade})'))],
              onChanged: (v) => setState(() => _childId = v),
              validator: (v) => v == null ? 'Please choose a child' : null,
            ),
            const SizedBox(height: 16),
            const Text('Subject', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final s in kSubjects)
                ChoiceChip(label: Text(s), selected: _subject == s, onSelected: (_) => setState(() => _subject = s)),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reading ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reading ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
            ]),
            const SizedBox(height: 4),
            const Text('Tip: keep the problem inside the frame, with good light.',
                style: TextStyle(color: AppColors.muted)),
            if (_reading) const Padding(padding: EdgeInsets.all(16), child: LoadingView(message: 'Reading your photo...')),
            if (_readError != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_readError!, style: const TextStyle(color: AppColors.error)),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _text,
              minLines: 4,
              maxLines: 8,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: 'The problem',
                alignLabelWithHint: true,
                helperText: _imagePath == null ? 'Type it, or take a photo' : 'Fix any mistakes in the text',
              ),
              validator: Validators.problemText,
            ),
            const SizedBox(height: 8),
            const Text('Explain in', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'rw', label: Text('Kinyarwanda')),
              ],
              selected: {lang},
              onSelectionChanged: (s) => setState(() => _lang = s.first),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _reading ? null : () => _submit(kids.children, lang),
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('Explain the method'),
            ),
          ]),
        ),
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('Scan a problem')), body: body);
  }
}