import 'package:flutter/material.dart';
import '../models/ticket.dart';

class TicketDetailScreen extends StatelessWidget {
  final Ticket ticket;

  const TicketDetailScreen({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(ticket.ticketNumber),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Timeline
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Status Timeline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    _buildTimelineItem('Submitted', ticket.submittedAt, true),
                    _buildTimelineItem('Routed', ticket.submittedAt, ticket.status != 'submitted'),
                    _buildTimelineItem('Read', ticket.readAt, ticket.status != 'submitted' && ticket.status != 'routed'),
                    _buildTimelineItem('Screened', ticket.screenedAt, ticket.status == 'screened' || ticket.status == 'resolved' || ticket.status == 'escalated'),
                    _buildTimelineItem('Resolved', ticket.resolvedAt, ticket.status == 'resolved'),
                    if (ticket.status == 'escalated')
                      _buildTimelineItem('Escalated', ticket.escalatedAt, true, isError: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Ticket Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ticket Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    _buildDetailRow('Title', ticket.title),
                    _buildDetailRow('Category', ticket.category),
                    _buildDetailRow('Status', ticket.status.toUpperCase()),
                    _buildDetailRow('Assigned To', ticket.assignedTo),
                    _buildDetailRow('Priority', ticket.priority),
                    const SizedBox(height: 12),
                    const Text('Description', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(ticket.description),
                    if (ticket.resolution.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Resolution', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.green)),
                      const SizedBox(height: 4),
                      Text(ticket.resolution),
                    ],
                    if (ticket.escalationReason.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Escalation Reason', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.red)),
                      const SizedBox(height: 4),
                      Text(ticket.escalationReason),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineItem(String title, DateTime? date, bool isCompleted, {bool isError = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted ? (isError ? Colors.red : Colors.green) : Colors.grey.shade300,
            ),
            child: Icon(
              isCompleted ? (isError ? Icons.warning : Icons.check) : Icons.schedule,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: isCompleted ? Colors.black : Colors.grey)),
                if (date != null)
                  Text(
                    _formatDateTime(date),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.grey))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.month}/${date.day}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}