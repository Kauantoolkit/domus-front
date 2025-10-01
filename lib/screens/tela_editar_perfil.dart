import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';
import '../components/footer.dart';

class UpdateUserScreen extends StatefulWidget {
  final ApiService apiService;

  const UpdateUserScreen({super.key, required this.apiService});

  @override
  State<UpdateUserScreen> createState() => _UpdateUserScreenState();
}

class _UpdateUserScreenState extends State<UpdateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  File? _selectedImage;
  bool _isLoading = false;
  User? _user;

  bool _hoveringImage = false;
  bool _pressingImage = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() => _isLoading = true);
    try {
      final user = await widget.apiService.fetchCurrentUser();
      _user = user;
      _nameController = TextEditingController(text: user.nome);
      _emailController = TextEditingController(text: user.email ?? '');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao carregar usuário: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate() || _user == null) return;
    setState(() => _isLoading = true);
    try {
      String? base64Image;
      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        base64Image = base64Encode(bytes);
      }
      final updatedUser = await widget.apiService.updateUser(
        userId: _user!.id,
        nome: _nameController.text,
        email: _emailController.text,
        fotoBase64: base64Image,
      );
      setState(() => _user = updatedUser);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao atualizar: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF424242),
      appBar: AppBar(
        backgroundColor: AppColors.background,
        centerTitle: true,
        automaticallyImplyLeading: false,
        elevation: 0,
        title: Image.asset("assets/images/logo.png", height: 30),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: _user == null
            ? const Center(child: Text('Usuário não encontrado'))
            : SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      const SizedBox(height: 40),
                      MouseRegion(
                        onEnter: (_) => setState(() => _hoveringImage = true),
                        onExit: (_) => setState(() {
                          _hoveringImage = false;
                          _pressingImage = false;
                        }),
                        child: GestureDetector(
                          onTapDown: (_) => setState(() => _pressingImage = true),
                          onTapUp: (_) => setState(() => _pressingImage = false),
                          onTapCancel: () => setState(() => _pressingImage = false),
                          onTap: () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                            );
                            if (picked != null) {
                              setState(() => _selectedImage = File(picked.path));
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            curve: Curves.easeOut,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: (_hoveringImage || _pressingImage)
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.25),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Transform.scale(
                              scale: _pressingImage ? 0.95 : (_hoveringImage ? 1.05 : 1.0),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 50,
                                    backgroundColor: Colors.grey[300],
                                    backgroundImage: _selectedImage != null
                                        ? FileImage(_selectedImage!)
                                        : (_user!.urlFotoPerfil.isNotEmpty
                                            ? NetworkImage(_user!.urlFotoPerfil)
                                            : null) as ImageProvider<Object>?,
                                    child: _selectedImage == null && _user!.urlFotoPerfil.isEmpty
                                        ? const Icon(Icons.person,
                                            size: 50, color: Colors.black54)
                                        : null,
                                  ),
                                  if (_hoveringImage)
                                    Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.4),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Icon(Icons.edit,
                                              color: Colors.white, size: 20),
                                          SizedBox(height: 4),
                                          Text(
                                            'Editar',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 40),
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            hintText: 'Nome',
                            hintStyle: TextStyle(color: Colors.grey[600]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nome é obrigatório';
                            }
                            return null;
                          },
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(bottom: 40),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TextFormField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            hintText: 'Sobrenome',
                            hintStyle: TextStyle(color: Colors.grey[600]),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Sobrenome é obrigatório';
                            }
                            return null;
                          },
                        ),
                      ),
                      Container(
                        width: 140,
                        margin: const EdgeInsets.only(bottom: 100),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveUser,
                          style: ButtonStyle(
                            backgroundColor:
                                MaterialStateProperty.resolveWith<Color>(
                              (states) {
                                if (states.contains(MaterialState.disabled)) {
                                  return AppColors.buttonDisabled;
                                }
                                if (states.contains(MaterialState.hovered)) {
                                  return Colors.grey.shade600;
                                }
                                return Colors.grey.shade500;
                              },
                            ),
                            padding: MaterialStateProperty.all(
                              const EdgeInsets.symmetric(vertical: 20),
                            ),
                            shape: MaterialStateProperty.all(
                              RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            elevation: MaterialStateProperty.all(0),
                          ),
                          child: _isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            Colors.grey[600]!),
                                  ),
                                )
                              : const Text(
                                  'Salvar',
                                  style: TextStyle(
                                    color: Color.fromARGB(255, 8, 5, 5),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
      bottomNavigationBar: const Footer(currentIndex: 0),
    );
  }
}
