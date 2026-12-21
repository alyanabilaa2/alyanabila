import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final list = app.notifications;
        return Scaffold(
          appBar: AppBar(
            leading: const BackChevron(),
            title: const Text('Notifikasi'),
            actions: [
              if (list.isNotEmpty)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'read') app.markAllRead();
                    if (v == 'clear') {
                      final ok = await confirmDialog(context,
                          title: 'Hapus semua notifikasi?',
                          message: 'Semua notifikasi akan dihapus.');
                      if (ok) app.clearNotifs();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                        value: 'read', child: Text('Tandai semua dibaca')),
                    PopupMenuItem(value: 'clear', child: Text('Hapus semua')),
                  ],
                ),
            ],
          ),
          body: list.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'Tidak ada notifikasi',
                  subtitle: 'Info pesanan & promo akan muncul di sini.')
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const Divider(indent: 72, height: 1),
                  itemBuilder: (c, i) {
                    final n = list[i];
                    return Dismissible(
                      key: ValueKey('n-${n.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: AppColors.danger,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete_outline,
                            color: Colors.white),
                      ),
                      onDismissed: (_) => app.deleteNotif(n),
                      child: ListTile(
                        tileColor: n.read ? null : const Color(0xFFF7F7F7),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 6),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.black,
                          child: Icon(
                              n.title.toLowerCase().contains('pesanan')
                                  ? Icons.local_shipping_outlined
                                  : Icons.notifications_none,
                              color: Colors.white,
                              size: 20),
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight:
                                    n.read ? FontWeight.w500 : FontWeight.w700,
                                fontSize: 14)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text('${n.body}\n${fmtDate(n.createdAt)}',
                              style: const TextStyle(
                                  fontSize: 12.5, height: 1.4)),
                        ),
                        isThreeLine: true,
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
