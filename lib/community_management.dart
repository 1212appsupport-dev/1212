part of 'main.dart';

const directChatContext = BabyItem(
    id: '',
    title: '',
    ageRange: '',
    condition: '',
    station: '',
    tradeType: TradeType.free,
    trustLine: '',
    sampleColor: AppColors.softBlue,
    sampleIcon: Icons.chat_bubble_outline);

String conversationCollection(String id) =>
    id.startsWith('dm:') ? 'directConversations' : 'conversations';

String directChatId(String first, String second) {
  final ids = [first, second]..sort();
  return 'dm:${ids[0].length}:${ids[0]}${ids[1]}';
}

enum CircleAction { rename, remove, restore, transfer, rotate, close }

class GroupManagementPage extends StatefulWidget {
  const GroupManagementPage(
      {required this.groupId,
      required this.language,
      required this.backend,
      required this.currentUserId,
      this.onOpenMember,
      super.key});
  final String groupId, language, currentUserId;
  final FirebaseBackend backend;
  final void Function(String, String)? onOpenMember;
  @override
  State<GroupManagementPage> createState() => _GroupManagementPageState();
}

class _GroupManagementPageState extends State<GroupManagementPage> {
  bool _busy = false;
  int _memberLimit = 50;
  final _profiles = <String, Future<Map<String, dynamic>?>>{};
  AppText get t => AppText(widget.language);
  Future<bool> _confirm(String title, String details) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) =>
              AlertDialog(title: Text(title), content: Text(details), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(t('取消', 'Cancel', '取消'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(t('確認', 'Confirm', '确认')))
              ])) ??
      false;
  Future<void> _run(CircleAction action,
      {String? uid, String? name, String? description}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.backend
          .manageCircle(widget.groupId, action,
              targetId: uid, name: name, description: description)
          .timeout(const Duration(seconds: 20));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('已確認更新', 'Update confirmed', '已确认更新'))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(
                '未能確認更新，請檢查連線及管理權限後重試。',
                'Update not confirmed. Check your connection and owner access, then retry.',
                '未能确认更新，请检查连接及管理权限后重试。'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(ParentCircle circle) async {
    final name = TextEditingController(text: circle.name),
        about = TextEditingController(text: circle.description);
    final form = GlobalKey<FormState>();
    final values = await showDialog<(String, String)>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(t('更改群組資料', 'Edit group', '更改群组资料')),
                content: Form(
                    key: form,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      TextFormField(
                          controller: name,
                          maxLength: 40,
                          decoration: InputDecoration(
                              labelText: t('群組名稱', 'Group name', '群组名称')),
                          validator: (v) => (v ?? '').trim().length < 2
                              ? t('請輸入至少兩個字', 'Enter at least 2 characters',
                                  '请输入至少两个字')
                              : null),
                      TextFormField(
                          controller: about,
                          maxLength: 160,
                          maxLines: 3,
                          decoration: InputDecoration(
                              labelText: t('簡介', 'About', '简介'))),
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  FilledButton(
                      onPressed: () {
                        if (form.currentState!.validate()) {
                          Navigator.pop(c, (name.text, about.text));
                        }
                      },
                      child: Text(t('儲存', 'Save', '保存')))
                ]));
    if (values != null && mounted) {
      await _run(CircleAction.rename, name: values.$1, description: values.$2);
    }
    // The dialog route can still animate while this future resolves.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    name.dispose();
    about.dispose();
  }

  Widget _members(bool removed) => StreamBuilder<List<String>>(
      stream: widget.backend
          .circleMembers(widget.groupId, removed: removed, limit: _memberLimit),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(t('未能載入成員，請返回重試。',
              'Could not load members. Go back and retry.', '未能加载成员，请返回重试。'));
        }
        if (!snap.hasData) return const LinearProgressIndicator();
        final people =
            snap.data!.where((d) => d != widget.currentUserId).toList();
        if (people.isEmpty) {
          return Text(removed
              ? t('未有移除成員', 'No removed members', '没有移除成员')
              : t('暫時未有其他成員', 'No other members yet', '暂无其他成员'));
        }
        return Column(children: [
          for (final person in people)
            FutureBuilder<Map<String, dynamic>?>(
                future: _profiles.putIfAbsent(
                    person, () => widget.backend.loadPublicProfile(person)),
                builder: (context, profile) {
                  final name = profile.data?['name'] as String? ??
                      t('家長', 'Parent', '家长');
                  return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(name),
                      onTap: () =>
                          widget.onOpenMember?.call(person, widget.groupId),
                      trailing: PopupMenuButton<CircleAction>(
                          enabled: !_busy,
                          onSelected: (action) async {
                            final title = switch (action) {
                              CircleAction.remove =>
                                t('移除 $name？', 'Remove $name?', '移除 $name？'),
                              CircleAction.restore => t('允許 $name 再次加入？',
                                  'Allow $name to rejoin?', '允许 $name 再次加入？'),
                              _ => t(
                                  '將群主轉移畀 $name？',
                                  'Transfer ownership to $name?',
                                  '将群主转移给 $name？')
                            };
                            final detail = action == CircleAction.transfer
                                ? t(
                                    '你會保留成員身分，之後可以自行離開。',
                                    'You remain a member and can leave afterwards.',
                                    '你会保留成员身份，之后可以自行离开。')
                                : action == CircleAction.remove
                                    ? t(
                                        '對方會失去群組存取權，解除限制前不能重新加入。',
                                        'They lose group access and cannot rejoin until you allow it.',
                                        '对方会失去群组存取权，解除限制前不能重新加入。')
                                    : t(
                                        '對方可重新申請加入；不會自動加入。',
                                        'They can join again; this does not add them automatically.',
                                        '对方可重新申请加入，不会自动加入。');
                            if (await _confirm(title, detail) && mounted) {
                              await _run(action, uid: person);
                            }
                          },
                          itemBuilder: (_) => [
                                if (removed)
                                  PopupMenuItem(
                                      value: CircleAction.restore,
                                      child: Text(t('允許再次加入', 'Allow rejoining',
                                          '允许再次加入')))
                                else ...[
                                  PopupMenuItem(
                                      value: CircleAction.remove,
                                      child: Text(
                                          t('移除成員', 'Remove member', '移除成员'))),
                                  PopupMenuItem(
                                      value: CircleAction.transfer,
                                      child: Text(t('轉移群主',
                                          'Transfer ownership', '转移群主'))),
                                ]
                              ]));
                }),
          if (snap.data!.length >= _memberLimit)
            TextButton(
                onPressed: () => setState(() => _memberLimit += 50),
                child: Text(t('載入更多成員', 'Load more members', '加载更多成员')))
        ]);
      });
  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<ParentCircle?>(
          stream: widget.backend.watchCircle(widget.groupId),
          builder: (context, s) {
            final circle = s.data;
            return ListView(padding: const EdgeInsets.all(20), children: [
              PageHeader(title: t('群組管理', 'Group management', '群组管理')),
              if (s.hasError)
                Text(t('未能載入群組', 'Could not load group', '未能加载群组'))
              else if (!s.hasData)
                const LinearProgressIndicator()
              else if (circle!.isClosed ||
                  circle.ownerUserId != widget.currentUserId)
                Text(t(
                    '群組已解散或管理權已轉移。請返回群組列表。',
                    'This group was closed or ownership transferred. Return to the group list.',
                    '群组已解散或管理权已转移，请返回群组列表。'))
              else ...[
                Text(circle.name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text(
                    '${circle.memberCount}/${circle.maxMembers} ${t('人', 'members', '人')}'),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                    onPressed: _busy ? null : () => _rename(circle),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(t('更改群組資料', 'Edit group', '更改群组资料'))),
                if (!circle.isPublic)
                  OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await _confirm(
                                      t('重設邀請碼？', 'Reset invite code?',
                                          '重设邀请码？'),
                                      t(
                                          '舊邀請碼會即時失效，現有成員不受影響。',
                                          'The old code stops working immediately. Existing members stay.',
                                          '旧邀请码会即时失效，现有成员不受影响。')) &&
                                  mounted) {
                                await _run(CircleAction.rotate);
                              }
                            },
                      icon: const Icon(Icons.refresh),
                      label: Text(t('重設邀請碼', 'Reset invite code', '重设邀请码'))),
                const SizedBox(height: 16),
                Text(t('成員', 'Members', '成员'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                _members(false),
                const SizedBox(height: 16),
                Text(t('已移除成員', 'Removed members', '已移除成员'),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                _members(true),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (await _confirm(
                                    t('解散群組？', 'Close group?', '解散群组？'),
                                    t(
                                        '所有成員會即時失去聊天及相片存取權，舊邀請碼亦會失效。此操作不可復原。已下載副本無法收回；資料實體清理按私隱政策處理。',
                                        'All members lose chat and photo access and the invite expires. This cannot be undone. Downloaded copies cannot be recalled; stored records are handled under the privacy policy.',
                                        '所有成员会即时失去聊天及照片存取权，旧邀请码亦会失效。操作不可恢复。已下载副本无法收回，资料实体清理按隐私政策处理。')) &&
                                mounted) {
                              await _run(CircleAction.close);
                            }
                          },
                    icon: const Icon(Icons.group_off_outlined),
                    label: Text(t('解散群組', 'Close group', '解散群组'))),
              ],
              if (_busy) const LinearProgressIndicator(),
            ]);
          }));
}
