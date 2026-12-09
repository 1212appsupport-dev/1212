part of 'main.dart';

class PeerBlockState {
  const PeerBlockState({this.byMe = false, this.byPeer = false});
  final bool byMe, byPeer;
  bool get blocked => byMe || byPeer;
}

bool validPrivatePhotoPath(
    String path, String chatId, String sender, String messageId) {
  final parts = path.split('/');
  return parts.length == 5 &&
      parts[0] == 'chat_photos' &&
      parts[1] == sender &&
      parts[2] == chatId &&
      parts[3] == messageId &&
      RegExp(r'^[a-f0-9]{64}\.jpg$').hasMatch(parts[4]);
}

Future<void> showSafetyReport(
    BuildContext context, FirebaseBackend backend, String language,
    {required String target,
    String scope = 'user',
    String sourceId = '',
    String messageId = '',
    int messageIndex = -1}) async {
  final t = AppText(language);
  var reason = '';
  final selected = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
          builder: (c, update) => AlertDialog(
                  title:
                      Text(t('舉報用戶或訊息', 'Report user or message', '举报用户或消息')),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(t(
                        '請說明騷擾、詐騙或不當內容。只有管理員可以查看舉報。',
                        'Describe harassment, suspected scams or inappropriate content. Only administrators can review reports.',
                        '请说明骚扰、疑似诈骗或不当内容。只有管理员可以查看举报。')),
                    TextField(
                        key: const ValueKey('safety-report-reason'),
                        maxLength: 1000,
                        maxLines: 4,
                        onChanged: (v) => update(() => reason = v.trim()),
                        decoration: InputDecoration(
                            labelText: t('舉報原因', 'Reason', '举报原因'))),
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(t('取消', 'Cancel', '取消'))),
                    FilledButton(
                        onPressed: reason.length < 3
                            ? null
                            : () => Navigator.pop(c, reason),
                        child: Text(t('提交', 'Submit', '提交')))
                  ])));
  if (selected == null || !context.mounted) return;
  try {
    await backend.reportChatSafety(
        target: target,
        reason: selected,
        scope: scope,
        sourceId: sourceId,
        messageId: messageId,
        messageIndex: messageIndex);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(t('舉報已提交管理員。', 'Report submitted to administrators.',
                '举报已提交管理员。'))));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(t(
                '未確認提交成功，請檢查連線後重試。',
                'Submission is not confirmed. Check your connection and retry.',
                '尚未确认提交成功，请检查连接后重试。'))));
    }
  }
}

Future<void> confirmPeerBlock(BuildContext context, FirebaseBackend backend,
    String language, String peer, String name, bool block) async {
  final t = AppText(language);
  final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
              title: Text(block
                  ? t('封鎖此用戶？', 'Block this user?', '封锁此用户？')
                  : t('解除封鎖？', 'Unblock this user?', '解除封锁？')),
              content: Text(block
                  ? t(
                      '雙方將不能新增私人訊息。舊訊息、交收及評價紀錄保留；共同群組仍可能見到對方。',
                      'Neither of you can send new private messages. Existing messages, handovers and reviews remain. You may still see each other in shared groups.',
                      '双方将不能新增私人消息。旧消息、交收及评价记录保留；共同群组仍可能看到对方。')
                  : t(
                      '解除你設定嘅封鎖；如對方亦有封鎖你，仍不能傳訊息。',
                      'Remove your block. Messages remain unavailable if the other person has also blocked you.',
                      '解除你设置的封锁；如对方也封锁了你，仍不能发送消息。')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(t('取消', 'Cancel', '取消'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(block
                        ? t('封鎖', 'Block', '封锁')
                        : t('解除封鎖', 'Unblock', '解除封锁')))
              ]));
  if (yes != true || !context.mounted) return;
  try {
    await backend.setPeerBlocked(peer, name, block);
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(block
                ? t('已封鎖私人訊息', 'Private messages blocked', '已封锁私人消息')
                : t('已解除你的封鎖', 'Your block was removed', '已解除你的封锁'))));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(t('未確認更改成功，請重試。',
                'Change is not confirmed. Please retry.', '尚未确认更改成功，请重试。'))));
    }
  }
}

class ChatSafetyMenu extends StatefulWidget {
  const ChatSafetyMenu(
      {required this.backend,
      required this.language,
      required this.peer,
      required this.name,
      super.key});
  final FirebaseBackend backend;
  final String language, peer, name;
  @override
  State<ChatSafetyMenu> createState() => _ChatSafetyMenuState();
}

class _ChatSafetyMenuState extends State<ChatSafetyMenu> {
  late final _stream = widget.backend.watchPeerBlock(widget.peer);
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return StreamBuilder<PeerBlockState>(
        stream: _stream,
        builder: (context, s) => PopupMenuButton<String>(
            key: const ValueKey('chat-safety-menu'),
            tooltip: t('用戶安全選項', 'User safety options', '用户安全选项'),
            enabled: !_busy,
            onSelected: (action) async {
              setState(() => _busy = true);
              try {
                if (action == 'report') {
                  await showSafetyReport(
                      context, widget.backend, widget.language,
                      target: widget.peer);
                } else {
                  await confirmPeerBlock(
                      context,
                      widget.backend,
                      widget.language,
                      widget.peer,
                      widget.name,
                      !(s.data?.byMe ?? false));
                }
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
            icon: const Icon(Icons.shield_outlined),
            itemBuilder: (_) => [
                  if (s.hasData && !s.hasError)
                    PopupMenuItem(
                        value: 'block',
                        child: Text(s.data!.byMe
                            ? t('解除封鎖', 'Unblock', '解除封锁')
                            : t('封鎖私人訊息', 'Block private messages', '封锁私人消息'))),
                  PopupMenuItem(
                      value: 'report',
                      child: Text(t('舉報用戶', 'Report user', '举报用户'))),
                ]));
  }
}

class BlockedPeoplePage extends StatelessWidget {
  const BlockedPeoplePage(
      {required this.backend, required this.language, super.key});
  final FirebaseBackend backend;
  final String language;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(padding: const EdgeInsets.all(20), children: [
          PageHeader(title: t('封鎖名單', 'Blocked users', '封锁名单')),
          StreamBuilder<List<Map<String, dynamic>>>(
              stream: backend.watchBlockedPeers(),
              builder: (c, s) {
                if (s.hasError) {
                  return Text(t('未能載入，請返回再試。',
                      'Could not load. Go back and retry.', '未能加载，请返回重试。'));
                }
                if (!s.hasData) return const LinearProgressIndicator();
                if (s.data!.isEmpty) {
                  return Text(t('未有封鎖用戶', 'No blocked users', '暂无封锁用户'));
                }
                return Column(
                    children: s.data!
                        .map((v) => ListTile(
                            title: Text(
                                v['name'] as String? ?? t('用戶', 'User', '用户')),
                            trailing: TextButton(
                                onPressed: () => confirmPeerBlock(
                                    context,
                                    backend,
                                    language,
                                    v['userId'] as String,
                                    v['name'] as String? ?? '',
                                    false),
                                child: Text(t('解除封鎖', 'Unblock', '解除封锁')))))
                        .toList());
              })
        ]));
  }
}

class ChatReportsPage extends StatefulWidget {
  const ChatReportsPage(
      {required this.backend, required this.language, super.key});
  final FirebaseBackend backend;
  final String language;
  @override
  State<ChatReportsPage> createState() => _ChatReportsPageState();
}

class _ChatReportsPageState extends State<ChatReportsPage> {
  int _limit = 50;
  bool _busy = false;
  late Stream<List<Map<String, dynamic>>> _stream =
      widget.backend.watchChatReports(limit: _limit);
  Future<void> _act(Map<String, dynamic> r, String action) async {
    final t = AppText(widget.language);
    if (_busy) return;
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(action == 'restrict'
                    ? t('限制此帳戶？', 'Restrict this account?', '限制此账户？')
                    : t('確認處理舉報？', 'Resolve this report?', '确认处理举报？')),
                content: Text(action == 'restrict'
                    ? t(
                        '會停止此帳戶刊登及聊天。你可以喺管理員後台解除限制。',
                        'This stops the account from posting and chatting. You can reverse it in the admin dashboard.',
                        '将停止此账户刊登及聊天，可在管理员后台解除限制。')
                    : t(
                        '保留原始舉報及審核紀錄。',
                        'The original report and review record will be kept.',
                        '保留原始举报及审核记录。')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('確認', 'Confirm', '确认')))
                ]));
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      if (action == 'restrict') {
        await widget.backend.setUserBlocked(r['targetUserId'] as String, true);
      }
      await widget.backend.resolveChatReport(
          r['id'] as String,
          action == 'dismiss'
              ? 'dismissed'
              : action == 'restrict'
                  ? 'restricted'
                  : 'reviewed');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(t(
                  '操作未確認成功，請刷新後重試。',
                  'Action is not confirmed. Refresh and retry.',
                  '操作尚未确认成功，请刷新后重试。'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Scaffold(
        backgroundColor: Colors.transparent,
        body: ListView(padding: const EdgeInsets.all(20), children: [
          PageHeader(title: t('聊天及用戶舉報', 'Chat and user reports', '聊天及用户举报')),
          if (_busy) const LinearProgressIndicator(),
          StreamBuilder<List<Map<String, dynamic>>>(
              stream: _stream,
              builder: (c, s) {
                if (s.hasError) {
                  return Text(t(
                      '未能載入，或管理權已變更。',
                      'Could not load, or admin access changed.',
                      '未能加载，或管理权限已更改。'));
                }
                if (!s.hasData) return const LinearProgressIndicator();
                if (s.data!.isEmpty) {
                  return Text(t('暫未有舉報', 'No reports yet', '暂无举报'));
                }
                return Column(children: [
                  for (final r in s.data!)
                    CardBlock(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  '${t('被舉報帳戶', 'Reported account', '被举报账户')}: ${r['targetUserId']}'),
                              Text(
                                  '${t('原因', 'Reason', '原因')}: ${r['reason']}'),
                              if ((r['text'] as String? ?? '').isNotEmpty)
                                Text(
                                    '${t('訊息內容', 'Message', '消息内容')}: ${r['text']}'),
                              for (final path
                                  in ((r['photoPaths'] as List?) ?? [])
                                      .whereType<String>())
                                if (path.startsWith('chat_photos/') ||
                                    path.startsWith('circle_photos/'))
                                  CirclePhotoImage(
                                      key: ValueKey('${r['id']}:$path'),
                                      path: path,
                                      language: widget.language),
                              Text(switch (r['status']) {
                                'pending' => t('待處理', 'Pending', '待处理'),
                                'dismissed' => t('無需處理', 'Dismissed', '无需处理'),
                                'restricted' =>
                                  t('已限制帳戶', 'Account restricted', '已限制账户'),
                                _ => t('已審核', 'Reviewed', '已审核')
                              }),
                              if (r['status'] == 'pending')
                                Wrap(spacing: 8, children: [
                                  TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _act(r, 'review'),
                                      child: Text(t(
                                          '標記已審核', 'Mark reviewed', '标记已审核'))),
                                  TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _act(r, 'dismiss'),
                                      child:
                                          Text(t('無需處理', 'Dismiss', '无需处理'))),
                                  TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _act(r, 'restrict'),
                                      child: Text(t(
                                          '限制帳戶', 'Restrict account', '限制账户'))),
                                ])
                            ])),
                  if (s.data!.length >= _limit)
                    TextButton(
                        onPressed: () => setState(() {
                              _limit += 50;
                              _stream = widget.backend
                                  .watchChatReports(limit: _limit);
                            }),
                        child: Text(t('載入更多', 'Load more', '加载更多')))
                ]);
              })
        ]));
  }
}
