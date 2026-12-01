import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../state/catalog_controller.dart';
import '../../state/notification_controller.dart';

class CreateReportScreen extends StatefulWidget {
  final Function(int) onNavigate;
  final bool initialIsLost;

  const CreateReportScreen({
    super.key,
    required this.onNavigate,
    this.initialIsLost = true,
  });

  @override
  State<CreateReportScreen> createState() => _CreateReportScreenState();
}

class _CreateReportScreenState extends State<CreateReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _spotController = TextEditingController();
  final _questionController = TextEditingController();
  final _picker = ImagePicker();

  late bool _isLostReport;
  int? _selectedCategoryId;
  int? _selectedLocationId;
  Uint8List? _pickedBytes;
  String? _pickedFilename;
  bool _isSubmitting = false;
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    _isLostReport = widget.initialIsLost;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _spotController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBytes = bytes;
        _pickedFilename = file.name.isNotEmpty ? file.name : 'barang.jpg';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e'), backgroundColor: const Color(0xFFDC2626)),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null || _selectedLocationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap pilih kategori barang dan lokasi gedung terlebih dahulu.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _fieldErrors = const {};
    });
    final catalog = context.read<CatalogController>();

    String? uploadedPhotoUrl;
    if (_pickedBytes != null) {
      try {
        uploadedPhotoUrl = await catalog.repository.uploadPhoto(
          filename: _pickedFilename ?? 'barang.jpg',
          bytes: _pickedBytes!,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengunggah foto: $e'), backgroundColor: const Color(0xFFDC2626)),
        );
        return;
      }
    }

    ({String? error, Map<String, String> fieldErrors, int matchesFound}) result;
    if (_isLostReport) {
      result = await catalog.submitLostItem(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        specificSpot: _spotController.text.trim(),
        categoryId: _selectedCategoryId!,
        locationId: _selectedLocationId!,
        photoUrl: uploadedPhotoUrl,
      );
    } else {
      result = await catalog.submitFoundItem(
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        specificSpot: _spotController.text.trim(),
        verificationQuestion: _questionController.text.trim().isNotEmpty
            ? _questionController.text.trim()
            : 'Sebutkan ciri khusus barang ini untuk verifikasi kepemilikan',
        categoryId: _selectedCategoryId!,
        locationId: _selectedLocationId!,
        photoUrl: uploadedPhotoUrl,
      );
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _fieldErrors = result.fieldErrors;
    });

    if (result.error == null) {
      context.read<NotificationController>().load();
      final matchText = result.matchesFound > 0
          ? ' Pencocokan otomatis menemukan ${result.matchesFound} kecocokan! Cek tab Notifikasi.'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (_isLostReport
                    ? 'Laporan barang hilang berhasil dipublikasikan!'
                    : 'Laporan barang temuan berhasil dicatat di beranda!') +
                matchText,
          ),
          backgroundColor: const Color(0xFF059669),
          duration: const Duration(seconds: 5),
        ),
      );
      _titleController.clear();
      _descController.clear();
      _spotController.clear();
      _questionController.clear();
      setState(() {
        _pickedBytes = null;
        _pickedFilename = null;
      });
      widget.onNavigate(0);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengirim laporan: ${result.error}'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogController>();
    final categories = catalog.categories;
    final locations = catalog.locations;

    final validCatId = categories.any((c) => c.id == _selectedCategoryId) ? _selectedCategoryId : null;
    final validLocId = locations.any((l) => l.id == _selectedLocationId) ? _selectedLocationId : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isLostReport ? 'Buat Laporan Barang Hilang' : 'Buat Laporan Barang Temuan',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Lengkapi detail dan foto barang agar pemilik lebih mudah mengenali barangnya.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),

              // Mode Selector Switch
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _isLostReport = true),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: _isLostReport ? const Color(0xFFDC2626) : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.search_off_rounded, size: 18, color: _isLostReport ? Colors.white : const Color(0xFF64748B)),
                              const SizedBox(width: 8),
                              Text(
                                'Saya Kehilangan Barang',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: _isLostReport ? Colors.white : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _isLostReport = false),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: !_isLostReport ? const Color(0xFF1E3A8A) : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.volunteer_activism_rounded, size: 18, color: !_isLostReport ? Colors.white : const Color(0xFF64748B)),
                              const SizedBox(width: 8),
                              Text(
                                'Saya Menemukan Barang',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: !_isLostReport ? Colors.white : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Form Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Upload Foto Barang Section
                      const Text('Foto Barang', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: _isSubmitting ? null : _pickPhoto,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 170,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _pickedBytes != null
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.memory(_pickedBytes!, fit: BoxFit.cover),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor: Colors.black54,
                                            child: IconButton(
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(Icons.edit, color: Colors.white, size: 16),
                                              onPressed: _pickPhoto,
                                              tooltip: 'Ganti Foto',
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          CircleAvatar(
                                            radius: 16,
                                            backgroundColor: Colors.red.withValues(alpha: 0.85),
                                            child: IconButton(
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(Icons.close, color: Colors.white, size: 16),
                                              onPressed: () => setState(() {
                                                _pickedBytes = null;
                                                _pickedFilename = null;
                                              }),
                                              tooltip: 'Hapus Foto',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined, size: 36, color: Color(0xFF3B5BDB)),
                                    SizedBox(height: 8),
                                    Text(
                                      'Klik untuk Upload Foto Barang',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Format JPG / PNG (Maks. 6 MB) — akan tampil di beranda',
                                      style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text('Nama / Judul Barang *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          hintText: _isLostReport
                              ? 'Contoh: Flashdisk Sandisk 64GB Merah Hitam'
                              : 'Contoh: Ditemukan Kunci Motor Honda Beat Gantungan Biru',
                          border: const OutlineInputBorder(),
                          errorText: _fieldErrors['title'],
                        ),
                        validator: (v) => (v == null || v.trim().length < 5) ? 'Judul barang minimal 5 karakter' : null,
                      ),
                      const SizedBox(height: 14),

                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Kategori Barang *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<int>(
                                  initialValue: validCatId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    border: OutlineInputBorder(),
                                    hintText: 'Pilih kategori',
                                  ),
                                  items: categories
                                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                                      .toList(),
                                  onChanged: (v) => setState(() => _selectedCategoryId = v),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Lokasi Gedung Kampus *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<int>(
                                  initialValue: validLocId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    border: OutlineInputBorder(),
                                    hintText: 'Pilih gedung',
                                  ),
                                  items: locations
                                      .map((l) => DropdownMenuItem(
                                            value: l.id,
                                            child: Text('${l.buildingName} (${l.campusArea})', overflow: TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(() => _selectedLocationId = v),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      Text(
                        _isLostReport ? 'Perkiraan Titik / Ruangan Hilang *' : 'Titik Ruangan / Tempat Ditemukan *',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _spotController,
                        decoration: InputDecoration(
                          hintText: 'Contoh: Ruang Kelas 3.4.4 Lt 4 / Meja Kantin / Parkiran Motor',
                          border: const OutlineInputBorder(),
                          errorText: _fieldErrors['specific_spot'],
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Titik lokasi wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),

                      const Text('Deskripsi & Ciri Fisik Barang *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Jelaskan warna, merk, stiker, atau kondisi barang secara jelas...',
                          border: const OutlineInputBorder(),
                          errorText: _fieldErrors['description'],
                        ),
                        validator: (v) => (v == null || v.trim().length < 10) ? 'Deskripsi minimal 10 karakter' : null,
                      ),

                      if (!_isLostReport) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Pertanyaan Verifikasi untuk Pemilik (Opsional)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _questionController,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Apa gambar wallpaper HP / isi dompet tersebut?',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLostReport ? const Color(0xFFDC2626) : const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          _isLostReport ? 'Publikasikan Laporan Barang Hilang' : 'Kirim Laporan Barang Temuan',
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
