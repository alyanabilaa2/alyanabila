import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

String _time(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  final now = DateTime.now();
  final hm =
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  if (d.year == now.year && d.month == now.month && d.day == now.day) {
    return hm;
  }
  return '${d.day}/${d.month} $hm';
}

/// Konfirmasi lalu hapus seluruh chat di sisi pengguna ini.
Future<bool> confirmDeleteThread(
    BuildContext context, String thread, String name) async {
  final ok = await confirmDialog(context,
      title: 'Hapus chat?',
      message:
          'Semua pesan dengan $name akan dihapus dari akunmu. $name masih bisa melihatnya.');
  if (!ok) return false;
  final err = await app.deleteThread(thread);
  if (context.mounted) toast(context, err ?? 'Chat dihapus');
  return err == null;
}

/// Buka chat sesuai peran: pembeli langsung ke penjual, penjual ke daftar pesan.
void openChat(BuildContext context, {String? draft}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => app.isSeller
          ? const ChatListScreen()
          : ChatScreen(thread: app.ownerKey, draft: draft),
    ),
  );
}

/// Ikon chat dengan jumlah pesan belum dibaca.
class ChatIconButton extends StatelessWidget {
  final String? draft;
  const ChatIconButton({super.key, this.draft});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) => Stack(
        children: [
          IconButton(
            tooltip: app.isSeller ? 'Pesan Pembeli' : 'Chat Penjual',
            onPressed: () => openChat(context, draft: draft),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 24),
          ),
          if (app.unreadChat > 0)
            Positioned(
              right: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.all(3.5),
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                decoration: const BoxDecoration(
                    color: AppColors.danger, shape: BoxShape.circle),
                child: Text('${app.unreadChat}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================ DAFTAR PESAN (PENJUAL) ============================
class ChatListScreen extends StatefulWidget {
  final bool embedded;
  const ChatListScreen({super.key, this.embedded = false});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  @override
  void initState() {
    super.initState();
    // Setelah frame pertama, supaya tidak memicu rebuild saat layar dibangun.
    WidgetsBinding.instance.addPostFrameCallback((_) => app.loadMessages());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: widget.embedded ? null : const BackChevron(),
          title: const Text('Pesan Pembeli')),
      body: ListenableBuilder(
        listenable: app,
        builder: (context, _) {
          final list = app.threads;
          if (list.isEmpty) {
            return const EmptyState(
                icon: Icons.forum_outlined,
                title: 'Belum ada pesan',
                subtitle:
                    'Pesan dari pembeli akan muncul di sini secara langsung.');
          }
          return RefreshIndicator(
            color: AppColors.black,
            onRefresh: app.loadMessages,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(indent: 76, height: 1),
              itemBuilder: (c, i) {
                final t = list[i];
                return Dismissible(
                  key: ValueKey('chat-${t.thread}-${t.last.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    await confirmDeleteThread(context, t.thread, t.buyerName);
                    return false; // daftar diperbarui dari data terbaru
                  },
                  background: Container(
                    color: AppColors.danger,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child:
                        const Icon(Icons.delete_outline, color: Colors.white),
                  ),
                  child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  onLongPress: () =>
                      confirmDeleteThread(context, t.thread, t.buyerName),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ChatScreen(
                              thread: t.thread, title: t.buyerName))),
                  leading: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.black,
                    child: Text(
                        t.buyerName.isEmpty
                            ? 'P'
                            : t.buyerName[0].toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                  title: Text(t.buyerName,
                      style: TextStyle(
                          fontWeight:
                              t.unread > 0 ? FontWeight.w700 : FontWeight.w500)),
                  subtitle: Text(
                      '${t.last.sender == 'penjual' ? 'Kamu: ' : ''}${t.last.body}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_time(t.last.createdAt),
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.sub)),
                      const SizedBox(height: 4),
                      if (t.unread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                              color: AppColors.black,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('${t.unread}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        ),
                    ],
                  ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ============================ RUANG CHAT ============================
class ChatScreen extends StatefulWidget {
  final String thread;
  final String? title;
  final String? draft;
  const ChatScreen({super.key, required this.thread, this.title, this.draft});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final _input = TextEditingController(text: widget.draft ?? '');
  final _scroll = ScrollController();
  bool _sending = false;
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => app
        .loadMessages()
        .then((_) => app.markThreadRead(widget.thread)));
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  Future<void> _deleteOne(ChatMessage m) async {
    final ok = await confirmDialog(context,
        title: 'Hapus pesan?',
        message: 'Pesan ini akan dihapus untuk kamu dan lawan bicara.');
    if (!ok) return;
    final err = await app.deleteMessage(m);
    if (mounted) toast(context, err ?? 'Pesan dihapus');
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty || _sending) return;
    setState(() => _sending = true);
    final err = await app.sendMessage(widget.thread, text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    _input.clear();
    _toBottom();
  }

  @override
  Widget build(BuildContext context) {
    final seller = app.isSeller;
    return Scaffold(
      appBar: AppBar(
        leading: const BackChevron(),
        actions: [
          IconButton(
            tooltip: 'Hapus Chat',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (app.threadMessages(widget.thread).isEmpty) {
                toast(context, 'Belum ada pesan untuk dihapus');
                return;
              }
              final nav = Navigator.of(context);
              final ok = await confirmDeleteThread(context, widget.thread,
                  app.isSeller ? (widget.title ?? 'pembeli') : 'penjual');
              if (ok && app.isSeller && mounted) nav.pop();
            },
          ),
        ],
        titleSpacing: 0,
        centerTitle: false,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.black,
              child: seller
                  ? Text(
                      (widget.title ?? 'P').isEmpty
                          ? 'P'
                          : widget.title![0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600))
                  : const AtLogo(
                      size: 16, color: Colors.white, showName: false),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(seller ? (widget.title ?? 'Pembeli') : 'Atlete Trend',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(seller ? 'Pembeli' : 'Penjual • biasanya membalas cepat',
                      style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.sub,
                          fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: app,
              builder: (context, _) {
                final msgs = app.threadMessages(widget.thread);
                if (msgs.length != _lastCount) {
                  _lastCount = msgs.length;
                  _toBottom();
                  WidgetsBinding.instance.addPostFrameCallback(
                      (_) => app.markThreadRead(widget.thread));
                }
                if (msgs.isEmpty) {
                  return EmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: seller ? 'Belum ada pesan' : 'Mulai percakapan',
                    subtitle: seller
                        ? 'Balas pesan pembeli di sini.'
                        : 'Tanyakan stok, ukuran, atau pesananmu langsung ke penjual.',
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  itemCount: msgs.length,
                  itemBuilder: (c, i) {
                    final m = msgs[i];
                    final mine = (m.sender == 'penjual') == seller;
                    return GestureDetector(
                      onLongPress: mine ? () => _deleteOne(m) : null,
                      child: _Bubble(m: m, mine: mine),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFEFEFEF))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide:
                                const BorderSide(color: AppColors.black)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Material(
                    color: AppColors.black,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _send,
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: _sending
                            ? const Padding(
                                padding: EdgeInsets.all(14),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded,
                                color: Colors.white, size: 20),
                      ),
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
}

class _Bubble extends StatelessWidget {
  final ChatMessage m;
  final bool mine;
  const _Bubble({required this.m, required this.mine});
  @override
  Widget build(BuildContext context) {
    final read = mine &&
        (m.sender == 'pembeli' ? m.readBySeller : m.readByBuyer);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: mine ? AppColors.black : AppColors.field,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(m.body,
                  style: TextStyle(
                      color: mine ? Colors.white : AppColors.text,
                      fontSize: 14,
                      height: 1.35)),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_time(m.createdAt),
                      style: TextStyle(
                          fontSize: 10.5,
                          color: mine ? Colors.white60 : AppColors.sub)),
                  if (mine) ...[
                    const SizedBox(width: 4),
                    Icon(read ? Icons.done_all : Icons.done,
                        size: 14,
                        color: read ? Colors.lightBlueAccent : Colors.white60),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
