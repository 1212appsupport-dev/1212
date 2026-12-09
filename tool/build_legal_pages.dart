import 'dart:convert';
import 'dart:io';
import 'package:app_1212/legal_documents.dart';

void main(List<String> args) {
  final config =
      jsonDecode(File('legal/config.json').readAsStringSync()) as Map;
  final ready = config['publishReady'] == true &&
      config['policyReviewed'] == true &&
      config['accountDeletionReady'] == true &&
      (config['operatorName'] as String).trim().isNotEmpty &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
          .hasMatch(config['supportEmail'] as String);
  if (args.contains('--publish') && !ready) {
    stderr.writeln(
        'Publication blocked: confirm operator, support email, reviewed policy and account deletion readiness first.');
    exitCode = 1;
    return;
  }
  final pending = [
    if ((config['operatorName'] as String).trim().isEmpty)
      '營運者資料 / operator details',
    if (config['policyReviewed'] != true) '正式文件覆核 / final document review',
    if (config['accountDeletionReady'] != true)
      '刪帳戶服務驗收 / account-deletion validation',
  ].join(' · ');
  const escape = HtmlEscape();
  Directory('public/legal').createSync(recursive: true);
  for (final language in ['繁體中文', 'English']) {
    final suffix = language == 'English' ? '-en' : '';
    for (final id in ['terms', 'privacy', 'safety']) {
      final content = legalDocument(id, language);
      final links = ['terms', 'privacy', 'safety']
          .map((page) =>
              '<a href="/legal/$page$suffix.html">${escape.convert(legalDocument(page, language).title)}</a>')
          .join(' · ');
      File('public/legal/$id$suffix.html').writeAsStringSync('''<!doctype html>
<html lang="${language == 'English' ? 'en' : 'zh-Hant'}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
${ready ? '' : '<meta name="robots" content="noindex,nofollow">'}
<title>1212 · ${escape.convert(content.title)}</title>
<style>body{font:17px/1.7 system-ui,sans-serif;color:#302b40;background:#f8f5fc;margin:0}main{max-width:760px;margin:auto;padding:32px 24px}a{color:#604087}.draft{background:#fff0d9;padding:16px;border-radius:12px}p{margin:1.3em 0}h1{font-size:30px}</style></head>
<body><main><nav>1212 · $links</nav><h1>${escape.convert(content.title)}</h1>
${ready ? '' : '<div class="draft">Draft for review — not published. 尚待完成：${escape.convert(pending)}</div>'}
<p>Updated / 更新：$legalRevision</p>
${content.sections.map((section) => '<p>${escape.convert(section)}</p>').join('\n')}
${ready ? '<p>${escape.convert(config['operatorName'])} · <a href="mailto:${escape.convert(config['supportEmail'])}">${escape.convert(config['supportEmail'])}</a></p>' : ''}
<p><a href="/legal/$id${suffix.isEmpty ? '-en' : ''}.html">${suffix.isEmpty ? 'English' : '繁體中文'}</a></p>
</main></body></html>''');
    }
  }
  stdout.writeln(
      'Generated 6 legal pages (${ready ? 'publication ready' : 'draft only'}).');
}
