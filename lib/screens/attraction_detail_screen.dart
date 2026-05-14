import 'package:flutter/material.dart';
import 'attraction_data.dart';
import '../services/gemini_service.dart';
import '../widgets/place_image.dart';

class AttractionDetailScreen extends StatefulWidget {
  final String attractionKey;
  const AttractionDetailScreen({super.key, required this.attractionKey});

  @override
  State<AttractionDetailScreen> createState() =>
      _AttractionDetailScreenState();
}

class _AttractionDetailScreenState extends State<AttractionDetailScreen> {
  String? _aiTip;
  bool _tipLoading = true;
  bool _tipExpanded = false;

  final List<Map<String, String>> _chatHistory = [];
  final TextEditingController _chatCtrl = TextEditingController();
  final ScrollController _chatScroll = ScrollController();
  bool _chatLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTip();
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  Future<void> _loadTip() async {
    final data = attractionData[widget.attractionKey];
    if (data == null) { setState(() => _tipLoading = false); return; }
    final name = data['title'] as String? ?? widget.attractionKey;
    try {
      final tip = await GeminiService.instance.getAttractionTip(name);
      if (mounted) setState(() { _aiTip = tip; _tipLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _tipLoading = false);
    }
  }

  Future<void> _sendChat(String msg) async {
    if (msg.trim().isEmpty) return;
    _chatCtrl.clear();
    final data = attractionData[widget.attractionKey];
    final name = data?['title'] as String? ?? widget.attractionKey;
    setState(() {
      _chatHistory.add({'role': 'user', 'content': msg});
      _chatLoading = true;
    });
    _scrollChat();
    try {
      final reply = await GeminiService.instance.chat(
        attractionName: name,
        history: _chatHistory.sublist(0, _chatHistory.length - 1),
        userMessage: msg,
      );
      if (mounted) {
        setState(() {
          _chatHistory.add({'role': 'assistant', 'content': reply});
          _chatLoading = false;
        });
        _scrollChat();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chatHistory.add({
            'role': 'assistant',
            'content': 'Sorry, could not get a response. Try again.'
          });
          _chatLoading = false;
        });
      }
    }
  }

  void _scrollChat() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(_chatScroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // KEY FIX: look up by key string, never by index
    final data = attractionData[widget.attractionKey];

    if (data == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attraction')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                Text(
                  'No data found for "${widget.attractionKey}".',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Valid keys: ${attractionData.keys.join(", ")}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final title = data['title'] as String;
    final image = data['image'] as String;
    final description = data['description'] as String;
    final thingsToDo = List<String>.from(data['thingsToDo'] as List);
    final ticketPrice = data['ticketPrice'] as String;
    final openingHours = data['openingHours'] as String;
    final tips = List<String>.from(data['tips'] as List);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Hero with auto-fetched image
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(title,
                  style: const TextStyle(
                      fontSize: 15,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)])),
              background: PlaceImage(
                placeName: title,
                fallbackAsset: image,
                fit: BoxFit.cover,
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick info
                  Wrap(
                    spacing: 8,
                    children: [
                      _InfoChip(
                          icon: Icons.confirmation_number_outlined,
                          text: ticketPrice.split('\n').first),
                      _InfoChip(
                          icon: Icons.access_time,
                          text: openingHours.split('\n').first),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Description
                  Text(description,
                      style:
                          const TextStyle(fontSize: 14, height: 1.65)),
                  const SizedBox(height: 20),

                  // AI Full Tip (Phase 6 expanded)
                  Row(
                    children: [
                      const Text('💡 AI Travel Guide',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      if (!_tipLoading && _aiTip != null)
                        TextButton(
                          onPressed: () =>
                              setState(() => _tipExpanded = !_tipExpanded),
                          child: Text(_tipExpanded ? 'Show less' : 'Show more'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1976D2).withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0xFF1976D2).withOpacity(0.2)),
                    ),
                    child: _tipLoading
                        ? const Row(children: [
                            SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2)),
                            SizedBox(width: 10),
                            Text('Fetching AI tips…',
                                style: TextStyle(color: Colors.grey)),
                          ])
                        : Text(
                            _aiTip ?? 'No tip available.',
                            maxLines: _tipExpanded ? null : 4,
                            overflow: _tipExpanded
                                ? null
                                : TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13,
                                height: 1.55,
                                fontStyle: FontStyle.italic),
                          ),
                  ),
                  const SizedBox(height: 20),

                  // Things to do
                  const Text('🗺️ Things To Do',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...thingsToDo.map((t) => _BulletItem(text: t)),
                  const SizedBox(height: 20),

                  // Local tips
                  const Text('📌 Local Tips',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...tips.asMap().entries.map(
                      (e) => _NumberedItem(number: e.key + 1, text: e.value)),
                  const SizedBox(height: 20),

                  // Ticket & hours
                  Row(children: [
                    Expanded(
                        child: _DetailCard(
                            icon: Icons.confirmation_number_outlined,
                            title: 'Tickets',
                            content: ticketPrice)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _DetailCard(
                            icon: Icons.access_time,
                            title: 'Hours',
                            content: openingHours)),
                  ]),
                  const SizedBox(height: 24),

                  // AI Chat
                  Text('🤖 Ask About $title',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_chatHistory.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Ask anything — best time, how to get there, what to pack…',
                        style: TextStyle(
                            color: Colors.grey[500], fontSize: 13),
                      ),
                    ),
                  if (_chatHistory.isNotEmpty)
                    SizedBox(
                      height: 240,
                      child: ListView.builder(
                        controller: _chatScroll,
                        itemCount:
                            _chatHistory.length + (_chatLoading ? 1 : 0),
                        itemBuilder: (ctx, i) {
                          if (i == _chatHistory.length) {
                            return const _TypingBubble();
                          }
                          final m = _chatHistory[i];
                          return _ChatBubble(
                              text: m['content']!,
                              isUser: m['role'] == 'user');
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextField(
                        controller: _chatCtrl,
                        onSubmitted: _sendChat,
                        decoration: InputDecoration(
                          hintText: 'Ask anything…',
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _chatLoading
                          ? null
                          : () => _sendChat(_chatCtrl.text),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _chatLoading
                              ? Colors.grey
                              : const Color(0xFF1976D2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.send,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoChip({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: const Color(0xFF1976D2).withOpacity(0.08),
            borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: const Color(0xFF1976D2)),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFF1976D2))),
        ]),
      );
}

class _BulletItem extends StatelessWidget {
  final String text;
  const _BulletItem({required this.text});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 14, height: 1.4))),
        ]),
      );
}

class _NumberedItem extends StatelessWidget {
  final int number;
  final String text;
  const _NumberedItem({required this.number, required this.text});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(right: 8, top: 1),
            decoration: BoxDecoration(
                color: const Color(0xFF1976D2),
                borderRadius: BorderRadius.circular(11)),
            child: Center(
                child: Text('$number',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold))),
          ),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 14, height: 1.4))),
        ]),
      );
}

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;
  const _DetailCard(
      {required this.icon, required this.title, required this.content});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.withOpacity(0.2)),
            borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 13, color: const Color(0xFF1976D2)),
            const SizedBox(width: 4),
            Text(title,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1976D2))),
          ]),
          const SizedBox(height: 6),
          Text(content,
              style: const TextStyle(fontSize: 13, height: 1.4)),
        ]),
      );
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  const _ChatBubble({required this.text, required this.isUser});
  @override
  Widget build(BuildContext context) => Align(
        alignment:
            isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
              color:
                  isUser ? const Color(0xFF1976D2) : Colors.grey[200],
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 16),
              )),
          child: Text(text,
              style: TextStyle(
                  fontSize: 13,
                  color: isUser ? Colors.white : Colors.black87,
                  height: 1.4)),
        ),
      );
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Text('Thinking…',
                style:
                    TextStyle(fontSize: 12, color: Colors.grey[600])),
          ]),
        ),
      );
}