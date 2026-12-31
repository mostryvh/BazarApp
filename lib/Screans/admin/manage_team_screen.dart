import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/helpers/shared_prefs_helper.dart';

class ManageTeamScreen extends StatefulWidget {
  const ManageTeamScreen({super.key});

  @override
  State<ManageTeamScreen> createState() => _ManageTeamScreenState();
}

class _ManageTeamScreenState extends State<ManageTeamScreen> {
  static const Color _primaryColor = Color(0xFF54408C);
  static const Color _primaryLightColor = Color(0xFFF3F0FA);
  static const Color _backgroundColor = Color(0xFFFFFFFF);
  static const Color _fieldFillColor = Color(0xFFF9F9F9);
  static const Color _borderColor = Color(0xFFE8E8E8);
  static const Color _textColor = Color(0xFF121212);
  static const Color _subtitleColor = Color(0xFFA6A6A6);

  static const List<String> _editableRoles = ['user', 'staff', 'admin'];
  static const List<String> _allPermissions = [
    'books',
    'authors',
    'offers',
    'orders',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _currentRole = 'user';

  @override
  void initState() {
    super.initState();
    _currentRole = SharedPrefsHelper.getData(key: 'userRole') ?? 'user';
    _refreshCurrentRole();
  }

  Future<void> _refreshCurrentRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final fetchedRole = doc.data()?['role'] as String?;
      if (!mounted || fetchedRole == null) return;
      SharedPrefsHelper.saveData(key: 'userRole', value: fetchedRole);
      if (fetchedRole != _currentRole) {
        setState(() => _currentRole = fetchedRole);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatRoleLabel(String role) {
    switch (role) {
      case 'super_admin':
        return 'Super Admin';
      case 'admin':
        return 'Admin';
      case 'staff':
        return 'Staff';
      default:
        return 'User';
    }
  }

  String _formatPermissionLabel(String perm) {
    if (perm.isEmpty) return perm;
    return perm[0].toUpperCase() + perm.substring(1);
  }

  Widget _buildRoleBadge(String role) {
    Color bgColor;
    Color textColor;
    switch (role) {
      case 'super_admin':
        bgColor = _primaryColor;
        textColor = Colors.white;
        break;
      case 'admin':
        bgColor = _primaryLightColor;
        textColor = _primaryColor;
        break;
      case 'staff':
        bgColor = const Color(0xFFE8F4FD);
        textColor = const Color(0xFF1E6FA8);
        break;
      default:
        bgColor = const Color(0xFFF3F3F3);
        textColor = const Color(0xFF666666);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _formatRoleLabel(role),
        style: TextStyle(
          fontFamily: 'Roboto',
          fontWeight: FontWeight.w600,
          fontSize: 11,
          color: textColor,
        ),
      ),
    );
  }

  void _openEditRoleSheet({
    required String docId,
    required String name,
    required String email,
    required String currentRole,
    required List<String> currentPermissions,
  }) {
    // UI protection: super_admin accounts cannot be edited or deleted
    if (_currentRole != 'super_admin' || currentRole == 'super_admin') {
      return;
    }

    String selectedRole =
        _editableRoles.contains(currentRole) ? currentRole : 'user';
    final Set<String> selectedPermissions = currentPermissions
        .where((p) => _allPermissions.contains(p))
        .toSet();
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Update Role & Permissions',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name.isNotEmpty ? '$name ($email)' : email,
                      style: const TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        color: _subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Role',
                      style: TextStyle(
                        fontFamily: 'Open Sans',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: _textColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _editableRoles.map((roleOption) {
                        final isSelected = selectedRole == roleOption;
                        return ChoiceChip(
                          label: Text(_formatRoleLabel(roleOption)),
                          selected: isSelected,
                          onSelected: isSaving
                              ? null
                              : (selected) {
                                  if (!selected) return;
                                  setSheetState(() {
                                    selectedRole = roleOption;
                                  });
                                },
                          selectedColor: _primaryColor,
                          backgroundColor: _fieldFillColor,
                          labelStyle: TextStyle(
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: isSelected ? Colors.white : _textColor,
                          ),
                          side: BorderSide(
                            color: isSelected ? _primaryColor : _borderColor,
                          ),
                        );
                      }).toList(),
                    ),
                    if (selectedRole == 'staff') ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Staff Permissions',
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: _textColor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ..._allPermissions.map((perm) {
                        return CheckboxListTile(
                          value: selectedPermissions.contains(perm),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: _primaryColor,
                          title: Text(
                            _formatPermissionLabel(perm),
                            style: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              color: _textColor,
                            ),
                          ),
                          onChanged: isSaving
                              ? null
                              : (checked) {
                                  setSheetState(() {
                                    if (checked == true) {
                                      selectedPermissions.add(perm);
                                    } else {
                                      selectedPermissions.remove(perm);
                                    }
                                  });
                                },
                        );
                      }),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 48,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                if (currentRole == 'super_admin') return;
                                setSheetState(() => isSaving = true);
                                try {
                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(docId)
                                      .update({
                                    'role': selectedRole,
                                    'permissions': selectedRole == 'staff'
                                        ? selectedPermissions.toList()
                                        : <String>[],
                                  });
                                  if (!mounted) return;
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                  ScaffoldMessenger.of(this.context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'User role updated successfully',
                                        ),
                                        backgroundColor: _primaryColor,
                                      ),
                                    );
                                } catch (e) {
                                  setSheetState(() => isSaving = false);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(this.context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text('Failed to update: $e'),
                                        backgroundColor:
                                            const Color(0xFFEF5A56),
                                      ),
                                    );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(48),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontFamily: 'Open Sans',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSuperAdmin = _currentRole == 'super_admin';

    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: _textColor,
        title: const Text(
          'Manage Team & Admins',
          style: TextStyle(
            fontFamily: 'Open Sans',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: _textColor,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: SafeArea(
        child: !isSuperAdmin
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 56,
                        color: _subtitleColor,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Access Denied',
                        style: TextStyle(
                          fontFamily: 'Open Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: _textColor,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Only a Super Admin can manage team roles and permissions.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: _subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                        child: TextField(
                          controller: _searchController,
                          keyboardType: TextInputType.emailAddress,
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value.trim().toLowerCase();
                            });
                          },
                          decoration: InputDecoration(
                            hintText: 'Search by email...',
                            hintStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              color: _subtitleColor,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: _primaryColor,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: _subtitleColor,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: _fieldFillColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _borderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: _primaryColor),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('users')
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: _primaryColor,
                                ),
                              );
                            }

                            if (snapshot.hasError) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'Could not load users. Please try again.',
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 14,
                                      color: _subtitleColor,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final docs = snapshot.data?.docs ?? [];
                            final filteredDocs = docs.where((doc) {
                              final data =
                                  doc.data() as Map<String, dynamic>? ?? {};
                              final email = (data['email'] as String? ?? '')
                                  .toLowerCase();
                              if (_searchQuery.isEmpty) return true;
                              return email.contains(_searchQuery);
                            }).toList();

                            if (filteredDocs.isEmpty) {
                              return const Center(
                                child: Text(
                                  'No matching users found.',
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 14,
                                    color: _subtitleColor,
                                  ),
                                ),
                              );
                            }

                            return ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                              itemCount: filteredDocs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final doc = filteredDocs[index];
                                final data =
                                    doc.data() as Map<String, dynamic>? ?? {};
                                final name =
                                    (data['name'] as String? ?? '').trim();
                                final email =
                                    (data['email'] as String? ?? '').trim();
                                final role =
                                    (data['role'] as String? ?? 'user').trim();
                                final rawPerms = data['permissions'];
                                final List<String> permissions =
                                    rawPerms is List
                                        ? rawPerms
                                            .map((e) => e.toString())
                                            .toList()
                                        : <String>[];
                                final bool isProtected = role == 'super_admin';

                                return Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: _backgroundColor,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: _borderColor),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: _primaryLightColor,
                                        child: Text(
                                          (name.isNotEmpty
                                                  ? name[0]
                                                  : (email.isNotEmpty
                                                      ? email[0]
                                                      : 'U'))
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            fontFamily: 'Open Sans',
                                            fontWeight: FontWeight.w700,
                                            color: _primaryColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  name.isNotEmpty
                                                      ? name
                                                      : 'Unnamed User',
                                                  style: const TextStyle(
                                                    fontFamily: 'Open Sans',
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15,
                                                    color: _textColor,
                                                  ),
                                                ),
                                                _buildRoleBadge(role),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              email,
                                              style: const TextStyle(
                                                fontFamily: 'Roboto',
                                                fontSize: 13,
                                                color: _subtitleColor,
                                              ),
                                            ),
                                            if (role == 'staff' &&
                                                permissions.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: permissions
                                                    .map(
                                                      (perm) => Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              _primaryLightColor,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        child: Text(
                                                          _formatPermissionLabel(
                                                            perm,
                                                          ),
                                                          style:
                                                              const TextStyle(
                                                            fontFamily:
                                                                'Roboto',
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color:
                                                                _primaryColor,
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                    .toList(),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (isProtected)
                                        const Padding(
                                          padding: EdgeInsets.only(
                                            top: 6,
                                            left: 4,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.lock_rounded,
                                                size: 16,
                                                color: _primaryColor,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Protected',
                                                style: TextStyle(
                                                  fontFamily: 'Roboto',
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: _primaryColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        IconButton(
                                          tooltip: 'Edit role',
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            color: _primaryColor,
                                          ),
                                          onPressed: () => _openEditRoleSheet(
                                            docId: doc.id,
                                            name: name,
                                            email: email,
                                            currentRole: role,
                                            currentPermissions: permissions,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
