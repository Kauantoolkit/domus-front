import 'package:flutter/material.dart';
import 'package:my_new_app/models/chat.dart';
import '../../utils/app_colors.dart';
import '../../services/api_service.dart';
import '../../components/footer.dart';
import 'package:my_new_app/models/user.dart';
import '../../components/header.dart';
import 'package:my_new_app/screens/tela_listar_conversas.dart';

class EditContactScreen extends StatefulWidget {
  final Chat chatUser;

  const EditContactScreen({super.key, required this.chatUser});

  @override
  _EditContactScreenState createState() => _EditContactScreenState();
}

class _EditContactScreenState extends State<EditContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _sobrenomeController = TextEditingController();
  final _emailController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadContactData();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _sobrenomeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadContactData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final contactDetails = await ApiService().getContactDetailsByUserId(
        widget.chatUser.otherUser.id.toString(),
      );

      if (contactDetails != null) {
        _nomeController.text = contactDetails['nome'] ?? '';
        _sobrenomeController.text = contactDetails['sobrenome'] ?? '';
        _emailController.text = contactDetails['email'] ?? '';
      } else {
        final User baseUser = await ApiService().fetchUserById(
          widget.chatUser.otherUser.id.toString(),
        );

        _nomeController.text = baseUser.nome;
        _sobrenomeController.text = '';

        _emailController.text = baseUser.email ?? '';
      }
    } catch (e) {
      _nomeController.text = widget.chatUser.otherUser.nome;
      _sobrenomeController.text = '';

      try {
        _emailController.text = widget.chatUser.otherUser.email ?? '';
      } catch (e) {
        _emailController.text = '';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao carregar dados: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _atualizarDados() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ApiService()
          .updateContact(widget.chatUser.otherUser.id.toString(), {
            'nome': _nomeController.text,
            'sobrenome': _sobrenomeController.text,
            'email': _emailController.text,
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contato atualizado com sucesso!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatListScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao atualizar contato: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF424242),
      appBar: Header(
        type: HeaderType.simple,
        height: 50,
        backgroundColor: AppColors.background,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 12.0, right: 16.0),
                          child: Icon(
                            Icons.person_outline,
                            color: Colors.white70,
                            size: 24,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: TextFormField(
                                  controller: _nomeController,
                                  decoration: InputDecoration(
                                    hintText: 'Nome',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[600],
                                    ),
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
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: TextFormField(
                                  controller: _sobrenomeController,
                                  decoration: InputDecoration(
                                    hintText: 'Sobrenome',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[600],
                                    ),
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
                                margin: const EdgeInsets.only(bottom: 40),
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: TextFormField(
                                  controller: _emailController,
                                  readOnly: true,
                                  decoration: InputDecoration(
                                    hintText: 'Email',
                                    hintStyle: TextStyle(
                                      color: Colors.grey[600],
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[200],
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 100),
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _atualizarDados,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[300],
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: _isSaving
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.grey[600]!,
                                  ),
                                ),
                              )
                            : Text(
                                'Salvar Alterações',
                                style: TextStyle(
                                  color: Colors.grey[700],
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
      bottomNavigationBar: const Footer(currentIndex: -1),
    );
  }
}
