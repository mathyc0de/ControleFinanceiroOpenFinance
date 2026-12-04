# Controle Financeiro (app Flutter)

App pessoal para **Android e iOS**, sem back-end: o aparelho chama a API da Pluggy direto, com as
credenciais do próprio usuário guardadas no armazenamento seguro do sistema.

Plano, escopo e regras de negócio: [`../plans/plano-app-mobile.md`](../plans/plano-app-mobile.md).

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # Android (emulador ou aparelho)
```

O banco local usa drift. O código gerado (`lib/data/db.g.dart`) fica no repositório; depois de mudar
as tabelas em `lib/data/db.dart`, gere de novo e suba a versão do schema (`schemaVersion`) com a migração:

```bash
dart run build_runner build
```

O build de iOS precisa de macOS e Xcode; no repositório ele é conferido pelo CI
(`.github/workflows/app.yml`, `flutter build ios --no-codesign`).
