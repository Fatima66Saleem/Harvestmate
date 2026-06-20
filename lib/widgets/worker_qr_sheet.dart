import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database.dart';
import '../db/database_instance.dart';
import '../utils/harvestmate_qr.dart';
import '../utils/operator_qr_actions.dart';
import '../utils/l10n_helper.dart';
import '../utils/whatsapp_helper.dart';

/// Opens a polished bottom sheet with a worker's HarvestMate QR card.
Future<void> showWorkerQrSheet({
  required BuildContext context,
  required Worker worker,
  required String operatorPhone,
  required String roleLabel,
  String? profilePhotoPath,
}) {
  final payload = HarvestMateQrPayload.forWorker(
    name: worker.name,
    phone: worker.phone,
    roleLabel: roleLabel,
    operatorPhone: operatorPhone,
    address: worker.address,
    whatsapp: worker.whatsapp,
  );
  final qrData = payload.encode();
  final theme = QrRoleTheme.forRole(ProfileQrRole.worker);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final bottom = MediaQuery.paddingOf(ctx).bottom;

      Future<void> copyQr() async {
        await Clipboard.setData(ClipboardData(text: qrData));
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(appTr('QR copied', 'QR کاپی', 'QR copy')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }

      Future<void> shareCard() async {
        final wa = WhatsAppHelper.resolveWaMeUrl(payload.contactPhone) ??
            'https://wa.me/92${normalizePhone(payload.contactPhone)}';
        await Share.share(
          '${appTr('Worker', 'مزدور', 'Mazdoor')}: ${worker.name}\n'
          '${appTr('Role', 'کردار', 'Role')}: $roleLabel\n'
          '📞 ${displayPhone(worker.phone)}\n'
          '${worker.address.isNotEmpty ? '📍 ${worker.address}\n' : ''}'
          'WhatsApp: $wa\n\n'
          '$qrData',
        );
      }

      Future<void> openWhatsApp() async {
        await WhatsAppHelper.openWhatsAppForPhone(
          payload.contactPhone,
          context: ctx,
          successMessage: appTr('Opening WhatsApp…', 'واٹس ایپ…', 'WhatsApp…'),
          errorMessage: appTr('Cannot open WhatsApp', 'واٹس ایپ نہیں کھلا', 'WhatsApp nahi khula'),
        );
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [theme.primary, theme.accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          backgroundImage:
                              profilePhotoPath != null
                                  ? (profilePhotoPath.startsWith('http')
                                      ? NetworkImage(profilePhotoPath)
                                      : FileImage(File(profilePhotoPath)) as ImageProvider)
                                  : null,
                          child: profilePhotoPath == null
                              ? const Icon(Icons.person, color: Colors.white, size: 30)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                worker.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  roleLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(theme.icon, color: Colors.white70, size: 32),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    appTr('Scan to connect', 'سکین کر کے رابطہ', 'Scan kar ke rabta'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 210,
                        eyeStyle: QrEyeStyle(
                          color: theme.primary,
                          eyeShape: QrEyeShape.circle,
                        ),
                        dataModuleStyle: QrDataModuleStyle(
                          color: theme.accent,
                          dataModuleShape: QrDataModuleShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _infoRow(Icons.phone_rounded, displayPhone(worker.phone), theme.primary),
                  if (worker.address.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _infoRow(Icons.location_on_outlined, worker.address, theme.primary),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: copyQr,
                          icon: Icon(Icons.copy_rounded, color: theme.primary, size: 18),
                          label: Text(
                            appTr('Copy', 'کاپی', 'Copy'),
                            style: TextStyle(color: theme.primary),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: theme.primary.withValues(alpha: 0.4)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: shareCard,
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: Text(appTr('Share', 'شیئر', 'Share')),
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: openWhatsApp,
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: Text(appTr('WhatsApp', 'واٹس ایپ', 'WhatsApp')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

Widget _infoRow(IconData icon, String text, Color color) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
    ],
  );
}

/// Builds farmer QR payload from profile + saved draft + crops.
/// Pass [address], [whatsapp], [headline] when opening from operator's farmer list.
Future<HarvestMateQrPayload> buildFarmerQrPayload({
  required String farmerPhone,
  required String farmerName,
  String? address,
  String? whatsapp,
  String? headline,
  bool useDraft = true,
}) async {
  final phone = normalizePhone(farmerPhone);
  final prefs = await SharedPreferences.getInstance();
  final draft = useDraft
      ? await QrProfileStorage.loadDraft(ProfileQrRole.farmer, phone)
      : null;

  final effectiveHeadline = headline ??
      (draft?.headline.isNotEmpty == true
          ? draft!.headline
          : appTr('My Farm', 'میرا کھیت', 'Mera Khait'));
  final displayName = draft?.displayName.isNotEmpty == true
      ? draft!.displayName
      : farmerName;
  final effectiveAddress =
      address ?? draft?.address ?? prefs.getString('address') ?? '';
  final location = draft?.location ?? '';
  final about = draft?.about ?? '';

  final allCrops = await appDatabase.getFasalInfoByFarmer(phone);
  final activeCrops = allCrops.where((c) => !c.isDeleted).toList();
  final selectedIds = draft?.selectedCropIds ?? activeCrops.map((c) => c.id).toList();

  final crops = activeCrops
      .where((c) => selectedIds.contains(c.id))
      .map(
        (c) => QrCropEntry(
          type: c.cropType,
          acres: c.acres,
          location: c.location,
          readyPercent: c.readyPercent,
        ),
      )
      .toList();

  return HarvestMateQrPayload(
    role: ProfileQrRole.farmer,
    name: displayName,
    phone: phone,
    headline: effectiveHeadline,
    location: location.isNotEmpty
        ? location
        : (crops.isNotEmpty ? crops.first.location : ''),
    address: effectiveAddress,
    about: about,
    whatsapp: whatsapp != null ? normalizePhone(whatsapp) : '',
    crops: crops,
    updatedAt: DateTime.now().millisecondsSinceEpoch,
  );
}

/// Operator farmers list — QR from saved [Farmer] record.
Future<void> showFarmerQrFromRecord({
  required BuildContext context,
  required Farmer farmer,
  String? profilePhotoPath,
}) {
  return showFarmerQrSheet(
    context: context,
    farmerPhone: farmer.phone,
    farmerName: farmer.name,
    profilePhotoPath: profilePhotoPath,
    address: farmer.address,
    whatsapp: farmer.whatsapp ?? farmer.phone,
    headline: farmer.name,
    useDraft: false,
  );
}

/// Farmer QR — same instant bottom sheet as worker (QR visible immediately).
Future<void> showFarmerQrSheet({
  required BuildContext context,
  required String farmerPhone,
  required String farmerName,
  String? profilePhotoPath,
  VoidCallback? onEditCard,
  String? address,
  String? whatsapp,
  String? headline,
  bool useDraft = true,
}) async {
  final payload = await buildFarmerQrPayload(
    farmerPhone: farmerPhone,
    farmerName: farmerName,
    address: address,
    whatsapp: whatsapp,
    headline: headline,
    useDraft: useDraft,
  );
  if (!context.mounted) return;

  final qrData = payload.encode();
  final theme = QrRoleTheme.forRole(ProfileQrRole.farmer);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final bottom = MediaQuery.paddingOf(ctx).bottom;

      Future<void> copyQr() async {
        await Clipboard.setData(ClipboardData(text: qrData));
        if (ctx.mounted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(appTr('QR copied', 'QR کاپی', 'QR copy')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }

      Future<void> shareCard() async {
        final buffer = StringBuffer()
          ..writeln('🌾 ${appTr('Farmer', 'کسان', 'Kisan')}: ${payload.name}')
          ..writeln(payload.headline)
          ..writeln('📞 ${displayPhone(payload.phone)}');
        if (payload.address.isNotEmpty) buffer.writeln('📍 ${payload.address}');
        for (final c in payload.crops) {
          buffer.writeln('🌾 ${c.type} (${c.acres.toStringAsFixed(1)} ac)');
        }
        buffer.writeln('\n$qrData');
        await Share.share(buffer.toString());
      }

      Future<void> openWhatsApp() async {
        await WhatsAppHelper.openWhatsAppForPhone(
          payload.contactPhone,
          context: ctx,
        );
      }

      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.88,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [theme.primary, theme.accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          backgroundImage:
                              profilePhotoPath != null
                                  ? (profilePhotoPath.startsWith('http')
                                      ? NetworkImage(profilePhotoPath)
                                      : FileImage(File(profilePhotoPath)) as ImageProvider)
                                  : null,
                          child: profilePhotoPath == null
                              ? const Icon(Icons.agriculture, color: Colors.white, size: 30)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                payload.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                payload.headline,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(theme.icon, color: Colors.white70, size: 32),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    appTr('Scan to connect', 'سکین کر کے رابطہ', 'Scan kar ke rabta'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: theme.primary.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: QrImageView(
                        data: qrData,
                        version: QrVersions.auto,
                        size: 210,
                        eyeStyle: QrEyeStyle(
                          color: theme.primary,
                          eyeShape: QrEyeShape.circle,
                        ),
                        dataModuleStyle: QrDataModuleStyle(
                          color: theme.accent,
                          dataModuleShape: QrDataModuleShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _infoRow(Icons.phone_rounded, displayPhone(payload.phone), theme.primary),
                  if (payload.address.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _infoRow(Icons.home_outlined, payload.address, theme.primary),
                  ],
                  if (payload.location.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _infoRow(Icons.location_on_outlined, payload.location, theme.primary),
                  ],
                  if (payload.crops.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: payload.crops
                          .map(
                            (c) => Chip(
                              label: Text(
                                '${c.type} (${c.acres.toStringAsFixed(1)})',
                                style: const TextStyle(fontSize: 11),
                              ),
                              backgroundColor: theme.primary.withValues(alpha: 0.1),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: copyQr,
                          icon: Icon(Icons.copy_rounded, color: theme.primary, size: 18),
                          label: Text(
                            appTr('Copy', 'کاپی', 'Copy'),
                            style: TextStyle(color: theme.primary),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: theme.primary.withValues(alpha: 0.4)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: shareCard,
                          icon: const Icon(Icons.share_rounded, size: 18),
                          label: Text(appTr('Share', 'شیئر', 'Share')),
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: openWhatsApp,
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: Text(appTr('WhatsApp', 'واٹس ایپ', 'WhatsApp')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  if (onEditCard != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onEditCard();
                        },
                        icon: Icon(Icons.edit_outlined, color: theme.primary, size: 18),
                        label: Text(
                          appTr('Edit QR card', 'QR کارڈ ترمیم', 'QR card edit'),
                          style: TextStyle(color: theme.primary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      );
    },
  );
}

/// Profile preview after scanning any HarvestMate QR.
Future<void> showHarvestMateQrProfileSheet(
  BuildContext context,
  HarvestMateQrPayload payload, {
  String? operatorPhone,
}) {
  final theme = QrRoleTheme.forRole(payload.role);

  String roleLabel() {
    switch (payload.role) {
      case ProfileQrRole.operator:
        return appTr('Operator', 'آپریٹر', 'Operator');
      case ProfileQrRole.farmer:
        return appTr('Farmer', 'کسان', 'Kisan');
      case ProfileQrRole.worker:
        return appTr('Worker', 'مزدور', 'Mazdoor');
    }
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final bottom = MediaQuery.paddingOf(ctx).bottom;

      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottom),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(theme.icon, color: theme.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payload.headline.isNotEmpty ? payload.headline : payload.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.primary,
                          ),
                        ),
                        Text(
                          '${roleLabel()} • ${payload.name}',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text('📞 ${displayPhone(payload.phone)}'),
              ),
              if (payload.address.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('📍 ${payload.address}'),
              ],
              if (payload.location.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('📍 ${payload.location}'),
              ],
              if (payload.services.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...payload.services.map((s) => Text('• $s')),
              ],
              if (payload.crops.isNotEmpty) ...[
                const SizedBox(height: 12),
                ...payload.crops.map(
                  (c) => Text(
                    '🌾 ${c.type} (${c.acres.toStringAsFixed(1)} ${appTr('ac', 'ایکڑ', 'acre')})',
                  ),
                ),
              ],
              if (payload.about.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(payload.about, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
              ],
              const SizedBox(height: 16),
              if (operatorPhone != null &&
                  operatorPhone.isNotEmpty &&
                  (payload.role == ProfileQrRole.farmer ||
                      payload.role == ProfileQrRole.worker)) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => OperatorQrActions.handleAddAction(
                      ctx,
                      operatorPhone: operatorPhone,
                      payload: payload,
                    ),
                    icon: Icon(
                      payload.role == ProfileQrRole.farmer
                          ? Icons.agriculture_rounded
                          : Icons.engineering_rounded,
                      size: 18,
                    ),
                    label: Text(
                      payload.role == ProfileQrRole.farmer
                          ? appTr('Add Farmer', 'کسان شامل', 'Kisan shamil')
                          : appTr('Add Worker', 'مزدور شامل', 'Mazdoor shamil'),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(appTr('Close', 'بند', 'Close')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        await WhatsAppHelper.openWhatsAppForPhone(
                          payload.contactPhone,
                          context: ctx,
                        );
                      },
                      icon: const Icon(Icons.chat_rounded, size: 18),
                      label: Text(appTr('WhatsApp', 'واٹس ایپ', 'WhatsApp')),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
