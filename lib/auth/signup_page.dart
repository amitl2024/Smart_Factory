import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import '../utils/validators.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider auth) async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await auth.signup(
        name: _nameController.text,
        number: _numberController.text,
        email: _emailController.text,
        username: _usernameController.text,
        password: _passwordController.text,
        role: 'technician',
      );
      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    } catch (_) {
      // Error surfaced via provider.error
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final isLoading = auth.isLoading;
        return Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Card(
                      elevation: 2,
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: SingleChildScrollView(
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Create Account',
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.headlineMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Role defaults to technician',
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 16),
                                    TextFormField(
                                      controller: _nameController,
                                      decoration: const InputDecoration(
                                        labelText: 'Name',
                                      ),
                                      textInputAction: TextInputAction.next,
                                      validator:
                                          (v) => Validators.required(
                                            v,
                                            fieldName: 'Name',
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _numberController,
                                      decoration: const InputDecoration(
                                        labelText: 'Phone Number',
                                      ),
                                      textInputAction: TextInputAction.next,
                                      keyboardType: TextInputType.phone,
                                      validator: Validators.phoneNumber,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _emailController,
                                      decoration: const InputDecoration(
                                        labelText: 'Email',
                                      ),
                                      textInputAction: TextInputAction.next,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: Validators.email,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _usernameController,
                                      decoration: const InputDecoration(
                                        labelText: 'Username',
                                      ),
                                      textInputAction: TextInputAction.next,
                                      validator:
                                          (v) => Validators.required(
                                            v,
                                            fieldName: 'Username',
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _passwordController,
                                      decoration: const InputDecoration(
                                        labelText: 'Password',
                                      ),
                                      obscureText: true,
                                      textInputAction: TextInputAction.next,
                                      validator: Validators.password,
                                    ),
                                    const SizedBox(height: 12),
                                    TextFormField(
                                      controller: _confirmPasswordController,
                                      decoration: const InputDecoration(
                                        labelText: 'Confirm Password',
                                      ),
                                      obscureText: true,
                                      textInputAction: TextInputAction.done,
                                      validator:
                                          (v) => Validators.confirmPassword(
                                            v,
                                            _passwordController.text,
                                          ),
                                    ),
                                    const SizedBox(height: 16),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: InputChip(
                                        label: const Text('Role: technician'),
                                        selected: true,
                                        onPressed: null,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    if (auth.error != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12.0,
                                        ),
                                        child: Text(
                                          auth.error!,
                                          style: TextStyle(
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.error,
                                          ),
                                        ),
                                      ),
                                    ElevatedButton(
                                      onPressed:
                                          isLoading
                                              ? null
                                              : () => _submit(auth),
                                      style: ButtonStyle(
                                        elevation:
                                            MaterialStateProperty.resolveWith<
                                              double?
                                            >((states) {
                                              if (states.contains(
                                                    MaterialState.hovered,
                                                  ) ||
                                                  states.contains(
                                                    MaterialState.focused,
                                                  )) {
                                                return 4;
                                              }
                                              return 1;
                                            }),
                                        overlayColor:
                                            MaterialStateProperty.resolveWith((
                                              states,
                                            ) {
                                              if (states.contains(
                                                MaterialState.hovered,
                                              )) {
                                                return Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                    .withOpacity(0.08);
                                              }
                                              return null;
                                            }),
                                      ),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 12.0,
                                        ),
                                        child: Text('Sign Up'),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextButton(
                                      onPressed:
                                          () => Navigator.of(
                                            context,
                                          ).pushReplacementNamed('/login'),
                                      child: const Text(
                                        'Already have an account? Log in',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (isLoading)
                            Positioned.fill(
                              child: Container(
                                color: Colors.black.withOpacity(0.05),
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
