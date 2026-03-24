import 'package:flutter/material.dart';
import 'call_history_db.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {

  List<Map<String, dynamic>> calls = [];

  @override
  void initState() {
    super.initState();
    loadCalls();
  }

  Future<void> loadCalls() async {
    final data = await CallHistoryDB.getCalls();
    setState(() {
      calls = data;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text("Call History")),

      body: ListView.builder(
        itemCount: calls.length,
        itemBuilder: (context, index) {

          final call = calls[index];

          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(
                call["risk_level"],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(call["time"]),
              trailing: Text(call["risk"].toString()),

              onTap: () {

                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Transcript"),
                    content: Text(call["transcript"]),
                  ),
                );

              },
            ),
          );

        },
      ),
    );
  }
}