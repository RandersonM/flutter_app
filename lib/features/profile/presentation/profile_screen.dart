import 'package:opfan/shared/widgets/atoms/app_icon.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
// Developed by Randerson Mayllon
// Copyright © 2025.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:opfan/core/auth/blocs/index.dart';
import 'package:opfan/core/auth/models/user_model.dart';
import 'package:opfan/core/theme/bloc/theme_cubit.dart';
import 'package:opfan/core/theme/bloc/theme_state.dart';
import 'package:opfan/core/locale/bloc/locale_cubit.dart';
import 'package:opfan/features/profile/presentation/widgets/delete_account_dialog.dart';
import 'package:opfan/l10n/app_localizations.dart';
import 'package:opfan/shared/utils/constants.dart';
import 'package:opfan/shared/utils/app_routes.dart';
import 'package:opfan/shared/widgets/molecules/clickable_avatar.dart';
import 'package:opfan/shared/widgets/organisms/profile_update_failure_listener.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _toggleTheme() async {
    final cubit = context.read<ThemeCubit>();
    await cubit.toggleTheme();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cubit.state.isDarkMode
              ? AppLocalizations.of(context)!.darkThemeActivated
              : AppLocalizations.of(context)!.lightThemeActivated,
        ),
      ),
    );
  }

  void _showDeleteAccountFailure(AuthDeleteAccountFailure failure) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final message = switch (failure) {
      AuthDeleteAccountFailure.cancelled => l10n.deleteAccountCancelled,
      AuthDeleteAccountFailure.signInAgain => l10n.deleteAccountSignInAgain,
      AuthDeleteAccountFailure.unknown => l10n.deleteAccountFailed,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.profile),
        actions: [
          IconButton(
            icon: const AppIcon(PhosphorIconsRegular.signOut),
            onPressed: () {
              context.read<AuthBloc>().add(const AuthSignOutRequested());
            },
          ),
        ],
      ),
      body: ProfileUpdateFailureListener(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is AuthAuthenticated) {
              return _buildProfileContent(context, state.user);
            }

            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, UserModel user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Constants.margin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Header
          Center(
            child: Column(
              children: [
                ClickableAvatar(
                  imageUrl: user.photoUrl,
                  radius: 60,
                  onTap: () {
                    // Could open image viewer or edit profile
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!.profilePhotoTapped,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: Constants.margin),
                Text(
                  user.displayName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.email,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: Constants.margin * 2),

          if (user.isProfileComplete) ...[
            _buildSection(
              context,
              title: AppLocalizations.of(context)!.bodyComposition,
              items: [
                _buildProfileItem(
                  context,
                  icon: PhosphorIconsRegular.barbell,
                  title: AppLocalizations.of(context)!.bodyData,
                  subtitle: _bodyDataSummary(context, user),
                  onTap: () {
                    Navigator.of(
                      context,
                    ).pushNamed(AppRoutes.onboarding, arguments: user);
                  },
                ),
              ],
            ),
            const SizedBox(height: Constants.margin),
          ],

          // Profile Sections
          _buildSection(
            context,
            title: AppLocalizations.of(context)!.accountSettings,
            items: [
              _buildProfileItem(
                context,
                icon: PhosphorIconsRegular.user,
                title: AppLocalizations.of(context)!.editProfile,
                subtitle: AppLocalizations.of(context)!.editProfileSubtitle,
                onTap: () {
                  // Navigate to edit profile
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.editProfileTapped,
                      ),
                    ),
                  );
                },
              ),
              _buildProfileItem(
                context,
                icon: PhosphorIconsRegular.bell,
                title: AppLocalizations.of(context)!.notifications,
                subtitle: AppLocalizations.of(context)!.notificationsSubtitle,
                onTap: () {
                  // Navigate to notifications settings
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.notificationsTapped,
                      ),
                    ),
                  );
                },
              ),
              _DeleteAccountItem(onFailure: _showDeleteAccountFailure),
            ],
          ),

          const SizedBox(height: Constants.margin),

          _buildSection(
            context,
            title: AppLocalizations.of(context)!.appSettings,
            items: [
              _buildProfileItem(
                context,
                icon: PhosphorIconsRegular.globe,
                title: AppLocalizations.of(context)!.language,
                subtitle: AppLocalizations.of(context)!.languageSubtitle,
                onTap: () async {
                  final localeCubit = context.read<LocaleCubit>();
                  final selected = await showDialog<Locale>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: Text(AppLocalizations.of(context)!.language),
                      children: [
                        SimpleDialogOption(
                          child: Text(
                            AppLocalizations.of(context)!.englishLang,
                          ),
                          onPressed: () =>
                              Navigator.pop(context, const Locale('en')),
                        ),
                        SimpleDialogOption(
                          child: Text(
                            AppLocalizations.of(context)!.portugueseLang,
                          ),
                          onPressed: () =>
                              Navigator.pop(context, const Locale('pt')),
                        ),
                      ],
                    ),
                  );
                  if (selected != null) {
                    await localeCubit.setLocale(selected);
                  }
                },
              ),
              _buildThemeItem(context),
            ],
          ),

          const SizedBox(height: Constants.margin),

          _buildSection(
            context,
            title: AppLocalizations.of(context)!.support,
            items: [
              _buildProfileItem(
                context,
                icon: PhosphorIconsRegular.question,
                title: AppLocalizations.of(context)!.helpSupport,
                subtitle: AppLocalizations.of(context)!.helpSupportSubtitle,
                onTap: () {
                  // Navigate to help
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.helpSupportTapped,
                      ),
                    ),
                  );
                },
              ),
              _buildProfileItem(
                context,
                icon: PhosphorIconsRegular.info,
                title: AppLocalizations.of(context)!.about,
                subtitle: AppLocalizations.of(context)!.aboutSubtitle,
                onTap: () {
                  // Navigate to about
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppLocalizations.of(context)!.aboutTapped),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeItem(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) => ListTile(
        leading: Icon(
          themeState.isDarkMode
              ? PhosphorIconsRegular.moon
              : PhosphorIconsRegular.sun,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          AppLocalizations.of(context)!.theme,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          themeState.isDarkMode
              ? AppLocalizations.of(context)!.darkTheme
              : AppLocalizations.of(context)!.lightTheme,
        ),
        trailing: Switch(
          value: themeState.isDarkMode,
          onChanged: (_) => _toggleTheme(),
          activeThumbColor: Theme.of(context).colorScheme.primary,
        ),
        onTap: _toggleTheme,
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: Constants.margin),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Theme.of(
                  context,
                ).colorScheme.shadow.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  String _bodyDataSummary(BuildContext context, UserModel user) {
    final locale = Localizations.localeOf(context).toString();
    final measure = NumberFormat.decimalPattern(locale);
    final weightKg = user.weightKg!;
    final heightM = user.heightCm! / 100;
    return AppLocalizations.of(context)!.profileBodyDataSummary(
      measure.format(weightKg),
      measure.format(user.heightCm),
      NumberFormat('0.0', locale).format(weightKg / (heightM * heightM)),
    );
  }

  Widget _buildProfileItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      trailing: const AppIcon(PhosphorIconsRegular.caretRight),
      onTap: onTap,
    );
  }
}

class _DeleteAccountItem extends StatelessWidget {
  const _DeleteAccountItem({required this.onFailure});

  final ValueChanged<AuthDeleteAccountFailure> onFailure;

  Future<void> _open(BuildContext context) async {
    final failure = await DeleteAccountDialog.show(context);
    if (failure != null) onFailure(failure);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = Theme.of(context).colorScheme.error;
    return ListTile(
      leading: AppIcon(PhosphorIconsRegular.trash, color: error),
      title: Text(
        l10n.deleteAccount,
        style: TextStyle(fontWeight: FontWeight.w500, color: error),
      ),
      subtitle: Text(l10n.deleteAccountSubtitle),
      trailing: AppIcon(PhosphorIconsRegular.caretRight, color: error),
      onTap: () => _open(context),
    );
  }
}
