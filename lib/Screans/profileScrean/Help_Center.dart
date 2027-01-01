import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/Widget/contact_card.dart';
import 'package:flutter_application_1/core/Widget/main_navigation_bar.dart';
import 'package:flutter_application_1/core/helpers/email_service.dart';
import 'package:flutter_application_1/core/helpers/validators.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpCenter extends StatelessWidget {
  const HelpCenter({super.key});

  static const Color _primaryColor = Color(0xFF54408C);
  static const String _whatsAppNumber = '';
  static const String _telegramUsername = '';

  Future<void> _showContactDialog(BuildContext context) async {
    final emailController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.email ?? '',
    );
    final messageController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String? sendError;
    bool isSending = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: const Text('Contact Us'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Your email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: messageController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Message',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.message_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your message.'
                        : null,
                  ),
                  if (sendError != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        sendError!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSending
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _primaryColor),
              onPressed: isSending
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      setDialogState(() {
                        sendError = null;
                        isSending = true;
                      });

                      final error = await EmailService.sendSupportMessage(
                        customerEmail: emailController.text,
                        message: messageController.text,
                      );
                      if (!dialogContext.mounted) return;

                      if (error != null) {
                        setDialogState(() {
                          sendError = error;
                          isSending = false;
                        });
                        return;
                      }

                      Navigator.of(dialogContext).pop();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Your message was sent successfully.',
                            ),
                            backgroundColor: _primaryColor,
                          ),
                        );
                    },
              child: isSending
                  ? SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(dialogContext).colorScheme.onPrimary,
                      ),
                    )
                  : const Text('Send'),
            ),
          ],
        ),
      ),
    );

    emailController.dispose();
    messageController.dispose();
  }

  Future<void> _showPhoneOptions(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.chat, color: _primaryColor),
              title: const Text('WhatsApp'),
              subtitle: Text(
                _whatsAppNumber.isEmpty
                    ? 'Contact not configured'
                    : 'Chat with us',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                _openContactLink(
                  context,
                  _whatsAppNumber.isEmpty
                      ? null
                      : Uri.https(
                          'wa.me',
                          '/${_whatsAppNumber.replaceAll(RegExp(r'[^0-9]'), '')}',
                        ),
                  'WhatsApp',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.send, color: _primaryColor),
              title: const Text('Telegram'),
              subtitle: Text(
                _telegramUsername.isEmpty
                    ? 'Contact not configured'
                    : 'Chat with us',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                final username = _telegramUsername.trim().replaceFirst(
                  RegExp(r'^@'),
                  '',
                );
                _openContactLink(
                  context,
                  username.isEmpty ? null : Uri.https('t.me', '/$username'),
                  'Telegram',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openContactLink(
    BuildContext context,
    Uri? uri,
    String serviceName,
  ) async {
    if (uri == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '$serviceName support contact is not configured yet.',
            ),
          ),
        );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $serviceName.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open $serviceName.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? BackButton(color: Theme.of(context).colorScheme.onSurface)
            : null,
        title: Text(
          'Help Center',
          style: TextStyle(
            fontFamily: 'OpenSans',
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: _primaryColor,
            padding: const EdgeInsets.only(bottom: 32, left: 16, right: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: 16),
                Text(
                  'Help Center',
                  style: TextStyle(
                    fontFamily: 'OpenSans',
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    color: Theme.of(context).colorScheme.onPrimary,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Tell us how we can help 👋',
                  style: TextStyle(
                    fontFamily: 'OpenSans',
                    fontSize: 16,
                    height: 1.5,
                    color: Color(0xFFCABCEF),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Chapter are standing by for service & support!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'OpenSans',
                    fontSize: 16,
                    height: 1.5,
                    color: Color(0xFFCABCEF),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ContactCard(
                  icon: Icons.email,
                  title: 'email',
                  subtitle: 'Send to support',
                  onTap: () => _showContactDialog(context),
                ),
                const SizedBox(width: 12),
                ContactCard(
                  icon: Icons.phone,
                  title: 'phone',
                  subtitle: 'WhatsApp or Telegram',
                  onTap: () => _showPhoneOptions(context),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const MainNavigationBar(currentIndex: 3),
    );
  }
}
