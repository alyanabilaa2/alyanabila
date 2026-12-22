import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'data/app_state.dart';
import 'theme.dart';
import 'widgets.dart';

/// Foto profil akun yang sedang masuk; huruf awal nama bila belum ada foto.
class UserAvatar extends StatelessWidget {
  final double size;
  const UserAvatar({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final url = app.avatarUrl;
    final name = app.isGuest ? 'Tamu' : app.userName;
    final initial = Center(
      child: Text(name.isEmpty ? 'A' : name[0].toUpperCase(),
          style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.38,
              fontWeight: FontWeight.w600)),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient:
            LinearGradient(colors: [Color(0xFF3A3A3A), Color(0xFF111111)]),
      ),
      child: url.isEmpty
          ? initial
          : Image.network(url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => initial),
    );
  }
}

/// Foto profil yang bisa dipencet untuk diganti (galeri / kamera / hapus).
class EditableAvatar extends StatefulWidget {
  final double size;
  const EditableAvatar({super.key, this.size = 72});
  @override
  State<EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends State<EditableAvatar> {
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    if (app.isGuest || !app.loggedIn) {
      toast(context, 'Masuk ke akunmu dulu untuk mengganti foto');
      return;
    }
    final pick = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Foto Profil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                onTap: () => Navigator.pop(c, 'galeri'),
              ),
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Ambil dari Kamera'),
                  onTap: () => Navigator.pop(c, 'kamera'),
                ),
              if (app.avatarUrl.isNotEmpty)
                ListTile(
                  leading:
                      const Icon(Icons.delete_outline, color: AppColors.danger),
                  title: const Text('Hapus Foto',
                      style: TextStyle(color: AppColors.danger)),
                  onTap: () => Navigator.pop(c, 'hapus'),
                ),
            ],
          ),
        ),
      ),
    );
    if (pick == null || !mounted) return;
    String? err;
    try {
      if (pick == 'hapus') {
        setState(() => _busy = true);
        err = await app.changeAvatar(null);
      } else {
        final f = await ImagePicker().pickImage(
            source:
                pick == 'kamera' ? ImageSource.camera : ImageSource.gallery,
            maxWidth: 600,
            maxHeight: 600,
            imageQuality: 80);
        if (f == null || !mounted) return;
        setState(() => _busy = true);
        err = await app.changeAvatar(await f.readAsBytes());
      }
    } catch (_) {
      err = 'Foto tidak bisa dibuka';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    toast(
        context,
        err ??
            (pick == 'hapus' ? 'Foto profil dihapus' : 'Foto profil diganti'));
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Ganti Foto Profil',
      child: GestureDetector(
        onTap: _open,
        child: Stack(
          children: [
            UserAvatar(size: widget.size),
            if (_busy)
              Positioned.fill(
                child: Container(
                  padding: EdgeInsets.all(widget.size * 0.32),
                  decoration: const BoxDecoration(
                      color: Colors.black45, shape: BoxShape.circle),
                  child: const CircularProgressIndicator(
                      strokeWidth: 2.2, color: Colors.white),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDDDDDD))),
                child: const Icon(Icons.photo_camera_outlined, size: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
