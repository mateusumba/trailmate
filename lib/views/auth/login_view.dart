import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_layout.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/password_field.dart';
import '../startup/connection_view.dart';
import 'register_view.dart';

/// VIEW (MVC): formulário de login. Valida os campos, chama AuthController.login()
/// e mostra o estado (a carregar / erro). Não faz pedidos HTTP.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<AuthController>().login(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    return AuthLayout(
      title: 'Bem-vindo de volta',
      subtitle: 'Inicia sessão para continuares as tuas aventuras.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.notice != null) ...[
                MessageBanner(auth.notice!, kind: BannerKind.info),
                const SizedBox(height: AppSpacing.md),
              ],
              if (auth.error != null) ...[
                MessageBanner(auth.error!),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                key: const Key('login_email'),
                controller: _email,
                enabled: !auth.busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: Validators.email,
                onChanged: (_) => auth.clearMessages(),
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                key: const Key('login_password'),
                controller: _password,
                label: 'Palavra-passe',
                enabled: !auth.busy,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: Validators.passwordLogin,
                onChanged: (_) => auth.clearMessages(),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.lg),
              LoadingButton(
                key: const Key('login_submit'),
                label: 'Entrar',
                loading: auth.busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Ainda não tens conta?'),
            TextButton(
              onPressed: auth.busy
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RegisterView())),
              child: const Text('Criar conta'),
            ),
          ],
        ),
        // Diagnóstico da ligação (útil quando se usa um telemóvel físico).
        TextButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('Ligação ao servidor')),
                body: const ConnectionView(),
              ),
            ),
          ),
          icon: const Icon(Icons.wifi_tethering, size: 18),
          label: const Text('Verificar ligação ao servidor'),
        ),
      ],
    );
  }
}
