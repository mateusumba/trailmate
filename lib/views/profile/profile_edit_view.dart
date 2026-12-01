import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/message_banner.dart';
import '../../widgets/password_field.dart';

/// VIEW: editar nome/email e alterar a palavra-passe. São dois formulários independentes,
/// cada um com a sua validação no ecrã e com os erros devolvidos pelo servidor.
class ProfileEditView extends StatefulWidget {
  const ProfileEditView({super.key});

  @override
  State<ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<ProfileEditView> {
  final _perfilForm = GlobalKey<FormState>();
  final _passwordForm = GlobalKey<FormState>();
  late final TextEditingController _nome;
  late final TextEditingController _email;
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmar = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    _nome = TextEditingController(text: user?.nome ?? '');
    _email = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _atual.dispose();
    _nova.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _guardarPerfil() async {
    if (!_perfilForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final c = context.read<ProfileController>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await c.saveProfile(nome: _nome.text.trim(), email: _email.text.trim());
    if (!ok) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Perfil atualizado')));
  }

  Future<void> _alterarPassword() async {
    if (!_passwordForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final c = context.read<ProfileController>();
    final messenger = ScaffoldMessenger.of(context);

    final ok = await c.changePassword(atual: _atual.text, nova: _nova.text);
    if (!ok) return;
    _passwordForm.currentState?.reset(); // limpa os três campos
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Palavra-passe alterada')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Dados pessoais', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Form(
                  key: _perfilForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (c.profileError != null) ...[
                        MessageBanner(c.profileError!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextFormField(
                        key: const Key('profile_nome'),
                        controller: _nome,
                        enabled: !c.savingProfile,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: Validators.nome,
                        onChanged: (_) => c.clearProfileError(),
                        decoration: InputDecoration(
                          labelText: 'Nome',
                          prefixIcon: const Icon(Icons.person_outline),
                          errorText: c.profileFieldError('nome'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        key: const Key('profile_email'),
                        controller: _email,
                        enabled: !c.savingProfile,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        validator: Validators.email,
                        onChanged: (_) => c.clearProfileError(),
                        decoration: InputDecoration(
                          labelText: 'Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                          errorText: c.profileFieldError('email'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LoadingButton(
                        key: const Key('profile_save'),
                        label: 'Guardar alterações',
                        loading: c.savingProfile,
                        onPressed: _guardarPerfil,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Alterar palavra-passe', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.md),
                Form(
                  key: _passwordForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (c.passwordError != null) ...[
                        MessageBanner(c.passwordError!),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      PasswordField(
                        controller: _atual,
                        label: 'Palavra-passe atual',
                        enabled: !c.savingPassword,
                        textInputAction: TextInputAction.next,
                        validator: Validators.passwordLogin,
                        onChanged: (_) => c.clearPasswordError(),
                        errorText: c.passwordFieldError('password_atual'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PasswordField(
                        controller: _nova,
                        label: 'Nova palavra-passe',
                        helperText: 'Mínimo 8 caracteres, com letras e números.',
                        enabled: !c.savingPassword,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            Validators.passwordNova(v) ??
                            (v == _atual.text ? 'A nova palavra-passe deve ser diferente da atual.' : null),
                        onChanged: (_) => c.clearPasswordError(),
                        errorText: c.passwordFieldError('password_nova'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      PasswordField(
                        controller: _confirmar,
                        label: 'Confirmar nova palavra-passe',
                        enabled: !c.savingPassword,
                        textInputAction: TextInputAction.done,
                        validator: (v) => Validators.confirmarPassword(v, _nova.text),
                        onChanged: (_) => c.clearPasswordError(),
                        onSubmitted: (_) => _alterarPassword(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LoadingButton(
                        key: const Key('password_save'),
                        label: 'Alterar palavra-passe',
                        loading: c.savingPassword,
                        onPressed: _alterarPassword,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}