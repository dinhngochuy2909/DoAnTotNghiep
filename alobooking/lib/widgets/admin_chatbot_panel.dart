import 'package:flutter/material.dart';
import '../services/ai/chatbot_config.dart';
import '../services/ai/gemini_service.dart';
import 'admin_ui.dart';

/// Mục "Trợ lý AI" của trang quản trị: chọn model Gemini cho chatbot, thử trước khi lưu, chỉnh cách trả lời.
/// Khóa API không nằm ở đây (máy chủ trung gian giữ), nên trang này không nhập và không hiện khóa.
class AdminChatbotPanel extends StatefulWidget {
  const AdminChatbotPanel({super.key});

  @override
  State<AdminChatbotPanel> createState() => _AdminChatbotPanelState();
}

class _AdminChatbotPanelState extends State<AdminChatbotPanel> {
  ChatbotConfig _saved = const ChatbotConfig();
  ChatbotConfig _draft = const ChatbotConfig();
  final _extra = TextEditingController();

  /// null: chưa lấy được danh sách từ Google, khi đó hiện các model mặc định.
  List<GeminiModel>? _models;
  bool _loading = true, _loadFailed = false, _listing = false, _testing = false, _saving = false;

  /// Kết quả lần thử gần nhất, gắn với đúng model đã thử.
  ({String model, bool ok, String message})? _test;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    final config = await ChatbotConfig.load();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _loadFailed = config == null;
      if (config != null) {
        _saved = _draft = config;
        _extra.text = config.extraInstructions;
      }
    });
    if (config != null) await _listModels();
  }

  Future<void> _listModels() async {
    setState(() => _listing = true);
    final models = await GeminiService.listModels();
    if (!mounted) return;
    setState(() {
      _listing = false;
      _models = models;
    });
  }

  /// Model thật sự được gọi đầu tiên với lựa chọn đang chỉnh.
  String get _chosen => _draft.model.isEmpty ? GeminiService.models.first : _draft.model;

  Future<void> _runTest() async {
    final model = _chosen;
    setState(() {
      _testing = true;
      _test = null;
    });
    final r = await GeminiService.testModel(model, _draft);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _test = (model: model, ok: r.ok, message: r.message);
    });
  }

  Future<void> _save() async {
    final changedModel = _draft.model.isNotEmpty && _draft.model != _saved.model;
    if (changedModel && !(_test?.model == _draft.model && _test!.ok)) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Model chưa thử thành công'),
          content: Text('${_draft.model} chưa được thử thành công. Nếu model lỗi, khách phải chờ rồi chatbot mới chuyển sang bản dự phòng.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Quay lại')),
            TextButton(key: const ValueKey('chatbot-save-anyway'), onPressed: () => Navigator.pop(context, true), child: const Text('Vẫn lưu')),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    final next = _draft;
    setState(() => _saving = true);
    final ok = await ChatbotConfig.save(next);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _saved = next;
        GeminiService.config = next;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Đã lưu cấu hình trợ lý AI.' : 'Không lưu được. Kiểm tra mạng và quyền quản trị rồi thử lại.'),
      backgroundColor: ok ? AdminUi.success : AdminUi.danger,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AdminUi.accent));
    if (_loadFailed) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const EmptyHint(icon: Icons.cloud_off_rounded, text: 'Không đọc được cấu hình trợ lý. Kiểm tra mạng rồi thử lại.'),
          OutlinedButton(key: const ValueKey('chatbot-retry'), onPressed: _load, child: const Text('Thử lại')),
        ]),
      );
    }
    return LayoutBuilder(builder: (context, c) {
      return SingleChildScrollView(
        padding: EdgeInsets.all(c.maxWidth >= 760 ? 24 : 16),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _modelCard(),
                const SizedBox(height: 16),
                _styleCard(),
                const SizedBox(height: 16),
                _saveRow(),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _modelCard() {
    final listed = _models?.map((m) => m.id).toList() ?? GeminiService.models;
    final choices = <String>['', ...listed, if (_draft.model.isNotEmpty && !listed.contains(_draft.model)) _draft.model];
    final fallback = GeminiService.models.where((m) => m != _chosen).join(' → ');
    final test = _test?.model == _chosen ? _test : null;

    return AdminCard(
      title: 'Mô hình trả lời',
      subtitle: 'Khóa Gemini nằm ở máy chủ nên không nhập và không hiện ở trang này.',
      trailing: StatusPill(_saved.useModel ? 'Đang dùng Gemini' : 'Đang tắt Gemini', _saved.useModel ? AdminUi.success : AdminUi.warn),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Material trong suốt để hiệu ứng bấm không bị nền của thẻ che
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const ValueKey('chatbot-use-model'),
              contentPadding: EdgeInsets.zero,
              value: _draft.useModel,
              onChanged: (v) => setState(() => _draft = _draft.copyWith(useModel: v)),
              title: const Text('Dùng Gemini để trả lời', style: AdminUi.title),
              subtitle: const Text('Tắt thì chatbot chỉ trình bày dữ liệu sân tìm được, không gọi Gemini.', style: AdminUi.subtitle),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: AdminUi.card(color: AdminUi.surfaceAlt),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('chatbot-model'),
                      isExpanded: true,
                      dropdownColor: AdminUi.surfaceAlt,
                      value: _draft.model,
                      items: [
                        for (final id in choices)
                          DropdownMenuItem(
                            value: id,
                            child: Text(
                              id.isEmpty
                                  ? 'Mặc định (${GeminiService.models.first})'
                                  : id.endsWith('-latest')
                                      ? '$id  ·  luôn là bản mới nhất'
                                      : id,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AdminUi.text, fontSize: 13.5),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _draft = _draft.copyWith(model: v)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('chatbot-reload-models'),
                tooltip: 'Tải lại danh sách model',
                onPressed: _listing ? null : _listModels,
                icon: _listing
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AdminUi.accent))
                    : const Icon(Icons.refresh_rounded, color: AdminUi.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _models != null
                ? 'Có ${_models!.length} model trò chuyện, bản mới đứng trước. Bản Pro và vài bản mới nhất thường phải bật thanh toán, nên bấm Thử trước khi lưu.'
                : _listing
                    ? 'Đang lấy danh sách model từ Google...'
                    : 'Chưa lấy được danh sách model từ Google, đang hiện các model mặc định. Bấm nút làm mới để thử lại.',
            style: AdminUi.caption,
          ),
          const SizedBox(height: 4),
          Text('Dự phòng khi model chọn lỗi hoặc quá tải: $fallback', style: AdminUi.caption),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            key: const ValueKey('chatbot-test'),
            onPressed: _testing ? null : _runTest,
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: Text(_testing ? 'Đang thử...' : 'Thử model này'),
          ),
          if (test != null) ...[
            const SizedBox(height: 10),
            Container(
              key: const ValueKey('chatbot-test-result'),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: AdminUi.card(color: AdminUi.surfaceAlt, borderColor: test.ok ? AdminUi.success : AdminUi.danger),
              child: Text(test.message, maxLines: 8, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminUi.text, fontSize: 12.5, height: 1.5)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _styleCard() {
    return AdminCard(
      title: 'Cách trả lời',
      subtitle: 'Chatbot vẫn chỉ trả lời chuyện sân; các mục dưới đây không đổi được quy tắc đó.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Độ tự do khi viết: ${_draft.temperature.toStringAsFixed(1)}', style: AdminUi.title),
          Slider(
            key: const ValueKey('chatbot-temperature'),
            value: _draft.temperature,
            divisions: 10,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(temperature: (v * 10).round() / 10)),
          ),
          const Text('Thấp: bám sát dữ liệu, ít bịa. Cao: câu chữ tự nhiên hơn.', style: AdminUi.caption),
          const SizedBox(height: 16),
          Text('Độ dài tối đa mỗi câu trả lời: ${_draft.maxOutputTokens} token', style: AdminUi.title),
          Slider(
            key: const ValueKey('chatbot-max-tokens'),
            value: _draft.maxOutputTokens.toDouble(),
            min: ChatbotConfig.minTokens.toDouble(),
            max: ChatbotConfig.maxTokens.toDouble(),
            divisions: (ChatbotConfig.maxTokens - ChatbotConfig.minTokens) ~/ 500,
            onChanged: (v) => setState(() => _draft = _draft.copyWith(maxOutputTokens: v.round())),
          ),
          const Text('Model có "suy nghĩ" tính cả phần đó vào độ dài; câu trả lời bị cụt thì tăng lên.', style: AdminUi.caption),
          const SizedBox(height: 16),
          const Text('Hướng dẫn thêm cho trợ lý', style: AdminUi.title),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('chatbot-extra'),
            controller: _extra,
            minLines: 3,
            maxLines: 6,
            maxLength: ChatbotConfig.maxExtraLength,
            style: const TextStyle(color: AdminUi.text, fontSize: 13),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Ví dụ: xưng "mình", gọi khách là "bạn"; cuối tuần nhắc khách đặt trước một ngày.',
              hintStyle: TextStyle(color: AdminUi.faint, fontSize: 12.5),
            ),
            onChanged: (v) => setState(() => _draft = _draft.copyWith(extraInstructions: v.trim())),
          ),
        ],
      ),
    );
  }

  Widget _saveRow() {
    final dirty = !_draft.sameAs(_saved);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ElevatedButton.icon(
          key: const ValueKey('chatbot-save'),
          onPressed: dirty && !_saving ? _save : null,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(_saving ? 'Đang lưu...' : 'Lưu cấu hình'),
          style: ElevatedButton.styleFrom(backgroundColor: AdminUi.accent, foregroundColor: Colors.white),
        ),
        TextButton(
          key: const ValueKey('chatbot-reset'),
          onPressed: () => setState(() {
            _draft = const ChatbotConfig();
            _extra.clear();
          }),
          child: const Text('Về mặc định'),
        ),
        Text(dirty ? 'Có thay đổi chưa lưu.' : 'Áp dụng cho lần mở chatbot tiếp theo.', style: AdminUi.caption),
      ],
    );
  }
}
