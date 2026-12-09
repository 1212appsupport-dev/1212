part of 'main.dart';

const _supportChannel = MethodChannel('app_1212/support');
Future<bool> composeSupportEmail(String subject, String body) async {
  try {
    return await _supportChannel.invokeMethod<bool>('composeEmail', {
          'email': legalSupportEmail,
          'subject': subject,
          'body': body
        }).timeout(const Duration(seconds: 10)) ??
        false;
  } on TimeoutException catch (_) {
    return false;
  } on PlatformException catch (_) {
    return false;
  } on MissingPluginException catch (_) {
    return false;
  }
}

class SupportContactPage extends StatefulWidget {
  const SupportContactPage({required this.language, super.key});
  final String language;
  @override
  State<SupportContactPage> createState() => _SupportContactPageState();
}

class _SupportContactPageState extends State<SupportContactPage> {
  bool _opening = false;
  AppText get t => AppText(widget.language);
  Future<void> _compose(bool privacy) async {
    if (_opening) return;
    setState(() => _opening = true);
    final opened = await composeSupportEmail(
        privacy ? '1212 — Privacy request' : '1212 — Support enquiry',
        privacy
            ? t(
                '我想申請：查閱／更正／刪除個人資料（請保留適用項目）。\n\n請描述申請；不要填寫密碼、付款資料或驗證碼。',
                'I would like to request access to / correction of / deletion of my personal data (keep the applicable option).\n\nDescribe your request. Do not include passwords, payment details or verification codes.',
                '我想申请：查阅／更正／删除个人资料（请保留适用项目）。\n\n请描述申请，不要填写密码、付款资料或验证码。')
            : t(
                '請描述遇到嘅問題及發生時間：\n\n不要提供密碼、付款資料或驗證碼。',
                'Please describe the issue and when it happened:\n\nDo not include passwords, payment details or verification codes.',
                '请描述遇到的问题及发生时间：\n\n不要提供密码、付款资料或验证码。'));
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(
              '未能開啟電郵 App。請複製下方電郵地址，自行寄出。',
              'Could not open an email app. Copy the address below and send your enquiry from your email app.',
              '未能打开电子邮件 App，请复制下方地址自行发送。'))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(padding: const EdgeInsets.all(20), children: [
        PageHeader(title: t('聯絡客服', 'Contact support', '联系客服')),
        CardBlock(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Text(t('有問題，隨時搵我哋。', 'We’re here to help.', '有问题，随时联系我们。'),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const SelectableText(legalSupportEmail),
              const SizedBox(height: 16),
              FilledButton.icon(
                  key: const ValueKey('email-support'),
                  onPressed: _opening ? null : () => _compose(false),
                  icon: const Icon(Icons.email_outlined),
                  label: Text(t('電郵客服', 'Email support', '邮件联系客服'))),
              OutlinedButton.icon(
                  key: const ValueKey('email-privacy'),
                  onPressed: _opening ? null : () => _compose(true),
                  icon: const Icon(Icons.privacy_tip_outlined),
                  label: Text(t('個人資料申請', 'Privacy request', '个人资料申请'))),
              TextButton.icon(
                  key: const ValueKey('copy-support-email'),
                  onPressed: () async {
                    await Clipboard.setData(
                        const ClipboardData(text: legalSupportEmail));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(t(
                              '電郵地址已複製', 'Email address copied', '邮件地址已复制'))));
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: Text(t('複製電郵地址', 'Copy email address', '复制邮件地址'))),
              Text(t(
                  '你可以先修改草稿，再自行寄出。我哋可能需要合理資料核實帳戶身分，請勿寄出身分證照片或驗證碼。',
                  'You can edit the draft before sending it yourself. We may need reasonable information to verify your account. Do not email identity document photos or verification codes.',
                  '你可以先修改草稿，再自行发送。我们可能需要合理资料核实账户身份，请勿发送身份证照片或验证码。')),
            ])),
      ]));
}
