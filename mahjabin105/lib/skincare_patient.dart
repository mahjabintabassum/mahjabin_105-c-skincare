import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_page.dart';
import 'main.dart' show supabase;



class SkincarePatient {
  final int id;
  String name;
  int age;
  String skinProblem;
  String treatment;

  SkincarePatient({
    required this.id,
    required this.name,
    required this.age,
    required this.skinProblem,
    required this.treatment,
  });

  factory SkincarePatient.fromMap(Map<String, dynamic> map) {
    return SkincarePatient(
      id: map['id'] as int,
      name: map['name'] as String,
      age: map['age'] as int? ?? 0,
      skinProblem: map['skin_problem'] as String? ?? '',
      treatment: map['treatment'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'skin_problem': skinProblem,
      'treatment': treatment,
    };
  }

  SkincarePatient copyWith({
    String? name,
    int? age,
    String? skinProblem,
    String? treatment,
  }) {
    return SkincarePatient(
      id: id,
      name: name ?? this.name,
      age: age ?? this.age,
      skinProblem: skinProblem ?? this.skinProblem,
      treatment: treatment ?? this.treatment,
    );
  }
}



class SkincarePatientPage extends StatefulWidget {
  final String userEmail;

  const SkincarePatientPage({super.key, required this.userEmail});

  @override
  State<SkincarePatientPage> createState() => _SkincarePatientPageState();
}

class _SkincarePatientPageState extends State<SkincarePatientPage> {
  List<SkincarePatient> _patients = [];
  bool _isLoadingData = true;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _skinProblemCtrl = TextEditingController();
  final _treatmentCtrl = TextEditingController();

  SkincarePatient? _editingPatient;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchPatients();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _skinProblemCtrl.dispose();
    _treatmentCtrl.dispose();
    super.dispose();
  }

  

  Future<void> _fetchPatients() async {
    setState(() => _isLoadingData = true);
    try {
      final response = await supabase
          .from('skincare_patients')
          .select()
          .order('id', ascending: true);

      setState(() {
        _patients = (response as List)
            .map((e) => SkincarePatient.fromMap(e))
            .toList();
      });
    } catch (e) {
      _showSnack('Failed to load patients: $e', isError: true);
    } finally {
      setState(() => _isLoadingData = false);
    }
  }

  Future<void> _insertPatient() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final newPatient = {
        'name': _nameCtrl.text.trim(),
        'age': int.tryParse(_ageCtrl.text) ?? 0,
        'skin_problem': _skinProblemCtrl.text.trim(),
        'treatment': _treatmentCtrl.text.trim(),
        'user_id': supabase.auth.currentUser!.id,
      };

      final response = await supabase
          .from('skincare_patients')
          .insert(newPatient)
          .select()
          .single();

      setState(() {
        _patients.add(SkincarePatient.fromMap(response));
      });

      _clearForm();
      _showSnack('Patient added ✅', isError: false);
    } catch (e) {
      _showSnack('Failed to add patient: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _updatePatient() async {
    if (!_formKey.currentState!.validate() || _editingPatient == null) return;
    setState(() => _isSaving = true);

    try {
      final updated = {
        'name': _nameCtrl.text.trim(),
        'age': int.tryParse(_ageCtrl.text) ?? 0,
        'skin_problem': _skinProblemCtrl.text.trim(),
        'treatment': _treatmentCtrl.text.trim(),
      };

      await supabase
          .from('skincare_patients')
          .update(updated)
          .eq('id', _editingPatient!.id);

      final idx =
          _patients.indexWhere((p) => p.id == _editingPatient!.id);
      if (idx != -1) {
        setState(() {
          _patients[idx] = _editingPatient!.copyWith(
            name: updated['name'] as String,
            age: updated['age'] as int,
            skinProblem: updated['skin_problem'] as String,
            treatment: updated['treatment'] as String,
          );
        });
      }

      _clearForm();
      _showSnack('Patient updated ✏️', isError: false);
    } catch (e) {
      _showSnack('Failed to update patient: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _deletePatient(int id) async {
    try {
      await supabase.from('skincare_patients').delete().eq('id', id);
      setState(() => _patients.removeWhere((p) => p.id == id));
      if (_editingPatient?.id == id) _clearForm();
      _showSnack('Patient deleted 🗑️', isError: false);
    } catch (e) {
      _showSnack('Failed to delete patient: $e', isError: true);
    }
  }

  void _startEdit(SkincarePatient patient) {
    setState(() => _editingPatient = patient);
    _nameCtrl.text = patient.name;
    _ageCtrl.text = patient.age.toString();
    _skinProblemCtrl.text = patient.skinProblem;
    _treatmentCtrl.text = patient.treatment;
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _ageCtrl.clear();
    _skinProblemCtrl.clear();
    _treatmentCtrl.clear();
    setState(() => _editingPatient = null);
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFC62828) : const Color(0xFFAD1457),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  

  void _logout() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2A1020),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFAD1457)),
        ),
        title:
            const Text('Logout', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to sign out?',
          style: TextStyle(color: Color(0xFFF48FB1)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFFF48FB1))),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await supabase.auth.signOut();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Sign Out'),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828)),
          ),
        ],
      ),
    );
  }

  

  @override
  Widget build(BuildContext context) {
    final isEditing = _editingPatient != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          children: [
            Icon(Icons.spa, color: Colors.white),
            SizedBox(width: 10),
            Text('GlowPatel Skincare',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Container(
            margin:
                const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF6A0036),
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: const Color(0xFFF48FB1), width: 1),
            ),
            child: Row(
              children: [
                const Icon(Icons.person,
                    color: Color(0xFFF48FB1), size: 14),
                const SizedBox(width: 4),
                Text(
                  widget.userEmail.split('@').first,
                  style: const TextStyle(
                    color: Color(0xFFF48FB1),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFFF48FB1)),
            tooltip: 'Refresh',
            onPressed: _fetchPatients,
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xFFF48FB1)),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1020),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isEditing
                    ? const Color(0xFFFF8F00)
                    : const Color(0xFFAD1457),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  
                  Row(
                    children: [
                      Icon(
                        isEditing ? Icons.edit : Icons.person_add,
                        color: isEditing
                            ? const Color(0xFFFF8F00)
                            : const Color(0xFFF48FB1),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isEditing ? 'Edit Patient' : 'Add New Patient',
                        style: TextStyle(
                          color: isEditing
                              ? const Color(0xFFFF8F00)
                              : const Color(0xFFF48FB1),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      if (isEditing) ...[
                        const Spacer(),
                        GestureDetector(
                          onTap: _clearForm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A0A12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: const Color(0xFFAD1457)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.close,
                                    color: Color(0xFFF48FB1), size: 14),
                                SizedBox(width: 4),
                                Text('Cancel',
                                    style: TextStyle(
                                        color: Color(0xFFF48FB1),
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),

                  
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _buildField(
                          controller: _nameCtrl,
                          label: 'Patient Name',
                          icon: Icons.person_outline,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty)
                                  ? 'Name is required'
                                  : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildField(
                          controller: _ageCtrl,
                          label: 'Age',
                          icon: Icons.cake_outlined,
                          isNumber: true,
                          validator: (v) {
                            if (v == null || v.isEmpty)
                              return 'Required';
                            final n = int.tryParse(v);
                            if (n == null || n <= 0 || n > 120)
                              return 'Invalid';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  
                  _buildField(
                    controller: _skinProblemCtrl,
                    label: 'Skin Problem',
                    icon: Icons.medical_information_outlined,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Skin problem is required'
                        : null,
                  ),
                  const SizedBox(height: 10),

                  
                  _buildField(
                    controller: _treatmentCtrl,
                    label: 'Treatment',
                    icon: Icons.healing_outlined,
                    maxLines: 2,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Treatment is required'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Submit button
                  SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : (isEditing ? _updatePatient : _insertPatient),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isEditing
                            ? const Color(0xFFFF8F00)
                            : const Color(0xFFAD1457),
                        disabledBackgroundColor:
                            const Color(0xFF6A0036),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : Icon(
                              isEditing ? Icons.save : Icons.add,
                              size: 18),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : (isEditing
                                ? 'Update Patient'
                                : 'Add Patient'),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2A1020),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: const Color(0xFFAD1457), width: 1.2),
              ),
              child: Column(
                children: [
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.people_outline,
                            color: Color(0xFFF48FB1), size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Patients (${_patients.length})',
                          style: const TextStyle(
                            color: Color(0xFFF48FB1),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Color(0xFFAD1457), height: 1),

                  Expanded(
                    child: _isLoadingData
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFE91E8C),
                            ),
                          )
                        : _patients.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.spa,
                                      size: 52,
                                      color: const Color(0xFFAD1457)
                                          .withOpacity(0.35),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'No patients yet.\nAdd your first patient above!',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: Color(0xFFF48FB1),
                                          fontSize: 14),
                                    ),
                                  ],
                                ),
                              )
                            : _buildTable(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isNumber = false,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      inputFormatters:
          isNumber ? [FilteringTextInputFormatter.digitsOnly] : null,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon:
            Icon(icon, color: const Color(0xFFF48FB1), size: 20),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      validator: validator,
    );
  }

  Widget _buildTable() {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: DataTable(
          headingRowColor:
              WidgetStateProperty.all(const Color(0xFF6A0036)),
          dataRowColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const Color(0xFFAD1457).withOpacity(0.25);
            }
            return const Color(0xFF2A1020);
          }),
          border: TableBorder.all(
            color: const Color(0xFFAD1457),
            borderRadius: BorderRadius.circular(10),
          ),
          columnSpacing: 20,
          columns: const [
            DataColumn(
              label: Text('#',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            DataColumn(
              label: Text('Patient Name',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            DataColumn(
              label: Text('Age',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
              numeric: true,
            ),
            DataColumn(
              label: Text('Skin Problem',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            DataColumn(
              label: Text('Treatment',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            DataColumn(
              label: Text('Actions',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
          rows: _patients.map((patient) {
            final isSelected = _editingPatient?.id == patient.id;
            return DataRow(
              selected: isSelected,
              cells: [
                // #
                DataCell(
                  Text(
                    '#${patient.id}',
                    style: const TextStyle(
                        color: Color(0xFFF48FB1),
                        fontWeight: FontWeight.bold),
                  ),
                ),

                // Patient Name
                DataCell(
                  Text(
                    patient.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                ),

                // Age
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFFAD1457).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${patient.age}',
                      style: const TextStyle(
                          color: Color(0xFFF48FB1),
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                // Skin Problem
                DataCell(
                  Container(
                    constraints: const BoxConstraints(maxWidth: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E8C).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: const Color(0xFFE91E8C)
                              .withOpacity(0.35)),
                    ),
                    child: Text(
                      patient.skinProblem,
                      style: const TextStyle(
                          color: Color(0xFFF48FB1),
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),

                // Treatment
                DataCell(
                  SizedBox(
                    width: 180,
                    child: Text(
                      patient.treatment,
                      style: const TextStyle(color: Colors.white70),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ),
                ),

                // Actions
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit,
                            color: Color(0xFFFF8F00), size: 20),
                        tooltip: 'Edit',
                        onPressed: () => _startEdit(patient),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 14),
                      IconButton(
                        icon: const Icon(Icons.delete,
                            color: Color(0xFFEF5350), size: 20),
                        tooltip: 'Delete',
                        onPressed: () => _confirmDelete(patient),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  void _confirmDelete(SkincarePatient patient) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF2A1020),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFC62828)),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: Color(0xFFC62828)),
            SizedBox(width: 8),
            Text('Delete Patient',
                style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          'Remove "${patient.name}" from records?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: Color(0xFFF48FB1))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deletePatient(patient.id);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC62828)),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}