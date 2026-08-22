# Domus — App

Aplicativo de chat em tempo real, feito em Flutter. Conversa por WebSocket (STOMP), lista de contatos, cache local das conversas, envio de imagens e seletor de emoji.

> Backend em [back_spring_skeleton](https://github.com/Kauantoolkit/back_spring_skeleton) (Spring Boot + WebSocket + JWT).

---

## O que faz

- **Autenticação** — login e registro (token JWT persistido localmente)
- **Chat em tempo real** — mensagens ao vivo via STOMP (`stomp_dart_client`)
- **Conversas e contatos** — listar conversas, adicionar contato, abrir conversa
- **Cache local** — mensagens/conversas em SQLite (`sqflite`), inclusive em web (`sqflite_common_ffi_web`), para leitura offline
- **Mídia** — envio de imagens (`image_picker`) e emojis (`emoji_picker_flutter`)
- **Perfil** — editar dados do usuário

---

## Estrutura

```
lib/
  models/       user, chat, message
  providers/    user_provider, chat_provider (Provider)
  services/     api_service (Dio), chat_service, chat_storage_service (SQLite)
  screens/      login, registro, listar conversas, conversa, contatos, perfil
  components/   header, footer
  utils/        cores e helpers
```

Arquitetura com **Provider** para estado, **Dio** para HTTP e **sqflite** para persistência local; a camada de `services` separa rede, chat em tempo real e armazenamento.

---

## Rodando

```bash
flutter pub get
flutter run
```

Configure a URL do backend em `lib/services/api_service.dart`. Requer o [backend do Domus](https://github.com/Kauantoolkit/back_spring_skeleton) rodando.

---

## Stack

Flutter · Dart · Provider · Dio · STOMP (WebSocket) · sqflite · image_picker · emoji_picker

## Contexto

Projeto acadêmico — cliente do app de chat Domus, feito em equipe.
