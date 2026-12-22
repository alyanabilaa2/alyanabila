import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Ekspedisi reguler yang bisa dipilih pembeli (tanpa layanan instan).
const kCouriers = [
  'JNE',
  'J&T Express',
  'SiCepat',
  'AnterAja',
  'Pos Indonesia',
  'Ninja Xpress',
];

const _presets = [
  'Paket diterima gudang asal',
  'Paket menuju kota tujuan',
  'Paket tiba di kota tujuan',
  'Kurir menuju alamat pembeli',
];

RoundedRectangleBorder get _sheetBtn =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

/// Form kirim paket (penjual). Mengembalikan true bila berhasil dikirim.
Future<bool> showShipForm(BuildContext context, ShopOrder o) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ShipForm(order: o),
  );
  return r ?? false;
}

class _ShipForm extends StatefulWidget {
  final ShopOrder order;
  const _ShipForm({required this.order});
  @override
  State<_ShipForm> createState() => _ShipFormState();
}

class _ShipFormState extends State<_ShipForm> {
  final _form = GlobalKey<FormState>();
  late final _old = app.shipments[widget.order.id];
  late final _resi = TextEditingController(text: _old?.resi ?? '');

  /// Kurir pilihan pembeli tidak bisa diganti penjual.
  late final bool _locked = (_old?.courier ?? '').isNotEmpty;
  late String _courier = _locked ? _old!.courier : kCouriers.first;
  bool _busy = false;

  @override
  void dispose() {
    _resi.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final err = await app.shipOrder(widget.order, _courier, _resi.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kirim Paket',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('${widget.order.code} • ${widget.order.name}',
                  style: const TextStyle(color: AppColors.sub)),
              const SizedBox(height: 18),
              if (_locked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.field,
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_courier,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            const Text('Kurir pilihan pembeli',
                                style: TextStyle(
                                    fontSize: 12, color: AppColors.sub)),
                          ],
                        ),
                      ),
                      const Icon(Icons.lock_outline,
                          size: 18, color: AppColors.sub),
                    ],
                  ),
                )
              else
              DropdownButtonFormField<String>(
                initialValue: _courier,
                decoration: const InputDecoration(labelText: 'Kurir'),
                dropdownColor: Colors.white,
                items: [
                  for (final k in kCouriers)
                    DropdownMenuItem(value: k, child: Text(k)),
                ],
                onChanged: (v) => _courier = v ?? _courier,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _resi,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                    labelText:
                        _locked ? 'Nomor Resi $_courier' : 'Nomor Resi'),
                validator: (v) => (v ?? '').trim().length < 5
                    ? 'Nomor resi minimal 5 karakter'
                    : null,
              ),
              const SizedBox(height: 20),
              BlackButton(
                  label: 'Kirim Sekarang',
                  icon: Icons.local_shipping_outlined,
                  busy: _busy,
                  onTap: _save),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lacak paket: kurir, resi, dan riwayat perjalanan (pembeli & penjual).
class TrackingScreen extends StatelessWidget {
  final ShopOrder order;
  const TrackingScreen({super.key, required this.order});

  Future<void> _received(BuildContext context, ShopOrder o) async {
    final ok = await confirmDialog(context,
        title: 'Paket sudah diterima?',
        message: 'Pesanan ${o.code} akan ditandai Selesai.',
        ok: 'Sudah Diterima',
        danger: false);
    if (!ok) return;
    await app.setOrderStatus(o, 'Selesai');
    if (context.mounted) toast(context, 'Terima kasih! Pesanan selesai');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final o = app.orders
            .firstWhere((x) => x.code == order.code, orElse: () => order);
        final s = app.shipments[o.id];
        final events = [
          TrackEvent(o.createdAt, 'Pesanan dibuat', ''),
          ...?s?.events,
        ].reversed.toList();
        final sending = o.status == 'Dikirim';
        return Scaffold(
          appBar: AppBar(
              leading: const BackChevron(), title: const Text('Lacak Paket')),
          bottomNavigationBar: !sending
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: app.isSeller
                        ? BlackButton(
                            label: 'Tambah Update',
                            icon: Icons.add_location_alt_outlined,
                            onTap: () => showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                builder: (_) => _UpdateForm(order: o)))
                        : BlackButton(
                            label: 'Paket Sudah Diterima',
                            icon: Icons.check,
                            onTap: () => _received(context, o)),
                  ),
                ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: AppColors.black,
                    borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined,
                            color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              s == null || s.courier.isEmpty
                                  ? 'Kurir belum diisi'
                                  : s.courier,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700)),
                        ),
                        Text(o.status,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                    if (s != null && s.resi.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text('Nomor Resi',
                          style:
                              TextStyle(color: Colors.white60, fontSize: 12)),
                      Row(
                        children: [
                          Expanded(
                            child: Text(s.resi,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                            tooltip: 'Salin Resi',
                            icon: const Icon(Icons.copy_rounded,
                                color: Colors.white, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: s.resi));
                              toast(context, 'Nomor resi disalin');
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text('${o.code} • ${o.itemCount} item\n${o.address}',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 12.5, height: 1.5)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Perjalanan Paket',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              for (int i = 0; i < events.length; i++)
                _Event(events[i],
                    latest: i == 0, last: i == events.length - 1),
            ],
          ),
        );
      },
    );
  }
}

class _Event extends StatelessWidget {
  final TrackEvent e;
  final bool latest;
  final bool last;
  const _Event(this.e, {required this.latest, required this.last});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 3),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: latest ? AppColors.black : Colors.white,
                    border: Border.all(
                        color: latest
                            ? AppColors.black
                            : const Color(0xFFBDBDBD),
                        width: 2),
                  ),
                ),
                if (!last)
                  Expanded(
                      child: Container(
                          width: 2, color: const Color(0xFFE0E0E0))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title,
                      style: TextStyle(
                          fontWeight:
                              latest ? FontWeight.w700 : FontWeight.w500)),
                  if (e.note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(e.note,
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFF555555))),
                  ],
                  const SizedBox(height: 2),
                  Text(fmtDate(e.time),
                      style:
                          const TextStyle(fontSize: 12, color: AppColors.sub)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Penjual menambah titik perjalanan paket.
class _UpdateForm extends StatefulWidget {
  final ShopOrder order;
  const _UpdateForm({required this.order});
  @override
  State<_UpdateForm> createState() => _UpdateFormState();
}

class _UpdateFormState extends State<_UpdateForm> {
  final _note = TextEditingController();
  String _title = _presets.first;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final err = await app.addTracking(widget.order, _title, _note.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      toast(context, err);
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Update Perjalanan',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            for (final p in _presets)
              ListTile(
                contentPadding: EdgeInsets.zero,
                shape: _sheetBtn,
                visualDensity: VisualDensity.compact,
                onTap: () => setState(() => _title = p),
                leading: Icon(
                    _title == p
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _title == p ? AppColors.black : AppColors.muted),
                title: Text(p, style: const TextStyle(fontSize: 14.5)),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Lokasi (opsional)', hintText: 'cth. Bandung'),
            ),
            const SizedBox(height: 18),
            BlackButton(label: 'Simpan Update', busy: _busy, onTap: _save),
          ],
        ),
      ),
    );
  }
}
