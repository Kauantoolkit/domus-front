import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../services/api_service.dart';
import '../models/user.dart';
import '../utils/app_colors.dart';

class UpdateUserScreen extends StatefulWidget {
  const UpdateUserScreen({super.key});

  @override
  State<UpdateUserScreen> createState() => _UpdateUserScreenState();
}

class _UpdateUserScreenState extends State<UpdateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;

  late User _user; // <-- variável local
  File? _selectedImage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _user = Provider.of<User>(context, listen: false); // inicializa o usuário
    _nameController = TextEditingController(text: _user.nome);
    _emailController = TextEditingController(text: _user.email);
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);

      String? base64Image;
      if (_selectedImage != null) {
        final bytes = await _selectedImage!.readAsBytes();
        base64Image = base64Encode(bytes);
      }

      await apiService.updateUser(
        userId: _user.id,
        nome: _nameController.text,
        email: _emailController.text,
        fotoPerfil: base64Image,
      );

      // Atualiza a instância local do usuário
      setState(() {
        _user = _user.copyWith(
          nome: _nameController.text,
          email: _emailController.text,
          fotoPerfil: base64Image != null
              ? 'data:image/png;base64,$base64Image'
              : _user.fotoPerfil,
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado com sucesso!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao atualizar: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Perfil'),
        backgroundColor: AppColors.background,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                          );
                          if (picked != null) {
                            setState(() => _selectedImage = File(picked.path));
                          }
                        },
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: AppColors.icon,
                          backgroundImage: _selectedImage != null
                              ? FileImage(_selectedImage!)
                              : (_user.fotoPerfil.isNotEmpty
                                        ? NetworkImage(_user.fotoPerfil)
                                        : null)
                                    as ImageProvider<Object>?,
                          child:
                              _selectedImage == null && _user.fotoPerfil.isEmpty
                              ? const Icon(Icons.person, size: 50)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: 'Nome'),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Informe o nome' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Informe o email' : null,
                      ),
                      const SizedBox(height: 32),
                      ElevatedButton(
                        onPressed: _saveUser,
                        child: const Text('Salvar'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
