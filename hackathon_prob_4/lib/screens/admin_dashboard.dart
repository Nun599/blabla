import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ticket.dart';
import 'ticket_detail_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String _selectedFilter = 'all';
  Map<String, dynamic> _metrics = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    setState(() => _isLoading = true);

    final firestore = FirebaseFirestore.instance;
    final tickets = await firestore.collection('tickets').get();

    int total = tickets.docs.length;
    int resolved = tickets.docs.where((d) => d['status'] == 'resolved').length;
    int escalated = tickets.docs.where((d) => d['status'] == 'escalated').length;

    // Calculate average response time (time from submitted to read)
    double avgResponseTime = 0;
    int countWithRead = 0;
    for (var doc in tickets.docs) {
      final data = doc.data();
      if (data['readAt'] != null && data['submittedAt'] != null) {
        final submitted = (data['submittedAt'] as Timestamp).toDate();
        final read = (data['readAt'] as Timestamp).toDate();
        avgResponseTime += read.difference(submitted).inHours;
        countWithRead++;
      }
    }
    avgResponseTime = countWithRead > 0 ? avgResponseTime / countWithRead : 0;

    double escalationRate = total > 0 ? (escalated / total) * 100 : 0;

    setState(() {
      _metrics = {
        'total': total,
        'resolved': resolved,
        'escalated': escalated,
        'pending': total - resolved - escalated,
        'avgResponseTime': avgResponseTime,
        'escalationRate': escalationRate,
      };
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMetrics,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Metrics Cards
          Container(
            padding: const EdgeInsets.all(16),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildMetricCard('Total Tickets', _metrics['total'], Colors.blue),
                _buildMetricCard('Resolved', _metrics['resolved'], Colors.green),
                _buildMetricCard('Pending', _metrics['pending'], Colors.orange),
                _buildMetricCard('Escalated', _metrics['escalated'], Colors.red),
                _buildMetricCard(
                  'Avg Response Time',
                  '${_metrics['avgResponseTime'].toStringAsFixed(1)} hrs',
                  Colors.purple,
                ),
                _buildMetricCard(
                  'Escalation Rate',
                  '${_metrics['escalationRate'].toStringAsFixed(1)}%',
                  _metrics['escalationRate'] > 10 ? Colors.red : Colors.green,
                ),
              ],
            ),
          ),

          // Filter Tabs
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip('All', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Pending', 'pending'),
                const SizedBox(width: 8),
                _buildFilterChip('Resolved', 'resolved'),
                const SizedBox(width: 8),
                _buildFilterChip('Escalated', 'escalated'),
              ],
            ),
          ),

          // Tickets List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('tickets')
                  .orderBy('submittedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var tickets = snapshot.data!.docs
                    .map((doc) => Ticket.fromMap(doc.id, doc.data() as Map<String, dynamic>))
                    .toList();

                // Apply filter
                if (_selectedFilter != 'all') {
                  tickets = tickets.where((t) {
                    if (_selectedFilter == 'pending') {
                      return t.status != 'resolved' && t.status != 'escalated';
                    } else if (_selectedFilter == 'resolved') {
                      return t.status == 'resolved';
                    } else if (_selectedFilter == 'escalated') {
                      return t.status == 'escalated';
                    }
                    return true;
                  }).toList();
                }

                if (tickets.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox, size: 80, color: Colors.grey.shade400),
                        const SizedBox(height: 16),
                        Text('No tickets', style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: tickets.length,
                  itemBuilder: (context, index) {
                    final ticket = tickets[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TicketDetailScreen(ticket: ticket),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _buildStatusBadge(ticket.status),
                                  const SizedBox(width: 8),
                                  _buildCategoryBadge(ticket.category),
                                  const Spacer(),
                                  Text(
                                    ticket.ticketNumber,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                ticket.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ticket.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.person, size: 14, color: Colors.grey.shade500),
                                  const SizedBox(width: 4),
                                  Text(
                                    ticket.isAnonymous ? 'Anonymous' : ticket.studentName,
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                                  const SizedBox(width: 4),
                                  Text(
                                    _formatDate(ticket.submittedAt),
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, dynamic value, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value.toString(),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return FilterChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = selected ? value : 'all';
        });
      },
      selectedColor: Colors.blue.shade100,
      checkmarkColor: Colors.blue,
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    switch (status) {
      case 'submitted':
        color = Colors.orange;
        text = 'SUBMITTED';
        break;
      case 'routed':
        color = Colors.blue;
        text = 'ROUTED';
        break;
      case 'read':
        color = Colors.cyan;
        text = 'READ';
        break;
      case 'screened':
        color = Colors.purple;
        text = 'SCREENED';
        break;
      case 'resolved':
        color = Colors.green;
        text = 'RESOLVED';
        break;
      case 'escalated':
        color = Colors.red;
        text = 'ESCALATED';
        break;
      default:
        color = Colors.grey;
        text = status.toUpperCase();
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildCategoryBadge(String category) {
    Color color;
    switch (category) {
      case 'Academic':
        color = Colors.blue.shade300;
        break;
      case 'Financial':
        color = Colors.green.shade300;
        break;
      case 'Welfare':
        color = Colors.orange.shade300;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        category,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
