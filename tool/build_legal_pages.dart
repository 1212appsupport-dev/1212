import 'dart:convert';
import 'dart:io';
import 'package:app_1212/legal_documents.dart';

void main(List<String> args) {
  final config =
      jsonDecode(File('legal/config.json').readAsStringSync()) as Map;
  final ready = legalPublicationReady(config);
  if (args.contains('--publish') && !ready) {
    stderr.writeln(
        'Publication blocked: confirm reviewed documents, operator, contact and accurate service-readiness disclosure.');
    exitCode = 1;
    return;
  }
  final pending = [
    if ((config['operatorName'] as String).trim().isEmpty)
      '營運者資料 / operator details',
    if (config['policyReviewed'] != true) '正式文件覆核 / final document review',
    if (config['accountDeletionReady'] != legalAccountDeletionReady)
      '服務現況不符 / service-readiness disclosure mismatch',
  ].join(' · ');
  const escape = HtmlEscape();
  Directory('public/legal').createSync(recursive: true);
  for (final language in ['繁體中文', 'English']) {
    final suffix = language == 'English' ? '-en' : '';
    for (final id in legalDocumentIds) {
      final content = legalDocument(id, language);
      final links = legalDocumentIds
          .map((page) =>
              '<a href="/legal/$page$suffix.html">${escape.convert(legalDocument(page, language).title)}</a>')
          .join(' · ');
      final english = language == 'English';
      final notice = legalAccountDeletionReady
          ? ''
          : english
              ? 'Automated cloud account deletion is not enabled. Email support to request follow-up; sending an email does not confirm erasure.'
              : '雲端自動刪帳戶未啟用。可電郵客服跟進申請；寄出電郵不代表資料已刪除。';
      final request =
          Uri(scheme: 'mailto', path: legalSupportEmail, queryParameters: {
        'subject': '1212 account and data deletion request',
        'body': english
            ? 'Please delete my account / specific data.\nAccount sign-in email or phone:\nRequested scope:\nDo not include passwords, verification codes or identity document photos.'
            : '請刪除我的帳戶／指定資料。\n登入電郵或電話：\n申請範圍：\n請勿提供密碼、驗證碼或身分證照片。'
      });
      File('public/legal/$id$suffix.html').writeAsStringSync('''<!doctype html>
<html lang="${language == 'English' ? 'en' : 'zh-Hant'}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
${ready ? '' : '<meta name="robots" content="noindex,nofollow">'}
<title>1212 · ${escape.convert(content.title)}</title>
<style>body{font:17px/1.7 system-ui,sans-serif;color:#302b40;background:linear-gradient(135deg,#edf6fd,#f4f0fc,#fff0f6);margin:0}main{max-width:760px;margin:auto;padding:32px 24px}a{color:#51529b;text-underline-offset:3px}.draft{background:#fff0d9;padding:16px;border-radius:12px}.notice{background:#fff;border-left:4px solid #51529b;padding:16px}p{margin:1.3em 0;overflow-wrap:anywhere}h1{font-size:clamp(26px,5vw,34px);line-height:1.3}nav{line-height:2}</style></head>
<body><main><nav>1212 · $links</nav><h1>${escape.convert(content.title)}</h1>
${ready ? '' : '<div class="draft">Draft for review — not published. 尚待完成：${escape.convert(pending)}</div>'}
<p>${english ? 'Updated' : '更新日期'}: $legalRevision</p>
${id == 'privacy' || id == 'delete-account' ? '<aside class="notice">${escape.convert(notice)} <a href="/legal/delete-account$suffix.html">${english ? 'Account and data requests' : '帳戶及資料申請'}</a></aside>' : ''}
${id == 'delete-account' ? '<p><a href="${escape.convert(request.toString())}">${english ? 'Open a deletion-request email draft' : '開啟刪除申請電郵草稿'}</a></p>' : ''}
${content.sections.map((section) => '<p>${escape.convert(section)}</p>').join('\n')}
${ready ? '<p>${escape.convert(config['operatorName'])} · <a href="mailto:${escape.convert(config['supportEmail'])}">${escape.convert(config['supportEmail'])}</a></p>' : ''}
<p><a href="/legal/$id${suffix.isEmpty ? '-en' : ''}.html">${suffix.isEmpty ? 'English' : '繁體中文'}</a></p>
</main></body></html>''');
    }
  }
  File('public/index.html').writeAsStringSync(
      '''<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>1212 · 平台文件</title></head><body style="font:18px/1.8 system-ui;background:#edf6fd;color:#302b40;max-width:760px;margin:auto;padding:24px"><h1>1212</h1><p>平台文件 · Platform documents</p>
${[
    '繁體中文',
    'English'
  ].map((language) => '<h2>$language</h2><ul>${legalDocumentIds.map((id) => '<li><a href="${legalDocumentUrl(id, language)}">${escape.convert(legalDocument(id, language).title)}</a></li>').join('')}</ul>').join('\n')}
<p>${escape.convert(legalOperatorName)} · <a href="mailto:$legalSupportEmail">$legalSupportEmail</a></p></body></html>''');
  stdout.writeln(
      'Generated 8 legal pages (${ready ? 'current policy publication ready' : 'draft only'}). Store release ready: ${legalStoreReleaseReady(config)}.');
}
