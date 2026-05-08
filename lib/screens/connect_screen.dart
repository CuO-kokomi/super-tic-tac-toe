import 'package:flutter/material.dart';
import '../services/prefs.dart';

class ConnectScreen extends StatefulWidget {
  final Future<void> Function(String host) onConnect;
  final String? errorMessage;

  const ConnectScreen({
    super.key,
    required this.onConnect,
    this.errorMessage,
  });

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final _hostController = TextEditingController();
  bool _connecting = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSavedHost();
  }

  Future<void> _loadSavedHost() async {
    final saved = await Prefs.get('last_host');
    _hostController.text = saved ?? 'localhost';
    setState(() => _loaded = true);
  }

  @override
  void didUpdateWidget(ConnectScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorMessage != null && oldWidget.errorMessage == null) {
      setState(() => _connecting = false);
    }
  }

  void _onConnect() async {
    final host = _hostController.text.trim();
    if (host.isEmpty) return;
    setState(() => _connecting = true);
    await Prefs.set('last_host', host);
    await widget.onConnect(host);
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A1A2E),
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Super 井字棋',
            style: TextStyle(
              color: Color(0xFFECF0F1),
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '每人3子，落第4子时最早的消失',
            style: TextStyle(color: Color(0xFF7F8C8D), fontSize: 13),
          ),
          const SizedBox(height: 60),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '服务器地址',
              style: TextStyle(color: Color(0xFFECF0F1), fontSize: 13),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _hostController,
            enabled: !_connecting && _loaded,
            style: const TextStyle(color: Color(0xFFECF0F1), fontSize: 15),
            decoration: InputDecoration(
              hintText: '例如: 192.168.1.100 或 localhost',
              hintStyle: const TextStyle(color: Color(0xFF7F8C8D)),
              filled: true,
              fillColor: const Color(0xFF2C2C54),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF4A4A6A), width: 2),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF4A4A6A), width: 2),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF3498DB), width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _connecting ? null : _onConnect,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3498DB),
                disabledBackgroundColor: const Color(0xFF2980B9),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              child: Text(_connecting ? '连接中...' : '连 接'),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.errorMessage != null)
            Text(
              widget.errorMessage!,
              style: const TextStyle(color: Color(0xFFE74C3C), fontSize: 13),
            ),
        ],
      ),
    );
  }
}
