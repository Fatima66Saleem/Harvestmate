import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../db/database.dart';
import '../../db/database_instance.dart';
import '../../utils/harvestmate_qr.dart';
import '../../utils/language_manager.dart';
import '../../utils/l10n_helper.dart';
import '../../utils/ui_constants.dart';
import '../../widgets/voice_text_field.dart';
import '../../widgets/language_menu_button.dart';

/// Unified profile QR screen for operators and farmers.
class ProfileQrScreen extends StatefulWidget {
  final ProfileQrRole role;
  final String phone;
  final String name;
  final dynamic profilePic;

  const ProfileQrScreen({
    super.key,
    required this.role,
    required this.phone,
    required this.name,
    this.profilePic,
  });

  @override
  State<ProfileQrScreen> createState() => _ProfileQrScreenState();
}

class _ProfileQrScreenState extends State<ProfileQrScreen> {
  final _headlineCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _aboutCtrl = TextEditingController();
  final _experienceCtrl = TextEditingController();

  String _lang = 'en';
  String? _qrPayload;
  HarvestMateQrPayload? _generated;
  bool _isGenerating = false;
  bool _isLoading = true;
  final bool _autoSave = true;

  List<String> _selectedServiceKeys = [];
  List<FasalInfoData> _farmerCrops = [];
  List<int> _selectedCropIds = [];

  bool get _isOperator => widget.role == ProfileQrRole.operator;
  bool get _isUrdu => _lang == 'ur';

  Color get _primary =>
      _isOperator ? UIConstants.green : UIConstants.primaryOrange;

  Color get _accent => _isOperator ? const Color(0xFFE87722) : _primary;

  @override
  void initState() {
    super.initState();
    _lang = languageNotifier.value;
    languageNotifier.addListener(_onLangChange);
    _bootstrap();
  }

  void _onLangChange() {
    if (mounted) setState(() => _lang = languageNotifier.value);
  }

  Future<void> _bootstrap() async {
    _displayNameCtrl.text = widget.name;
    if (_isOperator) {
      _headlineCtrl.text = widget.name;
    }

    final draft = await QrProfileStorage.loadDraft(widget.role, widget.phone);
    final prefs = await SharedPreferences.getInstance();

    if (_isOperator) {
      if (draft != null) {
        _applyDraft(draft);
      }
    } else {
      _addressCtrl.text = prefs.getString('address') ?? '';
      if (draft != null) {
        _applyDraft(draft);
      } else {
        _headlineCtrl.text = appTr('My Farm', 'میرا کھیت', 'Mera Khait');
      }
      await _loadFarmerCrops(selectAll: draft == null);
    }

    if (mounted) setState(() => _isLoading = false);
    if (mounted) await _generateQr(silent: true);
  }

  void _applyDraft(QrProfileDraft draft) {
    _headlineCtrl.text = draft.headline;
    _displayNameCtrl.text =
        draft.displayName.isNotEmpty ? draft.displayName : widget.name;
    _locationCtrl.text = draft.location;
    _addressCtrl.text = draft.address;
    _aboutCtrl.text = draft.about;
    _experienceCtrl.text = draft.experience;
    _selectedServiceKeys = List.from(draft.services);
    _selectedCropIds = List.from(draft.selectedCropIds);
  }

  Future<void> _loadFarmerCrops({bool selectAll = false}) async {
    final crops =
        await appDatabase.getFasalInfoByFarmer(normalizePhone(widget.phone));
    _farmerCrops = crops.where((c) => !c.isDeleted).toList();
    if (selectAll && _farmerCrops.isNotEmpty) {
      _selectedCropIds = _farmerCrops.map((c) => c.id).toList();
    } else {
      _selectedCropIds =
          _selectedCropIds.where((id) => _farmerCrops.any((c) => c.id == id)).toList();
    }
    if (_locationCtrl.text.isEmpty && _farmerCrops.isNotEmpty) {
      _locationCtrl.text = _farmerCrops.first.location;
    }
  }

  Future<void> _persistDraft() async {
    if (!_autoSave) return;
    await QrProfileStorage.saveDraft(
      widget.role,
      widget.phone,
      QrProfileDraft(
        headline: _headlineCtrl.text.trim(),
        displayName: _displayNameCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        about: _aboutCtrl.text.trim(),
        experience: _experienceCtrl.text.trim(),
        services: _selectedServiceKeys,
        selectedCropIds: _selectedCropIds,
      ),
    );
  }

  String _t(String en, String ur, String roman) {
    if (_lang == 'ur') return ur;
    if (_lang == 'roman') return roman;
    return en;
  }

  Future<void> _syncFromProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _displayNameCtrl.text = prefs.getString('name') ?? widget.name;
      _addressCtrl.text = prefs.getString('address') ?? _addressCtrl.text;
    });
    await _loadFarmerCrops(selectAll: true);
    await _persistDraft();
    _snack(
      _t('Profile synced', 'پروفائل اپ ڈیٹ', 'Profile sync ho gaya'),
      _primary,
    );
  }

  void _toggleService(String key) {
    setState(() {
      if (_selectedServiceKeys.contains(key)) {
        _selectedServiceKeys.remove(key);
      } else {
        _selectedServiceKeys.add(key);
      }
    });
    _persistDraft();
  }

  void _toggleCrop(int id) {
    setState(() {
      if (_selectedCropIds.contains(id)) {
        _selectedCropIds.remove(id);
      } else {
        _selectedCropIds.add(id);
      }
    });
    _persistDraft();
  }

  Future<void> _generateQr({bool silent = false}) async {
    final headline = _headlineCtrl.text.trim();
    if (headline.isEmpty) {
      if (!silent) {
        _snack(
          _isOperator
              ? _t('Enter business name', 'بزنس نام درج کریں', 'Business naam daalein')
              : _t('Enter farm name', 'کھیت کا نام درج کریں', 'Khait ka naam daalein'),
          UIConstants.red,
        );
      }
      return;
    }

    if (_isOperator && _selectedServiceKeys.isEmpty) {
      if (!silent) {
        _snack(
          _t('Select at least one service', 'کم از کم ایک سروس منتخب کریں', 'Kam az kam ek service'),
          UIConstants.red,
        );
      }
      return;
    }

    if (!_isOperator && _selectedCropIds.isEmpty && _farmerCrops.isNotEmpty) {
      if (silent) {
        _selectedCropIds = _farmerCrops.map((c) => c.id).toList();
      } else {
        _snack(
          _t('Select crops to show on QR', 'QR پر فصلیں منتخب کریں', 'QR par faslein select karein'),
          UIConstants.red,
        );
        return;
      }
    }

    setState(() => _isGenerating = true);
    await Future.delayed(const Duration(milliseconds: 350));

    final services = _selectedServiceKeys
        .map((k) => OperatorQrServices.label(k, _lang))
        .toList();

    final crops = _farmerCrops
        .where((c) => _selectedCropIds.contains(c.id))
        .map(
          (c) => QrCropEntry(
            type: c.cropType,
            acres: c.acres,
            location: c.location,
            readyPercent: c.readyPercent,
          ),
        )
        .toList();

    final payload = HarvestMateQrPayload(
      role: widget.role,
      name: _displayNameCtrl.text.trim().isEmpty
          ? widget.name
          : _displayNameCtrl.text.trim(),
      phone: normalizePhone(widget.phone),
      headline: headline,
      location: _locationCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      about: _aboutCtrl.text.trim(),
      experience: _experienceCtrl.text.trim(),
      services: services,
      crops: crops,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );

    await _persistDraft();

    if (!mounted) return;
    setState(() {
      _generated = payload;
      _qrPayload = payload.encode();
      _isGenerating = false;
    });

    if (!silent) {
      _snack(
        _t('QR ready!', 'کیو آر تیار!', 'QR tayyar!'),
        _primary,
      );
    }
  }

  Future<void> _copyQr() async {
    if (_qrPayload == null) return;
    await Clipboard.setData(ClipboardData(text: _qrPayload!));
    _snack(_t('Copied', 'کاپی ہو گیا', 'Copy ho gaya'), _primary);
  }

  Future<void> _shareCard() async {
    if (_generated == null || _qrPayload == null) return;
    final p = _generated!;
    final buffer = StringBuffer()
      ..writeln('🌾 HarvestMate — ${p.role.name.toUpperCase()}')
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('${_isOperator ? '🏢' : '🌾'} ${p.headline}')
      ..writeln('👤 ${p.name}')
      ..writeln('📞 ${displayPhone(p.phone)}');

    if (p.location.isNotEmpty) buffer.writeln('📍 ${p.location}');
    if (p.address.isNotEmpty) buffer.writeln('🏠 ${p.address}');
    if (_isOperator && p.experience.isNotEmpty) {
      buffer.writeln('⭐ ${p.experience} ${_t('years', 'سال', 'saal')}');
    }

    if (p.services.isNotEmpty) {
      buffer.writeln('\n🛠️ ${_t('Services', 'خدمات', 'Khidmat')}:');
      for (final s in p.services) {
        buffer.writeln(' • $s');
      }
    }

    if (p.crops.isNotEmpty) {
      buffer.writeln('\n🌾 ${_t('Crops', 'فصلیں', 'Faslein')}:');
      for (final c in p.crops) {
        buffer.writeln(
          ' • ${c.type} — ${c.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acre')}'
          '${c.location.isNotEmpty ? ' (${c.location})' : ''}',
        );
      }
    }

    if (p.about.isNotEmpty) {
      buffer.writeln('\n📝 ${p.about}');
    }

    buffer
      ..writeln('\n📱 ${_t('Scan QR on HarvestMate', 'HarvestMate پر QR سکین کریں', 'HarvestMate par QR scan karein')}')
      ..writeln(_qrPayload);

    await Share.share(buffer.toString());
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: TextStyle(fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    _headlineCtrl.dispose();
    _displayNameCtrl.dispose();
    _locationCtrl.dispose();
    _addressCtrl.dispose();
    _aboutCtrl.dispose();
    _experienceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);

    return Directionality(
      textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text(
            _isOperator
                ? _t('Business QR', 'بزنس کیو آر', 'Business QR')
                : _t('Farmer QR', 'کسان کیو آر', 'Kisan QR'),
            style: TextStyle(fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          actions: [
            const LanguageMenuButton(),
            if (!_isOperator)
              IconButton(
                tooltip: _t('Sync profile', 'پروفائل سنک', 'Profile sync'),
                onPressed: _syncFromProfile,
                icon: const Icon(Icons.sync_rounded),
              ),
          ],
        ),
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: _primary))
            : Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _heroCard(isDark),
                          const SizedBox(height: 16),
                          _sectionCard(
                            isDark: isDark,
                            icon: _isOperator ? Icons.business_center : Icons.eco_rounded,
                            title: _isOperator
                                ? _t('Business Name', 'بزنس کا نام', 'Business Ka Naam')
                                : _t('Farm / Land Name', 'کھیت / زمین', 'Khait / Zameen'),
                            child: VoiceTextField(
                              controller: _headlineCtrl,
                              onChanged: (_) => _persistDraft(),
                              textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: _fieldDecoration(isDark, _isOperator
                                  ? _t('e.g. Ali Harvesting Services', 'مثلاً علی ہارویسٹنگ', 'Ali Harvesting')
                                  : _t('e.g. Chaudhry Farm', 'مثلاً چودھری فارم', 'Chaudhry Farm')),
                            ),
                          ),
                          const SizedBox(height: 12),
                          _sectionCard(
                            isDark: isDark,
                            icon: Icons.badge_outlined,
                            title: _t('Display Name', 'ظاہر نام', 'Display Naam'),
                            child: VoiceTextField(
                              controller: _displayNameCtrl,
                              onChanged: (_) => _persistDraft(),
                              textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: _fieldDecoration(isDark, _t('Your name', 'آپ کا نام', 'Aap ka naam')),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (!_isOperator) ...[
                            _sectionCard(
                              isDark: isDark,
                              icon: Icons.home_outlined,
                              title: _t('Address', 'پتہ', 'Pata'),
                              child: VoiceTextField(
                                controller: _addressCtrl,
                                onChanged: (_) => _persistDraft(),
                                textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                                decoration: _fieldDecoration(isDark, _t('Village / tehsil', 'گاؤں / تحصیل', 'Gaon / Tehsil')),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          _sectionCard(
                            isDark: isDark,
                            icon: Icons.location_on_outlined,
                            title: _t('Location', 'مقام', 'Muqam'),
                            child: VoiceTextField(
                              controller: _locationCtrl,
                              onChanged: (_) => _persistDraft(),
                              textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: _fieldDecoration(isDark, _t('District / area', 'ضلع / علاقہ', 'Zila / Ilaaqa')),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_isOperator) ...[
                            _sectionCard(
                              isDark: isDark,
                              icon: Icons.workspace_premium_outlined,
                              title: _t('Experience', 'تجربہ', 'Tajurba'),
                              child: VoiceTextField(
                                controller: _experienceCtrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => _persistDraft(),
                                textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                                decoration: _fieldDecoration(isDark, _t('Years', 'سال', 'Saal')),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildServicesSection(isDark),
                            const SizedBox(height: 12),
                          ] else ...[
                            _buildCropsSection(isDark),
                            const SizedBox(height: 12),
                          ],
                          _sectionCard(
                            isDark: isDark,
                            icon: Icons.info_outline,
                            title: _t('About', 'تعارف', 'Taaruf'),
                            child: VoiceTextField(
                              controller: _aboutCtrl,
                              maxLines: 3,
                              onChanged: (_) => _persistDraft(),
                              textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: _fieldDecoration(
                                isDark,
                                _isOperator
                                    ? _t('Describe your services…', 'خدمات بیان کریں…', 'Khidmat bayan karein…')
                                    : _t('Tell operators about your farm…', 'اپنے کھیت کے بارے میں…', 'Khait ke bare mein…'),
                              ),
                            ),
                          ),
                          if (_qrPayload != null) ...[
                            const SizedBox(height: 20),
                            _previewCard(isDark),
                          ],
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),
                  _bottomBar(isDark),
                ],
              ),
      ),
    );
  }

  Widget _heroCard(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primary, _primary.withValues(alpha: 0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusLarge),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            backgroundImage: () {
              final pic = widget.profilePic;
              if (pic == null) return null;
              if (pic is File) return FileImage(pic);
              if (pic is String && pic.isNotEmpty) {
                if (pic.startsWith('http://') || pic.startsWith('https://')) {
                  return NetworkImage(pic);
                }
                return FileImage(File(pic));
              }
              return null;
            }() as ImageProvider<Object>?,
            child: () {
              final pic = widget.profilePic;
              if (pic == null) return true;
              if (pic is String && pic.isEmpty) return true;
              return false;
            }()
                ? Icon(
                    _isOperator ? Icons.engineering : Icons.agriculture,
                    color: Colors.white,
                    size: 32,
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    displayPhone(widget.phone),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _isOperator
                        ? _t('Operator Card', 'آپریٹر کارڈ', 'Operator Card')
                        : _t('Farmer Card', 'کسان کارڈ', 'Kisan Card'),
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.qr_code_2_rounded, color: Colors.white.withValues(alpha: 0.9), size: 40),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required bool isDark,
    required IconData icon,
    required String title,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(bool isDark, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
      filled: true,
      fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }

  Widget _buildServicesSection(bool isDark) {
    return _sectionCard(
      isDark: isDark,
      icon: Icons.miscellaneous_services_outlined,
      title: _t('Services Offered', 'خدمات', 'Khidmat'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_selectedServiceKeys.length} ${_t('selected', 'منتخب', 'selected')}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OperatorQrServices.all.map((service) {
              final key = service['key'] as String;
              final selected = _selectedServiceKeys.contains(key);
              final color = Color(service['color'] as int);
              return FilterChip(
                selected: selected,
                label: Text(
                  '${service['emoji']} ${OperatorQrServices.label(key, _lang)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? color : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
                selectedColor: color.withValues(alpha: 0.15),
                checkmarkColor: color,
                side: BorderSide(color: selected ? color : Colors.grey.withValues(alpha: 0.3)),
                onSelected: (_) => _toggleService(key),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCropsSection(bool isDark) {
    if (_farmerCrops.isEmpty) {
      return _sectionCard(
        isDark: isDark,
        icon: Icons.eco_outlined,
        title: _t('Your Crops', 'آپ کی فصلیں', 'Aap Ki Faslein'),
        child: Column(
          children: [
            Icon(Icons.grass, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              _t('No crops added yet. Add a crop first from My Crop tab.',
                  'ابھی کوئی فصل نہیں۔ پہلے میری فصل سے شامل کریں۔',
                  'Abhi koi fasal nahi. Pehle Meri Fasal se shamil karein.'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return _sectionCard(
      isDark: isDark,
      icon: Icons.eco_outlined,
      title: _t('Crops on QR', 'QR پر فصلیں', 'QR Par Faslein'),
      child: Column(
        children: _farmerCrops.map((crop) {
          final selected = _selectedCropIds.contains(crop.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _toggleCrop(crop.id),
                borderRadius: BorderRadius.circular(12),
                child: Ink(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selected
                        ? _primary.withValues(alpha: 0.1)
                        : (isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade50),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? _primary : Colors.grey.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected ? Icons.check_circle : Icons.circle_outlined,
                        color: selected ? _primary : Colors.grey,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              crop.cropType,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              '${crop.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acre')}'
                              '${crop.location.isNotEmpty ? ' • ${crop.location}' : ''}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                      if (crop.readyPercent > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${crop.readyPercent.toStringAsFixed(0)}%',
                            style: TextStyle(fontSize: 11, color: _accent, fontWeight: FontWeight.bold),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _previewCard(bool isDark) {
    final p = _generated!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusLarge),
        border: Border.all(color: _primary.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            _t('Scan to connect', 'سکین کر کے رابطہ کریں', 'Scan kar ke rabta karein'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: _primary,
              fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: _qrPayload!,
              version: QrVersions.auto,
              size: 200,
              eyeStyle: QrEyeStyle(color: _primary, eyeShape: QrEyeShape.circle),
              dataModuleStyle: QrDataModuleStyle(
                color: _accent,
                dataModuleShape: QrDataModuleShape.circle,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            p.headline,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primary),
            textAlign: TextAlign.center,
          ),
          Text(p.name, style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 8),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(displayPhone(p.phone)),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _copyQr,
                icon: Icon(Icons.copy_rounded, size: 18, color: _primary),
                label: Text(_t('Copy', 'کاپی', 'Copy'), style: TextStyle(color: _primary)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _primary.withValues(alpha: 0.5)),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _shareCard,
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(_t('Share', 'شیئر', 'Share')),
                style: FilledButton.styleFrom(backgroundColor: _primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _isGenerating ? null : _generateQr,
          icon: _isGenerating
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white.withValues(alpha: 0.8)),
                )
              : const Icon(Icons.qr_code_scanner_rounded),
          label: Text(
            _qrPayload == null
                ? _t('Generate QR Code', 'کیو آر بنائیں', 'QR Banayein')
                : _t('Update QR Code', 'کیو آر اپ ڈیٹ', 'QR Update'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }
}
