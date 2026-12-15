// =============================================================================
//  properties_page.dart – property list and the add / edit form
//  Photos are uploaded to Cloudinary; only the returned URL is saved.
// =============================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core.dart';
import '../models.dart';
import '../store.dart';

class PropertiesPage extends StatefulWidget {
  const PropertiesPage({super.key});
  @override
  State<PropertiesPage> createState() => _PropertiesPageState();
}

class _PropertiesPageState extends State<PropertiesPage> {
  String _q = '';
  String _filter = 'All';

  Future<void> _delete(AdminProperty p) async {
    final ok = await confirm(context, 'Delete property?', '"${p.name}" will be removed from your listings.', yes: 'Delete', danger: true);
    if (!ok || !mounted) return;
    await store.deleteProperty(p);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black,
        width: 420,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text('"${p.name}" deleted'),
        action: SnackBarAction(label: 'UNDO', textColor: Colors.white, onPressed: () => store.restoreProperty(p)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.properties.where((p) {
          final okF = _filter == 'All' || p.status.label == _filter;
          final q = _q.trim().toLowerCase();
          final okQ = q.isEmpty || '${p.name} ${p.location}'.toLowerCase().contains(q);
          return okF && okQ;
        }).toList();
        return LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth - 44;
          final cols = w >= 1100 ? 3 : w >= 640 ? 2 : 1;
          final cardW = (math.min(w, 1320) - 20 * (cols - 1)) / cols;
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 110),
            children: [
              PageBody(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  PageTitle('Properties', '${store.properties.length} listings in total'),
                  SearchField(hint: 'Search by name or location', onChanged: (v) => setState(() => _q = v)),
                  const SizedBox(height: 14),
                  FilterChips(options: const ['All', 'Active', 'Pending', 'Sold', 'Draft'], value: _filter, onChanged: (v) => setState(() => _filter = v)),
                  const SizedBox(height: 20),
                  if (list.isEmpty)
                    const EmptyBox(Icons.apartment_outlined, 'No properties found')
                  else
                    Wrap(spacing: 20, runSpacing: 20, children: [
                      for (final p in list)
                        SizedBox(
                          width: cardW,
                          child: AdminPropertyCard(p, onEdit: () => openPropertyForm(context, existing: p), onDelete: () => _delete(p)),
                        ),
                    ]),
                ]),
              ),
            ],
          );
        });
      },
    );
  }
}

class AdminPropertyCard extends StatelessWidget {
  const AdminPropertyCard(this.p, {super.key, required this.onEdit, required this.onDelete});
  final AdminProperty p;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(fit: StackFit.expand, children: [
              adminImage(p.image),
              Positioned(top: 10, left: 10, child: Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: wh(0.92), borderRadius: BorderRadius.circular(20)), child: StatusPill(p.status.label, p.status.color))),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 15, color: kMuted),
              const SizedBox(width: 3),
              Expanded(child: Text(p.location, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 13))),
            ]),
            const SizedBox(height: 8),
            Text('${p.beds} Bed • ${p.baths} Bath • ${p.area} sqft', style: const TextStyle(color: kMuted, fontSize: 12.5)),
            const SizedBox(height: 12),
            Text(money(p.price), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kInk,
                    side: const BorderSide(color: kLine),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kRed,
                    side: BorderSide(color: kRed.withAlpha(90)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

void openPropertyForm(BuildContext context, {AdminProperty? existing}) {
  Navigator.of(context).push(PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, __, ___) => PropertyFormPage(existing: existing),
    transitionsBuilder: (_, a, __, child) => FadeTransition(
      opacity: a,
      child: SlideTransition(position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
    ),
  ));
}

/// Add / Edit property (saved in Firestore, photo stored on Cloudinary).
class PropertyFormPage extends StatefulWidget {
  const PropertyFormPage({super.key, this.existing});
  final AdminProperty? existing;
  @override
  State<PropertyFormPage> createState() => _PropertyFormPageState();
}

class _PropertyFormPageState extends State<PropertyFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _location = TextEditingController(text: widget.existing?.location ?? '');
  late final _price = TextEditingController(text: widget.existing?.price.toString() ?? '');
  late final _beds = TextEditingController(text: (widget.existing?.beds ?? 3).toString());
  late final _baths = TextEditingController(text: (widget.existing?.baths ?? 2).toString());
  late final _area = TextEditingController(text: (widget.existing?.area ?? 2000).toString());
  late final _desc = TextEditingController(text: widget.existing?.description ?? '');
  late final _video = TextEditingController(text: widget.existing?.video ?? '');
  late PStatus _status = widget.existing?.status ?? PStatus.draft;
  late String _listingType = widget.existing?.listingType ?? kListingTypes.first;
  late String _image = widget.existing?.image ?? ''; // Cloudinary URL
  bool _uploading = false, _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _location, _price, _beds, _baths, _area, _desc, _video]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
  String? _num(String? v) => (int.tryParse((v ?? '').trim()) == null) ? 'Enter a number' : null;

  /// Pick a photo, upload it to Cloudinary, keep the returned URL.
  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2000, imageQuality: 85);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final url = await store.uploadPhoto(await file.readAsBytes(), file.name);
      if (!mounted) return;
      setState(() => _image = url);
    } catch (e) {
      if (mounted) snack(context, 'Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false) || _saving || _uploading) return;
    if (_image.isEmpty) {
      snack(context, 'Please upload a photo first');
      return;
    }
    setState(() => _saving = true);
    final e = widget.existing;
    try {
      await store.saveProperty(AdminProperty(
        id: e?.id ?? '',
        name: _name.text.trim(),
        location: _location.text.trim(),
        price: int.parse(_price.text.trim()),
        status: _status,
        listingType: _listingType,
        image: _image,
        video: _video.text.trim(),
        beds: int.parse(_beds.text.trim()),
        baths: int.parse(_baths.text.trim()),
        area: int.parse(_area.text.trim()),
        description: _desc.text.trim(),
        createdAt: e?.createdAt,
        soldAt: e?.soldAt,
      ));
    } catch (err) {
      if (!mounted) return;
      setState(() => _saving = false);
      snack(context, 'Could not save: $err');
      return;
    }
    if (!mounted) return;
    final m = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    m.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.black,
      width: 420,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Text(e == null ? 'Property added ✓' : 'Property updated ✓'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        surfaceTintColor: kBg,
        title: Text(editing ? 'Edit property' : 'Add property', style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(onPressed: _save, style: blackBtn(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)), icon: const Icon(Icons.check, size: 18), label: const Text('Save')),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 40),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AdminCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Photo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('Upload a photo – it is stored on Cloudinary', style: TextStyle(color: kMuted, fontSize: 13)),
                    const SizedBox(height: 14),
                    Row(children: [
                      Container(
                        width: 160,
                        height: 100,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
                        child: _uploading
                            ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black))
                            : _image.isEmpty
                                ? const Icon(Icons.image_outlined, size: 34, color: kMuted)
                                : adminImage(_image),
                      ),
                      const SizedBox(width: 14),
                      OutlinedButton.icon(
                        onPressed: _uploading ? null : _pickPhoto,
                        icon: const Icon(Icons.upload_outlined, size: 18),
                        label: Text(_image.isEmpty ? 'Upload photo' : 'Change photo'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: kInk,
                          side: const BorderSide(color: kLine),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(height: 16),
                AdminCard(
                  child: Column(children: [
                    TextFormField(controller: _name, decoration: fieldDec('Property name', icon: Icons.apartment_outlined), validator: _req),
                    const SizedBox(height: 14),
                    TextFormField(controller: _location, decoration: fieldDec('Location', icon: Icons.location_on_outlined), validator: _req),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _listingType,
                      decoration: fieldDec('Listing type', icon: Icons.sell_outlined),
                      items: [for (final t in kListingTypes) DropdownMenuItem(value: t, child: Text(t))],
                      onChanged: (v) => setState(() => _listingType = v ?? _listingType),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: TextFormField(controller: _price, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: fieldDec('Price (\$)', icon: Icons.attach_money), validator: _num)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: DropdownButtonFormField<PStatus>(
                          value: _status,
                          decoration: fieldDec('Status', icon: Icons.flag_outlined),
                          items: [for (final s in PStatus.values) DropdownMenuItem(value: s, child: Text(s.label))],
                          onChanged: (v) => setState(() => _status = v ?? _status),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: TextFormField(controller: _beds, keyboardType: TextInputType.number, decoration: fieldDec('Beds'), validator: _num)),
                      const SizedBox(width: 12),
                      Expanded(child: TextFormField(controller: _baths, keyboardType: TextInputType.number, decoration: fieldDec('Baths'), validator: _num)),
                      const SizedBox(width: 12),
                      Expanded(child: TextFormField(controller: _area, keyboardType: TextInputType.number, decoration: fieldDec('Area (sqft)'), validator: _num)),
                    ]),
                    const SizedBox(height: 14),
                    TextFormField(controller: _video, keyboardType: TextInputType.url, decoration: fieldDec('Video URL (optional)', icon: Icons.videocam_outlined)),
                    const SizedBox(height: 14),
                    TextFormField(controller: _desc, minLines: 3, maxLines: 5, decoration: fieldDec('Description', icon: Icons.notes_outlined)),
                  ]),
                ),
                const SizedBox(height: 22),
                SizedBox(width: double.infinity, height: 56, child: ElevatedButton(onPressed: _save, style: blackBtn(), child: Text(editing ? 'Save changes' : 'Add property'))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
