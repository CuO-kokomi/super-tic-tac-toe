import 'dart:math';
import 'package:flutter/material.dart';
import '../services/prefs.dart';
import '../models/game_state.dart';

class LobbyScreen extends StatefulWidget {
  final GameState state;
  final String? errorMessage;
  final void Function(String name) onCreateRoom;
  final void Function(String code, String name) onJoinRoom;

  const LobbyScreen({
    super.key,
    required this.state,
    this.errorMessage,
    required this.onCreateRoom,
    required this.onJoinRoom,
  });

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  String? _statusMessage;
  bool _isWaiting = false;
  bool _isError = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSavedName();
  }

  Future<void> _loadSavedName() async {
    final saved = await Prefs.get('last_nickname');
    if (saved != null && saved.isNotEmpty) {
      _nameController.text = saved;
    }
    setState(() => _loaded = true);
  }

  void _generateRandomName() {
    final suffix = Random().nextInt(9000) + 1000;
    _nameController.text = '玩家$suffix';
  }

  @override
  void didUpdateWidget(LobbyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reset when returning to lobby with empty state
    if (widget.state.roomCode.isEmpty && oldWidget.state.roomCode.isNotEmpty) {
      setState(() {
        _isWaiting = false;
        _isError = false;
        _statusMessage = null;
      });
    }
    if (widget.state.roomCode.isNotEmpty &&
        widget.state.opponentName.isEmpty &&
        !_isWaiting) {
      setState(() {
        _isWaiting = true;
        _isError = false;
        _statusMessage = '房间号: ${widget.state.roomCode}  (你是 ${widget.state.mySymbol})\n等待对手加入...';
      });
    }
    if (widget.errorMessage != null && oldWidget.errorMessage == null) {
      setState(() {
        _isError = true;
        _statusMessage = widget.errorMessage;
      });
    }
  }

  Future<void> _saveName(String name) async {
    await Prefs.set('last_nickname', name);
  }

  void _onCreate() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = '请输入昵称';
      });
      return;
    }
    _saveName(name);
    setState(() {
      _statusMessage = '正在创建房间...';
      _isError = false;
    });
    widget.onCreateRoom(name);
  }

  void _onJoin() {
    final code = _codeController.text.trim();
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = '请输入昵称';
      });
      return;
    }
    if (code.length != 4 || int.tryParse(code) == null) {
      setState(() {
        _isError = true;
        _statusMessage = '请输入4位数字房间号';
      });
      return;
    }
    _saveName(name);
    setState(() {
      _statusMessage = '正在加入房间...';
      _isError = false;
    });
    widget.onJoinRoom(code, name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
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
            '大厅',
            style: TextStyle(
              color: Color(0xFFECF0F1),
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '你的昵称',
              style: TextStyle(color: Color(0xFFECF0F1), fontSize: 13),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  enabled: _loaded,
                  style: const TextStyle(color: Color(0xFFECF0F1), fontSize: 15),
                  decoration: InputDecoration(
                    hintText: '输入昵称（必填）',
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _generateRandomName,
                icon: const Icon(Icons.casino_outlined, color: Color(0xFF7F8C8D)),
                tooltip: '随机昵称',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF2C2C54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFF4A4A6A), width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _onCreate,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE74C3C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              child: const Text('创建房间'),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '— 或者加入已有房间 —',
            style: TextStyle(color: Color(0xFF7F8C8D), fontSize: 12),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '房间号',
              style: TextStyle(color: Color(0xFFECF0F1), fontSize: 13),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _codeController,
            maxLength: 4,
            style: const TextStyle(
              color: Color(0xFFECF0F1),
              fontSize: 20,
              letterSpacing: 10,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: '输入4位房间号',
              counterText: '',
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _onJoin,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3498DB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              child: const Text('加入房间'),
            ),
          ),
          const SizedBox(height: 16),
          if (_statusMessage != null)
            Text(
              _statusMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _isError
                    ? const Color(0xFFE74C3C)
                    : (_isWaiting ? const Color(0xFFF1C40F) : const Color(0xFFECF0F1)),
                fontSize: _isWaiting ? 15 : 13,
                fontWeight: _isWaiting ? FontWeight.bold : FontWeight.normal,
              ),
            ),
        ],
      ),
    );
  }
}
