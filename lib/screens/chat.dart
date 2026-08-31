import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_chat_ui/flutter_chat_ui.dart';
import 'package:flutter_chat_types/flutter_chat_types.dart' as types;
import 'dart:math';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String userId;

  ChatScreen({required this.roomId, required this.userId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late WebSocketChannel channel;
  List<types.Message> messages = [];

  @override
  void initState() {
    super.initState();
    channel = WebSocketChannel.connect(
      Uri.parse("ws://YOUR_DROPLET_IP:8000/ws/${widget.roomId}"),
    );

    channel.stream.listen((data) {
      final newMessage = types.TextMessage(
        author: types.User(id: "other"),
        createdAt: DateTime.now().millisecondsSinceEpoch,
        id: Random().nextInt(100000).toString(),
        text: data,
      );
      setState(() => messages.insert(0, newMessage));
    });
  }

  void sendMessage(types.PartialText message) {
    final msg = types.TextMessage(
      author: types.User(id: widget.userId),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      id: Random().nextInt(100000).toString(),
      text: message.text,
    );

    channel.sink.add(message.text);
    setState(() => messages.insert(0, msg));
  }

  @override
  void dispose() {
    channel.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Chat")),
      body: Chat(
        messages: messages,
        onSendPressed: sendMessage,
        user: types.User(id: widget.userId),
      ),
    );
  }
}
