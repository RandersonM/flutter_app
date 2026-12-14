import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opfan/core/auth/blocs/index.dart';
import 'package:opfan/l10n/app_localizations.dart';
import 'package:opfan/shared/utils/constants.dart';

/// Asks the user to type the confirmation word, then dispatches
/// [AuthDeleteAccount]. Pops with the [AuthDeleteAccountFailure] when the
/// deletion is refused, and with nothing once the account is gone.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  static Future<AuthDeleteAccountFailure?> show(BuildContext context) =>
      showDialog<AuthDeleteAccountFailure>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const DeleteAccountDialog(),
      );

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _wordMatches = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_checkWord);
  }

  void _checkWord() {
    final word = AppLocalizations.of(context)!.deleteAccountConfirmationWord;
    final matches = _controller.text.trim().toUpperCase() == word.toUpperCase();
    if (matches != _wordMatches) setState(() => _wordMatches = matches);
  }

  void _onAuthState(BuildContext context, AuthState state) {
    if (state is AuthDeleteAccountFailed) {
      Navigator.of(context).pop(state.failure);
    } else if (state is AuthAccountDeleted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDeleting = context.select<AuthBloc, bool>(
      (bloc) => bloc.state is AuthDeletingAccount,
    );

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, state) =>
          state is AuthDeleteAccountFailed || state is AuthAccountDeleted,
      listener: _onAuthState,
      child: PopScope(
        canPop: !isDeleting,
        child: AlertDialog(
          title: Text(l10n.deleteAccountDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Constants.size16,
            children: [
              Text(l10n.deleteAccountDialogBody),
              Text(
                l10n.deleteAccountReauthNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              TextField(
                controller: _controller,
                enabled: !isDeleting,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountTypeToConfirm(
                    l10n.deleteAccountConfirmationWord,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isDeleting ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: _wordMatches && !isDeleting
                  ? () =>
                        context.read<AuthBloc>().add(const AuthDeleteAccount())
                  : null,
              child: isDeleting
                  ? const _ButtonSpinner()
                  : Text(l10n.deleteAccountConfirmButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: Constants.size20,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      color: Theme.of(context).colorScheme.onError,
    ),
  );
}
