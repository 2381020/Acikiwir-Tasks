
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/widgets/common.dart';
import '../../providers.dart';
import '../../services/moodle/moodle_client.dart';

/// Opens the Moodle sign-in sheet.
/// Returns true when successfully connected.
Future<bool> showMoodleLoginSheet(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MoodleLoginSheet(
      messenger: messenger,
    ),
  );

  return result ?? false;
}

class _MoodleLoginSheet extends ConsumerStatefulWidget {
  const _MoodleLoginSheet({
    required this.messenger,
  });

  final ScaffoldMessengerState messenger;

  @override
  ConsumerState<_MoodleLoginSheet> createState() =>
      _MoodleLoginSheetState();
}

class _MoodleLoginSheetState
    extends ConsumerState<_MoodleLoginSheet> {
  final _username = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy &&
      _username.text.trim().isNotEmpty &&
      _password.text.isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(moodleAccountProvider.notifier)
          .connect(
            _username.text.trim(),
            _password.text,
          );

      _password.clear();

      if (!mounted) return;

      Navigator.pop(context, true);

      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Terhubung ke Moodle. '
              '${result.courses} matkul dan '
              '${result.newTasks} tugas berhasil diambil.',
            ),
          ),
        );
    } on MoodleException catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = e.friendly;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final host = Uri.parse(AppConfig.moodleBaseUrl).host;

    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          const SheetHeader(
            title: 'Hubungkan Moodle',
            subtitle: 'Masuk menggunakan akun Moodle kampus.',
          ),

          // Username
          TextField(
            controller: _username,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [
              AutofillHints.username,
            ],
            decoration: const InputDecoration(
              labelText: 'Username atau email',
              prefixIcon: Icon(
                Icons.person_outline_rounded,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Password
          TextField(
            controller: _password,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            autofillHints: const [
              AutofillHints.password,
            ],
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Kata sandi',
              prefixIcon: const Icon(
                Icons.lock_outline_rounded,
              ),
              suffixIcon: IconButton(
                tooltip: _obscure
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() => _obscure = !_obscure);
                },
              ),
            ),
          ),

          // Error message
          if (_error != null) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: scheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),

          // Security information
          Text(
            'Akun akan digunakan untuk menghubungkan aplikasi '
            'dengan Moodle melalui $host. Pastikan domain ini '
            'merupakan alamat Moodle resmi kampus.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          // Submit. Only this button depends on the text fields, so listen to
          // them here instead of rebuilding the whole sheet per keystroke.
          ListenableBuilder(
            listenable: Listenable.merge([_username, _password]),
            builder: (context, _) => FilledButton(
              onPressed: _canSubmit ? _submit : null,
              child: _busy
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Menghubungkan…'),
                      ],
                    )
                  : const Text('Masuk & sinkronkan'),
            ),
          ),
        ],
      ),
    );
  }
}
