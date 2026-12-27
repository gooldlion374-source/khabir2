import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
const _phone = String.fromEnvironment('SUPPORT_PHONE', defaultValue: '01207000391');
const _email = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'gooldlion370@gmail.com');

class _Msg {
  _Msg(this.role, this.text, [this.image]);
  final String role, text;
  final String? image; // base64
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key, this.start = ''});
  final String start;
  @override
  State<AssistantScreen> createState() => _AssistantState();
}

class _AssistantState extends State<AssistantScreen> {
  late final _input = TextEditingController(text: widget.start);
  final _msgs = <_Msg>[];
  String? _image;
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker()
        .pickImage(source: source, maxWidth: 1280, imageQuality: 70);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _image = base64Encode(bytes));
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (_busy || (text.isEmpty && _image == null)) return;
    final msg = _Msg('user', text.isEmpty ? 'شوف الصورة دي' : text, _image);
    setState(() {
      _msgs.add(msg);
      _busy = true;
      _image = null;
      _input.clear();
    });
    try {
      if (_url.isEmpty || _key.isEmpty) throw Exception('not configured');
      // Only the latest photo is re-sent, to keep requests small.
      final lastImg = _msgs.lastIndexWhere((m) => m.image != null);
      final res = await http
          .post(Uri.parse('$_url/functions/v1/assistant'),
              headers: {
                'Content-Type': 'application/json',
                'apikey': _key,
                'Authorization': 'Bearer $_key',
              },
              body: jsonEncode({
                'messages': [
                  for (var i = 0; i < _msgs.length; i++)
                    {
                      'role': _msgs[i].role,
                      'text': _msgs[i].text,
                      if (i == lastImg) 'image': _msgs[i].image,
                    }
                ]
              }))
          .timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) throw Exception(res.statusCode);
      final reply = jsonDecode(utf8.decode(res.bodyBytes))['reply'] as String;
      if (mounted) setState(() => _msgs.add(_Msg('assistant', reply)));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _msgs.remove(msg);
        _image = msg.image;
        _input.text = msg.text;
      });
      _toast(_url.isEmpty || _key.isEmpty
          ? 'المساعد لسه ما اتربطش بالسيرفر'
          : 'الرسالة ما اتبعتتش. اتأكد من النت وجرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri) && mounted) _toast('مفيش تطبيق يفتح ده');
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('المساعد الذكي')),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: _msgs.isEmpty
                  ? const Center(
                      child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                              'اكتب العطل أو صوّره، والمساعد هيمشي معاك خطوة خطوة.\nالرسائل والصور بتتبعت لخدمة ذكاء اصطناعي، فما تصورش بيانات شخصية.',
                              textAlign: TextAlign.center)))
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: _msgs.length,
                      itemBuilder: (_, i) {
                        final m = _msgs[_msgs.length - 1 - i];
                        final mine = m.role == 'user';
                        return Align(
                          alignment: mine
                              ? AlignmentDirectional.centerStart
                              : AlignmentDirectional.centerEnd,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 320),
                            decoration: BoxDecoration(
                                color: mine
                                    ? colors.primaryContainer
                                    : colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(14)),
                            child: Column(children: [
                              if (m.image != null)
                                Image.memory(base64Decode(m.image!),
                                    height: 160, gaplessPlayback: true),
                              SelectableText(m.text),
                            ]),
                          ),
                        );
                      }),
            ),
            if (_busy) const LinearProgressIndicator(),
            if ((_phone.isNotEmpty || _email.isNotEmpty))
              Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    const Text('العطل ما اتحلش؟'),
                    if (_phone.isNotEmpty)
                      TextButton.icon(
                          onPressed: () =>
                              _open(Uri(scheme: 'tel', path: _phone)),
                          icon: const Icon(Icons.call),
                          label: const Text('اتصل بينا')),
                    if (_email.isNotEmpty)
                      TextButton.icon(
                          onPressed: () => _open(Uri.parse(
                              'mailto:$_email?subject=${Uri.encodeComponent('مشكلة من تطبيق خبير الصيانة')}')),
                          icon: const Icon(Icons.email),
                          label: const Text('ابعت ميل')),
                  ]),
            if (_image != null)
              InputChip(
                  label: const Text('صورة مرفقة'),
                  onDeleted: () => setState(() => _image = null)),
            Row(children: [
              IconButton(
                  tooltip: 'صوّر',
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera)),
              IconButton(
                  tooltip: 'من المعرض',
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.image)),
              Expanded(
                  child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      decoration:
                          const InputDecoration(hintText: 'اوصف العطل...'))),
              IconButton(
                  tooltip: 'إرسال',
                  onPressed: _busy ? null : _send,
                  icon: const Icon(Icons.send)),
            ]),
          ]),
        ),
      ),
    );
  }
}
