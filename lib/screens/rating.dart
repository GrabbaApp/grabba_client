import 'package:flutter/material.dart';
import '../api/api_service.dart';

class RatingScreen extends StatefulWidget {
  final int orderId;
  RatingScreen({required this.orderId});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  double _rating = 5;

  void submitRating() async {
    final res = await ApiService().submitRating(widget.orderId, _rating);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("Rating submitted")));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Rate Your Order")),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text("Rate your experience", style: TextStyle(fontSize: 20)),
            SizedBox(height: 20),
            Slider(
              min: 1,
              max: 5,
              divisions: 4,
              value: _rating,
              label: _rating.toString(),
              onChanged: (val) => setState(() => _rating = val),
            ),
            ElevatedButton(
              onPressed: submitRating,
              child: Text("Submit"),
            )
          ],
        ),
      ),
    );
  }
}
