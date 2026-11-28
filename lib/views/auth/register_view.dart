import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/password_field.dart';

/// VIEW (MVC): formulário de registo (nome, email, palavra-passe e confirmação).
/// Em caso de sucesso a API já devolve a sessão, por isso o utilizador entra logo na app.
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmar = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _password.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final ok = await auth.register(
      nome: _nome.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      confirmarPassword: _confirmar.text,
    );
    if (!ok) return;

    // O AuthGate já mostra a área autenticada por baixo: fechamos o registo e damos feedback.
    navigator.popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      SnackBar(content: Text('Conta criada com sucesso. Bem-vindo, ${auth.user?.primeiroNome ?? ''}!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return AuthLayout(
      showAppBar: true,
      title: 'Criar conta',
      subtitle: 'Regista-te para descobrir e planear percursos.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.error != null) ...[
                MessageBanner(auth.error!),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                key: const Key('register_nome'),
                controller: _nome,
                enabled: !auth.busy,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: Validators.nome,
                onChanged: (_) => auth.clearMessages(),
                decoration: InputDecoration(
                  labelText: 'Nome',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: auth.fieldError('nome'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('register_email'),
                controller: _email,
                enabled: !auth.busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: Validators.email,
                onChanged: (_) => auth.clearMessages(),
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.mail_outline),
                  errorText: auth.fieldError('email'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                key: const Key('register_password'),
                controller: _password,
                label: 'Palavra-passe',
                helperText: 'Mínimo de 8 caracteres, com letras e números.',
                enabled: !auth.busy,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: Validators.passwordNova,
                errorText: auth.fieldError('password'),
                onChanged: (_) => auth.clearMessages(),
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                key: const Key('register_confirmar'),
                controller: _confirmar,
                label: 'Confirmar palavra-passe',
                enabled: !auth.busy,
                textInputAction: TextInputAction.done,
                validator: (v) => Validators.confirmarPassword(v, _password.text),
                errorText: auth.fieldError('confirmar_password'),
                onChanged: (_) => auth.clearMessages(),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.lg),
              LoadingButton(
                key: const Key('register_submit'),
                label: 'Criar conta',
                loading: auth.busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
