import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PaymentTransaction {
  final String id;
  final String senderName;
  final String senderDetails;
  final double amount;
  final DateTime date;
  final String orderId;
  final String wasteType;

  PaymentTransaction({
    required this.id,
    required this.senderName,
    required this.senderDetails,
    required this.amount,
    required this.date,
    required this.orderId,
    required this.wasteType,
  });

  Map<String, dynamic> toMap(String driverId) {
    return {
      'id': id,
      'driverId': driverId,
      'senderName': senderName,
      'senderDetails': senderDetails,
      'amount': amount,
      'date': date.toIso8601String(),
      'orderId': orderId,
      'wasteType': wasteType,
    };
  }

  factory PaymentTransaction.fromMap(Map<String, dynamic> map) {
    return PaymentTransaction(
      id: map['id'] ?? '',
      senderName: map['senderName'] ?? '',
      senderDetails: map['senderDetails'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      date: map['date'] != null ? DateTime.tryParse(map['date']) ?? DateTime.now() : DateTime.now(),
      orderId: map['orderId'] ?? '',
      wasteType: map['wasteType'] ?? '',
    );
  }
}

class TransactionService extends ChangeNotifier {
  TransactionService._privateConstructor() {
    _listenToAuth();
  }
  static final TransactionService instance = TransactionService._privateConstructor();

  final List<PaymentTransaction> _transactions = [];
  StreamSubscription<QuerySnapshot>? _subscription;

  List<PaymentTransaction> get transactions => List.unmodifiable(_transactions);

  double get totalEarnings => _transactions.fold(0.0, (runningTotal, item) => runningTotal + item.amount);

  void _listenToAuth() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      _subscription?.cancel();
      _transactions.clear();
      if (user != null) {
        _subscription = FirebaseFirestore.instance
            .collection('transactions')
            .where('driverId', isEqualTo: user.uid)
            .snapshots()
            .listen((snapshot) {
          _transactions.clear();
          for (var doc in snapshot.docs) {
            try {
              final data = doc.data();
              _transactions.add(PaymentTransaction.fromMap(data));
            } catch (_) {}
          }
          notifyListeners();
        });
      } else {
        notifyListeners();
      }
    });
  }

  Future<void> addTransaction(PaymentTransaction transaction) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('transactions')
          .doc(transaction.id)
          .set(transaction.toMap(user.uid));
    } catch (_) {}
  }
}
