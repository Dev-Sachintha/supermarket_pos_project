import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'staff_service.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({
    super.key,
    required this.profile,
  });

  final StaffProfile profile;

  @override
  State<StaffManagementScreen> createState() =>
      _StaffManagementScreenState();
}

class _StaffManagementScreenState
    extends State<StaffManagementScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final StaffService _staffService = StaffService();
  final SupabaseClient _client = Supabase.instance.client;

  List<Map<String, dynamic>> _cashiers = [];

  bool _loading = true;
  bool _creating = false;
  bool _obscurePassword = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();

    if (widget.profile.role.toLowerCase() == 'admin') {
      _loadCashiers();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadCashiers() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final result = await _client
          .from('profiles')
          .select('id, full_name, display_name, role, created_at')
          .eq('role', 'cashier')
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        _cashiers = List<Map<String, dynamic>>.from(result);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _createCashier() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _creating = true);

    try {
      await _staffService.createCashier(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      _nameController.clear();
      _emailController.clear();
      _passwordController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cashier account created successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadCashiers();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _creating = false);
      }
    }
  }

  String _getName(Map<String, dynamic> cashier) {
    final displayName =
        (cashier['display_name'] as String?)?.trim() ?? '';

    if (displayName.isNotEmpty) return displayName;

    final fullName =
        (cashier['full_name'] as String?)?.trim() ?? '';

    return fullName.isNotEmpty ? fullName : 'Cashier';
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Unknown';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Unknown';

    final localDate = date.toLocal();

    return '${localDate.year}-'
        '${localDate.month.toString().padLeft(2, '0')}-'
        '${localDate.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.profile.role.toLowerCase() != 'admin') {
      return const Center(
        child: Text('Access denied. Admin only.'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCashiers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Staff Management',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Create and manage cashier accounts.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create Cashier Account',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter full name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty) {
                          return 'Enter email address.';
                        }

                        if (!RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(email)) {
                          return 'Enter a valid email address.';
                        }

                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Initial Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 8) {
                          return 'Password must contain at least 8 characters.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _creating ? null : _createCashier,
                        icon: _creating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.person_add),
                        label: Text(
                          _creating
                              ? 'Creating Account...'
                              : 'Create Cashier',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Cashier Accounts',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadCashiers,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_loadError != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(_loadError!),
                    TextButton(
                      onPressed: _loadCashiers,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_cashiers.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text('No cashier accounts found.'),
                ),
              ),
            )
          else
            ..._cashiers.map((cashier) {
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person),
                  ),
                  title: Text(_getName(cashier)),
                  subtitle: Text(
                    'Role: Cashier\n'
                    'Created: ${_formatDate(cashier['created_at'])}',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(
                    Icons.verified_user,
                    color: Colors.green,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
