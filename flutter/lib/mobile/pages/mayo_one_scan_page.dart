// mayo one おてつだい：PC の画面に出た QR コードを読んで、番号と合言葉を受け取る
// QR の中身は「mayoone:<番号>:<合言葉>」（mayo one の「家族に 画面を 見てもらう」画面が出す）
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';

class MayoOneQr {
  final String id;
  final String password;
  MayoOneQr(this.id, this.password);

  /// 読めない・形が違うときは null
  static MayoOneQr? parse(String code) {
    final m = RegExp(r'^mayoone:(\d{6,12}):(\d{4,12})$').firstMatch(code.trim());
    if (m == null) return null;
    return MayoOneQr(m.group(1)!, m.group(2)!);
  }
}

class MayoOneScanPage extends StatefulWidget {
  const MayoOneScanPage({super.key});
  @override
  State<MayoOneScanPage> createState() => _MayoOneScanPageState();
}

class _MayoOneScanPageState extends State<MayoOneScanPage> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'MayoOneQR');
  QRViewController? controller;
  StreamSubscription? sub;
  bool done = false;
  String message = 'パソコンの 画面に 出ている QR コードを 写してください。';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR コードで つなぐ')),
      body: Column(children: [
        Expanded(
          child: QRView(
            key: qrKey,
            onQRViewCreated: _onCreated,
            overlay: QrScannerOverlayShape(
              borderColor: const Color(0xFF7F74D6),
              borderRadius: 12,
              borderLength: 30,
              borderWidth: 10,
              cutOutSize: MediaQuery.of(context).size.width * 0.7,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, height: 1.5, color: Color(0xFF1C2A5A))),
        ),
      ]),
    );
  }

  void _onCreated(QRViewController c) {
    controller = c;
    sub = c.scannedDataStream.listen((data) {
      if (done || data.code == null) return;
      final qr = MayoOneQr.parse(data.code!);
      if (qr == null) {
        setState(() => message = 'mayo one の QR コードでは ないようです。\nパソコンの 画面の QR を 写してください。');
        return;
      }
      done = true;
      sub?.cancel();
      Navigator.of(context).pop(qr);
    });
  }

  @override
  void dispose() {
    sub?.cancel();
    controller?.dispose();
    super.dispose();
  }
}
