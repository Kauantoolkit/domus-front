import 'package:flutter/material.dart';
import '../models/user.dart';

class UserProvider extends ChangeNotifier {
  User? _user;

  User? get user => _user;

  void setUser(User user) {
    _user = user;
    notifyListeners();
  }

  void updateUser({String? nome, String? email, String? fotoPerfil}) {
    if (_user != null) {
      print("eai man");
      print(_user);
      _user = _user!.copyWith(
        nome: nome ?? _user!.nome,
        email: email ?? _user!.email,
        fotoPerfil: fotoPerfil ?? _user!.urlFotoPerfil,
      );
      notifyListeners();
    }
  }

  void clearUser() {
    _user = null;
    notifyListeners();
  }
}
