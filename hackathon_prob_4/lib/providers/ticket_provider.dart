import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../models/ticket.dart';
import '../models/user.dart';

class TicketProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  List<Ticket> _tickets = [];
  bool _isLoading = false;

  List<Ticket> get tickets => _tickets;
  bool get isLoading => _isLoading;

  Future<List<String>> uploadAttachments(List<File> files) async {
    List<String> urls = [];
    for (File file in files) {
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      Reference ref = _storage.ref().child('attachments/$fileName');
      await ref.putFile(file);
      String url = await ref.getDownloadURL();
      urls.add(url);
    }
    return urls;
  }

  Future<void> createTicket({
    required String title,
    required String description,
    required String category,
    required bool isAnonymous,
    required List<String> attachments,
    required AppUser student,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      String ticketNumber = 'TKT-${DateTime.now().millisecondsSinceEpoch}';
      String assignedTo = _getDepartmentForCategory(category);

      Map<String, dynamic> ticketData = {
        'ticketNumber': ticketNumber,
        'studentId': student.id,
        'studentName': isAnonymous ? 'Anonymous' : student.name,
        'studentEmail': isAnonymous ? '' : student.email,
        'title': title,
        'description': description,
        'category': category,
        'status': 'submitted',
        'assignedTo': assignedTo,
        'priority': 'medium',
        'isAnonymous': isAnonymous,
        'attachments': attachments,
        'submittedAt': FieldValue.serverTimestamp(),
      };

      await _firestore.collection('tickets').add(ticketData);
    } catch (e) {
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String _getDepartmentForCategory(String category) {
    switch (category) {
      case 'Academic': return 'academic';
      case 'Financial': return 'financial';
      case 'Welfare': return 'welfare';
      default: return 'academic';
    }
  }

  Stream<List<Ticket>> studentTicketsStream(String studentId) {
    return _firestore
        .collection('tickets')
        .where('studentId', isEqualTo: studentId)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Ticket.fromMap(doc.id, doc.data()))
        .toList());
  }

  Stream<List<Ticket>> allTicketsStream() {
    return _firestore
        .collection('tickets')
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Ticket.fromMap(doc.id, doc.data()))
        .toList());
  }

  Stream<List<Ticket>> departmentTicketsStream(String department) {
    return _firestore
        .collection('tickets')
        .where('assignedTo', isEqualTo: department)
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Ticket.fromMap(doc.id, doc.data()))
        .toList());
  }

  Future<void> fetchStudentTickets(String studentId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final snapshot = await _firestore
          .collection('tickets')
          .where('studentId', isEqualTo: studentId)
          .orderBy('submittedAt', descending: true)
          .get();

      _tickets = snapshot.docs
          .map((doc) => Ticket.fromMap(doc.id, doc.data()))
          .toList();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTicketStatus(String ticketId, String newStatus, String? notes) async {
    try {
      await _firestore.collection('tickets').doc(ticketId).update({
        'status': newStatus,
        '${newStatus}At': FieldValue.serverTimestamp(),
      });

      // Add audit log
      await _firestore.collection('audit_logs').add({
        'ticketId': ticketId,
        'action': 'Status Changed',
        'newValue': newStatus,
        'notes': notes ?? '',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }
}