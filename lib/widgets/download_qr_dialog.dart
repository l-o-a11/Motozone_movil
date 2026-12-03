import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../theme/moto_theme.dart';

class DownloadQrDialog extends StatelessWidget {
  final String apkDownloadUrl;

  const DownloadQrDialog({
    super.key,
    this.apkDownloadUrl = 'https://github.com/l-o-a11/Motozone_movil/releases/latest/download/app-release.apk',
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF0F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: MotoColors.electricBlue.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      title: const Row(
        children: [
          Icon(Icons.qr_code_2, color: MotoColors.electricBlue, size: 28),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Descargar Motozone APK',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Escanea este cÃ³digo QR con la cÃ¡mara de tu celular para descargar la Ãºltima versiÃ³n de Motozone.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFA5B4FC),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: MotoColors.electricBlue.withValues(alpha: 0.3),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: QrImageView(
                data: apkDownloadUrl,
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
                embeddedImage: const AssetImage('assets/images/agusta-bravo-1000rr.jpg'),
                embeddedImageStyle: const QrEmbeddedImageStyle(
                  size: Size(36, 36),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      apkDownloadUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white70,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Copiar enlace',
                    icon: const Icon(Icons.copy, size: 16, color: MotoColors.electricBlue),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: apkDownloadUrl));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enlace copiado al portapapeles'),
                          backgroundColor: MotoColors.darkBlue,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar', style: TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }
}

void showDownloadQrDialog(BuildContext context, {String? url}) {
  showDialog(
    context: context,
    builder: (context) => DownloadQrDialog(
      apkDownloadUrl: url ?? 'https://github.com/l-o-a11/Motozone_movil/releases/latest/download/app-release.apk',
    ),
  );
}

