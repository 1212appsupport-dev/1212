import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart'
    show AuthorizationStatus;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import 'firebase_options.dart';
import 'push_notifications.dart';
import 'legal_documents.dart';
import 'saved_items.dart';
import 'social_counts.dart';
import 'notification_events.dart';
export 'notification_events.dart' show AppNotice;
import 'reputation.dart';
import 'pending_writes.dart';
import 'price_offer.dart';
export 'price_offer.dart';
import 'saved_search.dart';
import 'admin_identity.dart';
import 'circle_photo_outbox.dart';
import 'account_cleanup.dart';
part 'community_management.dart';
part 'support_contact.dart';
part 'chat_safety.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TwelveTwelveApp());
}

class TwelveTwelveApp extends StatelessWidget {
  const TwelveTwelveApp({this.initialState, this.confirmTrade, super.key});
  final Future<Conversation> Function(Conversation)? confirmTrade;
  final AppState? initialState;

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.action,
        primary: AppColors.action,
        onPrimary: Colors.white,
        secondary: AppColors.pink,
        onSecondary: AppColors.ink,
        primaryContainer: AppColors.headerBlue,
        onPrimaryContainer: AppColors.action,
        secondaryContainer: AppColors.softPink,
        onSecondaryContainer: AppColors.action,
        surface: Colors.white,
        onSurface: AppColors.ink,
      ),
      scaffoldBackgroundColor: Colors.white,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '1212',
      theme: baseTheme.copyWith(
        textTheme: baseTheme.textTheme.merge(const TextTheme(
          bodyLarge: TextStyle(fontSize: 17),
          bodyMedium: TextStyle(fontSize: 15),
          bodySmall: TextStyle(fontSize: 13),
          labelLarge: TextStyle(fontSize: 15),
          labelMedium: TextStyle(fontSize: 13),
          labelSmall: TextStyle(fontSize: 12),
          titleMedium: TextStyle(fontSize: 17),
          titleSmall: TextStyle(fontSize: 15),
        )),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)))),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                side: const BorderSide(color: AppColors.line))),
        iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(minimumSize: const Size(44, 44))),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.line)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  const BorderSide(color: AppColors.action, width: 1.5)),
        ),
        searchBarTheme: SearchBarThemeData(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: const WidgetStatePropertyAll(AppColors.softPurple),
          textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 16, color: AppColors.ink)),
          hintStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 16, color: AppColors.muted)),
          shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
        navigationBarTheme: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                fontSize: 14,
                color: states.contains(WidgetState.selected)
                    ? AppColors.action
                    : AppColors.muted,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : FontWeight.w500,
              )),
        ),
      ),
      home: AppShell(initialState: initialState, confirmTrade: confirmTrade),
    );
  }
}

class AppColors {
  static const pink = Color(0xFFE983B1);
  static const softPink = Color(0xFFFFEFF6);
  static const blue = Color(0xFF8DCBF3);
  static const softBlue = Color(0xFFEAF7FF);
  static const purple = Color(0xFFBBA7F2);
  static const softPurple = Color(0xFFF1EAFF);
  static const action = Color(0xFF5054A1);
  static const purpleInk = Color(0xFF62408E);
  static const canvas = Color(0xFFF3F1FC);
  static const line = Color(0xFFD8D8EF);
  static const ink = Color(0xFF303246);
  static const muted = Color(0xFF66657C);
  static const headerBlue = Color(0xFFDCE8FC);
  static const headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD7EEFD), Color(0xFFE7E2FC), Color(0xFFF8DCEB)],
  );
  static const pageGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDF6FD), Color(0xFFF4F0FC), Color(0xFFFFF0F6)],
  );
  static const green = Color(0xFF26734C);
  static const yellow = Color(0xFFE9B949);
  static const red = Color(0xFFB83F59);
}

class AppText {
  const AppText(this.language);
  final String language;

  String call(String zhHant, String en, String zhHans) {
    return switch (language) {
      'English' => en,
      '简体中文' => zhHans,
      _ => zhHant,
    };
  }

  String value(String value) {
    if (value == '私訊') return call('私訊', 'Private chat', '私信');
    if (value == '速遞到付') {
      return call('速遞到付（自行安排）',
          'Courier — recipient pays postage (arrange privately)', '快递到付（自行安排）');
    }
    final ui = kUiCopy[value];
    if (ui != null) return call(value, ui.$1, ui.$2);
    if (language != 'English') return value;
    if (value == '香港') return 'Hong Kong Island';
    const stations = <String, String>{
      '堅尼地城': 'Kennedy Town',
      '香港大學': 'HKU',
      '西營盤': 'Sai Ying Pun',
      '上環': 'Sheung Wan',
      '中環': 'Central',
      '金鐘': 'Admiralty',
      '灣仔': 'Wan Chai',
      '銅鑼灣': 'Causeway Bay',
      '天后': 'Tin Hau',
      '炮台山': 'Fortress Hill',
      '北角': 'North Point',
      '鰂魚涌': 'Quarry Bay',
      '太古': 'Tai Koo',
      '西灣河': 'Sai Wan Ho',
      '筲箕灣': 'Shau Kei Wan',
      '杏花邨': 'Heng Fa Chuen',
      '柴灣': 'Chai Wan',
      '兒童相機': 'Kids camera',
      '太古爸媽圈': 'Tai Koo Parents',
      'Playgroup 交換圈': 'Playgroup Swap Circle',
      '屋苑交收圈': 'Neighbourhood Handover Circle',
      '海洋公園': 'Ocean Park',
      '黃竹坑': 'Wong Chuk Hang',
      '利東': 'Lei Tung',
      '海怡半島': 'South Horizons',
      '香港': 'Hong Kong',
      '尖沙咀': 'Tsim Sha Tsui',
      '尖東': 'East Tsim Sha Tsui',
      '佐敦': 'Jordan',
      '紅磡': 'Hung Hom',
      '黃埔': 'Whampoa',
      '何文田': 'Ho Man Tin',
      '土瓜灣': 'To Kwa Wan',
      '宋皇臺': 'Sung Wong Toi',
      '啟德': 'Kai Tak',
      '鑽石山': 'Diamond Hill',
      '黃大仙': 'Wong Tai Sin',
      '樂富': 'Lok Fu',
      '九龍塘': 'Kowloon Tong',
      '石硤尾': 'Shek Kip Mei',
      '旺角東': 'Mong Kok East',
      '太子': 'Prince Edward',
      '旺角': 'Mong Kok',
      '油麻地': 'Yau Ma Tei',
      '美孚': 'Mei Foo',
      '荔枝角': 'Lai Chi Kok',
      '長沙灣': 'Cheung Sha Wan',
      '深水埗': 'Sham Shui Po',
      '九龍灣': 'Kowloon Bay',
      '牛頭角': 'Ngau Tau Kok',
      '觀塘': 'Kwun Tong',
      '藍田': 'Lam Tin',
      '油塘': 'Yau Tong',
      '彩虹': 'Choi Hung',
      '九龍': 'Kowloon',
      '奧運': 'Olympic',
      '南昌': 'Nam Cheong',
      '柯士甸': 'Austin',
      '會展': 'Exhibition Centre',
      '香港西九龍': 'Hong Kong West Kowloon',
      '荃灣': 'Tsuen Wan',
      '大窩口': 'Tai Wo Hau',
      '葵興': 'Kwai Hing',
      '葵芳': 'Kwai Fong',
      '荔景': 'Lai King',
      '青衣': 'Tsing Yi',
      '欣澳': 'Sunny Bay',
      '東涌': 'Tung Chung',
      '機場': 'Airport',
      '博覽館': 'AsiaWorld-Expo',
      '迪士尼': 'Disneyland Resort',
      '屯門': 'Tuen Mun',
      '兆康': 'Siu Hong',
      '天水圍': 'Tin Shui Wai',
      '朗屏': 'Long Ping',
      '元朗': 'Yuen Long',
      '錦上路': 'Kam Sheung Road',
      '荃灣西': 'Tsuen Wan West',
      '顯徑': 'Hin Keng',
      '大圍': 'Tai Wai',
      '沙田': 'Sha Tin',
      '車公廟': 'Che Kung Temple',
      '沙田圍': 'Sha Tin Wai',
      '第一城': 'City One',
      '石門': 'Shek Mun',
      '大水坑': 'Tai Shui Hang',
      '恒安': 'Heng On',
      '馬鞍山': 'Ma On Shan',
      '烏溪沙': 'Wu Kai Sha',
      '火炭': 'Fo Tan',
      '馬場': 'Racecourse',
      '大學': 'University',
      '大埔墟': 'Tai Po Market',
      '太和': 'Tai Wo',
      '粉嶺': 'Fanling',
      '上水': 'Sheung Shui',
      '羅湖': 'Lo Wu',
      '落馬洲': 'Lok Ma Chau',
      '將軍澳': 'Tseung Kwan O',
      '坑口': 'Hang Hau',
      '寶琳': 'Po Lam',
      '康城': 'LOHAS Park',
      '調景嶺': 'Tiu Keng Leng',
    };
    if (value.contains(' / ')) {
      return value.split(' / ').map(this.value).join(' / ');
    }
    final station =
        value.endsWith('站') ? value.substring(0, value.length - 1) : value;
    final translatedStation = stations[station];
    if (translatedStation != null) {
      return value.endsWith('站')
          ? '$translatedStation Station'
          : translatedStation;
    }
    const labels = <String, String>{
      '玩具': 'Toys',
      '傢俬': 'Furniture',
      '日常用品': 'Everyday items',
      '餵食用品': 'Feeding items',
      '日常護理': 'Care items',
      '出行用品': 'Travel gear',
      '書本教材': 'Books & learning',
      '繪本': 'Picture books',
      '積木': 'Building blocks',
      '其他': 'Other',
      '全新未拆': 'New, unopened',
      '全新未用（無包裝）': 'New and unused (no packaging)',
      '九成新': 'Like new',
      '七成新或以下': 'Used',
      '已清潔': 'Cleaned',
      '需自行清潔': 'Needs cleaning',
      '0-3 個月': '0–3 months',
      '3-6 個月': '3–6 months',
      '6-9 個月': '6–9 months',
      '9-12 個月': '9–12 months',
      '12-18 個月': '12–18 months',
      '18-24 個月': '18–24 months',
      '2-3 歲': '2–3 years',
      '3-4 歲': '3–4 years',
      '4-6 歲': '4–6 years',
      '6 歲以上': 'Over 6 years',
      '免費送贈': 'Free',
      '出售': 'For sale',
      '以物易物': 'Swap',
      '免費': 'Free',
      '可交換': 'Swap',
      '最近刊登': 'Recently listed',
      '價錢低至高': 'Price: low to high',
      '價錢高至低': 'Price: high to low',
      '免費／交換優先': 'Free / swaps first',
      '全部': 'All',
      '全部物品': 'All items',
      '刊登中': 'Active',
      '已暫停': 'Paused',
      '已完成': 'Completed',
      '已售出': 'Sold',
      '已送出': 'Given away',
      '已下架': 'Removed',
      '已刪除': 'Deleted',
      '購買': 'Buying',
      '售賣': 'Selling',
      '交換': 'Swap',
      '剛剛刊登': 'Just listed',
      '置頂': 'Boosted',
      '接受交換提議': 'Open to swap offers',
      '收到評價': 'Review received',
      '等待對方評價': 'Waiting for a review',
      '交易完成': 'Trade completed',
      '交換完成': 'Swap completed',
      '取消收藏': 'Remove from favorites',
      '收藏': 'Add to favorites',
      '香港': 'Hong Kong Island',
      '九龍': 'Kowloon',
      '新界': 'New Territories',
      '上門收取': 'Pickup',
      '面交': 'Meet-up',
      '速遞到付': 'Courier (cash on delivery)',
    };
    return labels[value] ?? value;
  }
}

const kUiCopy = <String, (String, String)>{
  'Firebase 初始化：連線中': (
    'Firebase initialization: connecting',
    'Firebase 初始化：连接中'
  ),
  'Firebase 初始化：失敗': ('Firebase initialization: failed', 'Firebase 初始化：失败'),
  'Auth：失敗': ('Auth: failed', 'Auth：失败'),
  'Auth：OK': ('Auth: OK', 'Auth：OK'),
  'Firestore 帳戶寫入/讀取：OK': (
    'Firestore account write/read: OK',
    'Firestore 账户写入/读取：OK'
  ),
  'Firestore 帳戶寫入/讀取：失敗': (
    'Firestore account write/read: failed',
    'Firestore 账户写入/读取：失败'
  ),
  'Firestore 刊登讀取：OK': ('Firestore listing read: OK', 'Firestore 刊登读取：OK'),
  'Firestore 刊登讀取：失敗': ('Firestore listing read: failed', 'Firestore 刊登读取：失败'),
  'Storage：未登入未測試': (
    'Storage: not tested; sign-in required',
    'Storage：未登录，未测试'
  ),
  'Storage 相片上載：OK': ('Storage photo upload: OK', 'Storage 照片上传：OK'),
  'Storage 相片上載：未啟用或未授權': (
    'Storage photo upload: unavailable or unauthorized',
    'Storage 照片上传：未启用或未授权'
  ),
  '相片': ('Photo', '照片'),
  'Photo': ('Photo', '照片'),
  '照片': ('Photo', '照片'),
  '取消': ('Cancel', '取消'),
  '確認': ('Confirm', '确认'),
  '刪除': ('Delete', '删除'),
  '保存': ('Save', '保存'),
  '稍後': ('Later', '稍后'),
  '手機': ('Phone', '手机'),
  '知道': ('OK', '知道'),
  '舉報物品': ('Report item', '举报物品'),
  '騷擾或不當內容': ('Harassment or inappropriate content', '骚扰或不当内容'),
  '包含私人資料': ('Contains private information', '包含私人资料'),
  '虛假或與交易無關': ('False or unrelated to this trade', '虚假或与交易无关'),
  '請先登入': ('Sign in to continue', '请先登录'),
  '登入後可以發布、收藏、聊天同評價。': (
    'Sign in to post, save favorites, chat and review.',
    '登录后可以刊登、收藏、聊天和评价。'
  ),
  '帳戶已被暫停': ('Account suspended', '账户已被暂停'),
  '此帳戶暫時不能發布、聊天、交換或收藏。': (
    'This account cannot currently post, chat, swap or save favorites.',
    '此账户暂时不能刊登、聊天、交换或收藏。'
  ),
  '已收到舉報，之後會交由管理員審核': ('Report received for admin review.', '已收到举报，稍后由管理员审核。'),
  '已重置測試物品同訊息': ('Sample items and messages reset.', '已重置测试物品和消息。'),
  '刪除刊登？': ('Delete listing?', '删除刊登？'),
  '刊登已刪除': ('Listing deleted.', '刊登已删除。'),
  '刊登已更新': ('Listing updated.', '刊登已更新。'),
  '未能加入相片，請再試一次。': (
    'Could not add the photo. Please try again.',
    '未能加入照片，请再试一次。'
  ),
  '更新失敗，請稍後再試。': ('Could not save changes. Please try again.', '更新失败，请稍后再试。'),
  '發布失敗，請稍後再試。': ('Could not post this item. Please try again.', '刊登失败，请稍后再试。'),
  '未能完成登入，請稍後再試。': ('Could not sign in. Please try again.', '未能完成登录，请稍后再试。'),
  '雲端同步暫時失敗，資料已先保存在本機。': (
    'Sync is temporarily unavailable. Your changes are saved on this device.',
    '云端同步暂时失败，资料已保存在此设备。'
  ),
  'Google 登入未能完成，請稍後再試。': (
    'Google sign-in could not be completed. Please try again.',
    'Google 登录未能完成，请稍后再试。'
  ),
  'Apple 登入未能完成，請稍後再試。': (
    'Apple sign-in could not be completed. Please try again.',
    'Apple 登录未能完成，请稍后再试。'
  ),
  '物品描述不符': ('Item not as described', '物品描述不符'),
  '疑似危險用品': ('Potentially unsafe item', '疑似危险用品'),
  '衛生問題': ('Hygiene concern', '卫生问题'),
  '可疑用戶': ('Suspicious account', '可疑用户'),
  '其他': ('Other', '其他'),
  '用戶': ('Users', '用户'),
  '刊登': ('Listings', '刊登'),
  '對話': ('Chats', '对话'),
  '舉報': ('Reports', '举报'),
  '已下架': ('Removed', '已下架'),
  '已限制': ('Restricted', '已限制'),
  '恢復': ('Restore', '恢复'),
  '下架': ('Remove', '下架'),
  '查看': ('View', '查看'),
  '解除': ('Unrestrict', '解除'),
  '限制': ('Restrict', '限制'),
  '睇物品': ('View item', '看物品'),
  '恢復物品': ('Restore item', '恢复物品'),
  '下架物品': ('Remove item', '下架物品'),
  '恢復刊登': ('Resume listing', '恢复刊登'),
  '下架刊登': ('Remove listing', '下架刊登'),
  '解除限制': ('Unrestrict', '解除限制'),
  '限制用戶': ('Restrict user', '限制用户'),
  '暫時冇刊登': ('No listings yet', '暂时没有刊登'),
  '編輯': ('Edit', '编辑'),
  '暫停': ('Pause', '暂停'),
  '標記完成': ('Mark complete', '标记完成'),
  '標記已送出': ('Mark given', '标记已送出'),
  '給對方評價': ('Review partner', '给对方评价'),
  '已評價': ('Reviewed', '已评价'),
  '刪除刊登': ('Delete listing', '删除刊登'),
  '餵食用品及日常護理只接受全新未使用物品': (
    'Feeding and personal-care items must be new and unused.',
    '喂食用品及日常护理只接受全新未使用物品。'
  ),
  '速遞到付': (
    'Courier — recipient pays postage (arrange privately)',
    '快递到付（自行安排）'
  ),
  '賣家': ('Seller', '卖家'),
  '賣家媽媽': ('Seller', '卖家妈妈'),
  '你': ('You', '你'),
  '交換物品': ('Swap item', '交换物品'),
  '玩具': ('Toys', '玩具'),
  '傢俬': ('Furniture', '家具'),
  '日常用品': ('Daily essentials', '日常用品'),
  '餵食用品': ('Feeding', '喂食用品'),
  '日常護理': ('Personal care', '日常护理'),
  '出行用品': ('Travel gear', '出行用品'),
  '書本教材': ('Books & learning', '书本教材'),
  '繪本': ('Picture books', '绘本'),
  '積木': ('Building blocks', '积木'),
  '全新未拆': ('New, sealed', '全新未拆'),
  '全新未用（無包裝）': ('Unused, without packaging', '全新未用（无包装）'),
  '九成新': ('Like new', '九成新'),
  '七成新或以下': ('Used', '七成新或以下'),
  '已清潔': ('Cleaned', '已清洁'),
  '需自行清潔': ('Needs cleaning', '需自行清洁'),
  '上門收取': ('Pickup', '上门收取'),
  '面交': ('Meet-up', '面交'),
  '免費送贈': ('Free giveaway', '免费送赠'),
  '出售': ('For sale', '出售'),
  '以物易物': ('Swap', '以物易物'),
  '免費': ('Free', '免费'),
  '可交換': ('Swap', '可交换'),
  '最近刊登': ('Recently listed', '最近刊登'),
  '價錢低至高': ('Price: low to high', '价钱低至高'),
  '價錢高至低': ('Price: high to low', '价钱高至低'),
  '免費／交換優先': ('Free / swaps first', '免费／交换优先'),
  '全部': ('All', '全部'),
  '全部物品': ('All items', '全部物品'),
  '刊登中': ('Active', '刊登中'),
  '已暫停': ('Paused', '已暂停'),
  '已完成': ('Completed', '已完成'),
  '已售出': ('Sold', '已售出'),
  '已保留': ('On hold', '已保留'),
  '已交換': ('Swapped', '已交换'),
  '已送出': ('Given away', '已送出'),
  '已刪除': ('Deleted', '已删除'),
  '購買': ('Buying', '购买'),
  '售賣': ('Selling', '售卖'),
  '交換': ('Swap', '交换'),
  '剛剛刊登': ('Just listed', '刚刚刊登'),
  '置頂': ('Boosted', '置顶'),
  '接受交換提議': ('Open to swap offers', '接受交换提议'),
  '收到評價': ('Review received', '收到评价'),
  '等待對方評價': ('Waiting for a review', '等待对方评价'),
  '交易完成': ('Trade completed', '交易完成'),
  '交換完成': ('Swap completed', '交换完成'),
  '取消收藏': ('Remove favorite', '取消收藏'),
  '收藏': ('Favorite', '收藏'),
  '0-3 個月': ('0–3 months', '0-3 个月'),
  '3-6 個月': ('3–6 months', '3-6 个月'),
  '6-9 個月': ('6–9 months', '6-9 个月'),
  '9-12 個月': ('9–12 months', '9-12 个月'),
  '12-18 個月': ('12–18 months', '12-18 个月'),
  '18-24 個月': ('18–24 months', '18-24 个月'),
  '2-3 歲': ('2–3 years', '2-3 岁'),
  '3-4 歲': ('3–4 years', '3-4 岁'),
  '4-6 歲': ('4–6 years', '4-6 岁'),
  '6 歲以上': ('Over 6 years', '6 岁以上'),
};

enum TradeType { free, sale, swap }

enum ListingStatus { active, paused, held, completed, blocked, deleted }

const kAgeRanges = [
  '0-3 個月',
  '3-6 個月',
  '6-9 個月',
  '9-12 個月',
  '12-18 個月',
  '18-24 個月',
  '2-3 歲',
  '3-4 歲',
  '4-6 歲',
  '6 歲以上',
];

const kConditions = ['全新未拆', '全新未用（無包裝）', '九成新', '七成新或以下'];

const kCategories = ['玩具', '傢俬', '日常用品', '餵食用品', '日常護理', '出行用品', '書本教材'];
const kHygieneCategories = ['餵食用品', '日常用品', '日常護理'];
const kMtrStationsByRegion = {
  '香港': [
    '堅尼地城',
    '香港大學',
    '西營盤',
    '上環',
    '中環',
    '金鐘',
    '灣仔',
    '銅鑼灣',
    '天后',
    '炮台山',
    '北角',
    '鰂魚涌',
    '太古',
    '西灣河',
    '筲箕灣',
    '杏花邨',
    '柴灣',
    '海洋公園',
    '黃竹坑',
    '利東',
    '海怡半島',
    '香港',
  ],
  '九龍': [
    '尖沙咀',
    '尖東',
    '佐敦',
    '紅磡',
    '黃埔',
    '何文田',
    '土瓜灣',
    '宋皇臺',
    '啟德',
    '鑽石山',
    '黃大仙',
    '樂富',
    '九龍塘',
    '石硤尾',
    '旺角東',
    '太子',
    '旺角',
    '油麻地',
    '美孚',
    '荔枝角',
    '長沙灣',
    '深水埗',
    '九龍灣',
    '牛頭角',
    '觀塘',
    '藍田',
    '油塘',
    '彩虹',
    '九龍',
    '奧運',
    '南昌',
    '柯士甸',
    '會展',
    '香港西九龍',
  ],
  '新界': [
    '荃灣',
    '大窩口',
    '葵興',
    '葵芳',
    '荔景',
    '青衣',
    '欣澳',
    '東涌',
    '機場',
    '博覽館',
    '迪士尼',
    '屯門',
    '兆康',
    '天水圍',
    '朗屏',
    '元朗',
    '錦上路',
    '荃灣西',
    '顯徑',
    '大圍',
    '沙田',
    '車公廟',
    '沙田圍',
    '第一城',
    '石門',
    '大水坑',
    '恒安',
    '馬鞍山',
    '烏溪沙',
    '火炭',
    '馬場',
    '大學',
    '大埔墟',
    '太和',
    '粉嶺',
    '上水',
    '羅湖',
    '落馬洲',
    '將軍澳',
    '坑口',
    '寶琳',
    '康城',
    '調景嶺',
  ],
};

const kLanguages = ['繁體中文', 'English', '简体中文'];

bool isCloudPhotoPath(String path) =>
    path.startsWith('http://') || path.startsWith('https://');

bool isHongKongPhoneNumber(String phoneNumber) => RegExp(r'^\+852\d{8}$')
    .hasMatch(phoneNumber.replaceAll(RegExp(r'[\s()-]'), ''));

class FirebaseBackend {
  FirebaseBackend._(this.enabled);

  final bool enabled;
  String? get userId => enabled ? FirebaseAuth.instance.currentUser?.uid : null;

  static Future<FirebaseBackend> connect() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return FirebaseBackend._(true);
    } catch (_) {
      return FirebaseBackend._(false);
    }
  }

  Future<void> saveAccount(AccountProfile account) async {
    if (!enabled) return;
    final data = account.toJson()
      ..remove('avatarPath')
      ..remove('lastSeenAt');
    data.removeWhere((_, value) => value == null);
    final store = FirebaseFirestore.instance;
    await store
        .doc('accounts/${account.userId}')
        .set(data, SetOptions(merge: true));
    await store.doc('publicProfiles/${account.userId}').set({
      'name': account.name,
      'avatarUrl': account.avatarUrl,
    });
  }

  Stream<Map<String, dynamic>?> watchPublicProfile(String uid) =>
      FirebaseFirestore.instance
          .doc('publicProfiles/$uid')
          .snapshots()
          .map((doc) => doc.data());

  Future<Map<String, dynamic>?> loadPublicProfile(String uid) async {
    if (!enabled) return null;
    return (await FirebaseFirestore.instance.doc('publicProfiles/$uid').get())
        .data();
  }

  Future<void> saveFollowedUsers(
      String userId, Iterable<String> followedUserIds) async {
    if (!enabled) return;
    await FirebaseFirestore.instance.collection('accounts').doc(userId).set(
      {
        'followedUserIds': followedUserIds.toList(),
        'followedUsersUpdatedAt': DateTime.now().toIso8601String(),
      },
      SetOptions(merge: true),
    );
  }

  Future<List<String>?> loadFollowedUsers(String userId) async {
    if (!enabled) return null;
    final doc = await FirebaseFirestore.instance
        .collection('accounts')
        .doc(userId)
        .get();
    final userIds = doc.data()?['followedUserIds'] as List<dynamic>?;
    return userIds?.whereType<String>().toList();
  }

  Future<void> deleteCurrentAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (!enabled || user == null) throw StateError('Sign in required');
    final token = await user.getIdToken(true);
    final project = DefaultFirebaseOptions.currentPlatform.projectId;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.postUrl(Uri.https(
          'asia-east2-$project.cloudfunctions.net', '/deleteMyAccount'));
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'confirm': 'DELETE'}));
      final response =
          await request.close().timeout(const Duration(minutes: 3));
      final body = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
      if (response.statusCode != 200 || jsonDecode(body)['deleted'] != true) {
        throw StateError('Deletion service unavailable or cleanup incomplete');
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<void> saveFavorites(
      String uid, Map<String, ({bool value, int revision})> changes) async {
    if (!enabled || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed');
    }
    final ref = FirebaseFirestore.instance.doc('accounts/$uid');
    final add =
        changes.entries.where((e) => e.value.value).map((e) => e.key).toList();
    final remove =
        changes.entries.where((e) => !e.value.value).map((e) => e.key).toList();
    if (add.isNotEmpty) {
      await ref.set({'favoriteItemIds': FieldValue.arrayUnion(add)},
          SetOptions(merge: true));
    }
    if (remove.isNotEmpty) {
      await ref.set({'favoriteItemIds': FieldValue.arrayRemove(remove)},
          SetOptions(merge: true));
    }
  }

  Stream<List<String>> watchFavorites(String uid) => FirebaseFirestore.instance
      .doc('accounts/$uid')
      .snapshots()
      .map((doc) => ((doc.data()?['favoriteItemIds'] as List?) ?? [])
          .whereType<String>()
          .toList());

  Future<String?> loadProfileName(String userId) async {
    if (!enabled) return null;
    final doc = await FirebaseFirestore.instance
        .collection('accounts')
        .doc(userId)
        .get();
    return doc.data()?['name'] as String?;
  }

  Future<String?> loadProfilePhotoUrl(String userId) async {
    if (!enabled) return null;
    final doc = await FirebaseFirestore.instance
        .collection('accounts')
        .doc(userId)
        .get();
    return doc.data()?['avatarUrl'] as String?;
  }

  Future<String?> loadChildAgeRange(String uid) async {
    if (!enabled) return null;
    return (await FirebaseFirestore.instance.doc('accounts/$uid').get())
        .data()?['childAgeRange'] as String?;
  }

  Future<Map<String, String>?> loadFamilySurvey(String userId) async {
    if (!enabled) return null;
    final doc = await FirebaseFirestore.instance
        .collection('accounts')
        .doc(userId)
        .get();
    final survey = doc.data()?['familySurvey'] as Map<String, dynamic>?;
    return survey?.map((key, value) => MapEntry(key, value.toString()));
  }

  Future<AccountProfile?> signIn(String method) async {
    if (!enabled) return null;
    if (method == 'Google') return _signInWithGoogle();
    if (method == 'Apple') return _signInWithApple();
    throw FirebaseAuthException(code: 'unsupported-sign-in-method');
  }

  String _generateNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  String _sha256ofString(String input) =>
      sha256.convert(utf8.encode(input)).toString();

  Future<AccountProfile?> _signInWithApple() async {
    if (!Platform.isIOS && !Platform.isMacOS) {
      throw FirebaseAuthException(
        code: 'apple-login-needs-apple-platform',
        message: 'Apple 登入暫時只接 iOS；Android 需要 Apple Service ID。',
      );
    }
    final rawNonce = _generateNonce();
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: _sha256ofString(rawNonce),
    );
    final idToken = appleCredential.identityToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-apple-id-token',
        message: 'Apple 登入未能取得 idToken',
      );
    }
    final personName = AppleFullPersonName(
      givenName: appleCredential.givenName,
      familyName: appleCredential.familyName,
    );
    final credential = AppleAuthProvider.credentialWithIDToken(
      idToken,
      rawNonce,
      personName,
    );
    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) return null;
    final fullName = [
      appleCredential.givenName,
      appleCredential.familyName,
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' ');
    return AccountProfile(
      userId: user.uid,
      name: user.displayName ?? (fullName.isEmpty ? 'Apple 用戶' : fullName),
      signInMethod: 'Apple',
      lastActiveAt: DateTime.now(),
    );
  }

  Future<AccountProfile?> _signInWithGoogle() async {
    await GoogleSignIn.instance.initialize();
    final googleUser = await GoogleSignIn.instance.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-google-id-token',
        message: 'Google 登入未能取得 idToken',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) return null;
    return AccountProfile(
      userId: user.uid,
      name: user.displayName ?? googleUser.displayName ?? 'Google 用戶',
      signInMethod: 'Google',
      lastActiveAt: DateTime.now(),
      avatarUrl: user.photoURL,
    );
  }

  Future<String?> sendPhoneCode(String phoneNumber,
      {required bool Function() isCurrent,
      required ValueChanged<AccountProfile> onVerified,
      required bool Function() beginAutomaticVerification,
      required ValueChanged<Object> onFailure}) async {
    if (!enabled) throw FirebaseAuthException(code: 'firebase-disabled');
    final normalized = normalizeHongKongPhoneNumber(phoneNumber);
    if (!isHongKongPhoneNumber(normalized)) {
      throw FirebaseAuthException(code: 'hk-phone-only');
    }
    final completer = Completer<String?>();
    void fail(Object error) {
      if (!isCurrent()) return;
      if (!completer.isCompleted) {
        completer.completeError(error);
      } else {
        onFailure(error);
      }
    }

    await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: normalized,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (credential) async {
          if (!isCurrent() || !beginAutomaticVerification()) return;
          try {
            final result =
                await FirebaseAuth.instance.signInWithCredential(credential);
            if (!isCurrent()) return;
            final profile = _phoneProfile(result.user, normalized);
            if (!completer.isCompleted) completer.complete(null);
            onVerified(profile);
          } catch (error) {
            fail(error);
          }
        },
        verificationFailed: fail,
        codeSent: (id, _) {
          if (isCurrent() && !completer.isCompleted) completer.complete(id);
        },
        codeAutoRetrievalTimeout: (id) {
          if (isCurrent() && !completer.isCompleted) completer.complete(id);
        });
    return completer.future.timeout(const Duration(seconds: 75),
        onTimeout: () =>
            throw FirebaseAuthException(code: 'network-request-failed'));
  }

  AccountProfile _phoneProfile(User? user, String expected) {
    if (user == null ||
        !isHongKongPhoneNumber(user.phoneNumber ?? '') ||
        normalizeHongKongPhoneNumber(user.phoneNumber!) != expected) {
      throw FirebaseAuthException(code: 'phone-number-mismatch');
    }
    return AccountProfile(
        userId: user.uid,
        name: user.displayName ?? '電話用戶',
        signInMethod: '手機號碼',
        lastActiveAt: DateTime.now());
  }

  Future<AccountProfile?> signInWithPhoneCode(
      String verificationId, String smsCode, String phoneNumber) async {
    if (!enabled) throw FirebaseAuthException(code: 'firebase-disabled');
    final normalized = normalizeHongKongPhoneNumber(phoneNumber);
    if (!isHongKongPhoneNumber(normalized)) {
      throw FirebaseAuthException(code: 'hk-phone-only');
    }
    if (!RegExp(r'^\d{6}$').hasMatch(smsCode.trim())) {
      throw FirebaseAuthException(code: 'invalid-verification-code');
    }
    final credential = PhoneAuthProvider.credential(
        verificationId: verificationId, smsCode: smsCode.trim());
    final result = await FirebaseAuth.instance.signInWithCredential(credential);
    return _phoneProfile(result.user, normalized);
  }

  Future<void> saveItem(BabyItem item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled || uid == null || uid != item.ownerUserId) {
      throw StateError('Account changed');
    }
    final store = FirebaseFirestore.instance,
        ref = FirebaseFirestore.instance.doc('listings/${item.id}');
    final account = store.doc('accounts/$uid');
    await store.runTransaction((tx) async {
      final accountDoc = await tx.get(account), previous = await tx.get(ref);
      final used = accountDoc.data()?['freeBoostListingId'] as String?;
      final slot = accountDoc.data()?['boostedListingId'] as String?;
      final firstActivation =
          item.isBoosted && previous.data()?['isBoosted'] != true;
      final credits = (accountDoc.data()?['boostCredits'] as num? ?? 0).toInt();
      if (firstActivation && used != null && credits <= 0) {
        throw FirebaseException(
            plugin: 'cloud_firestore', code: 'free-boost-already-used');
      }
      if (firstActivation && used != null) {
        tx.set(account, {'boostCredits': credits - 1}, SetOptions(merge: true));
      }
      final payload = item.toCloudJson();
      if (!previous.exists) {
        payload['publishedAt'] = FieldValue.serverTimestamp();
      } else if (previous.data()!.containsKey('publishedAt')) {
        payload['publishedAt'] = previous.data()!['publishedAt'];
      } else {
        payload.remove('publishedAt');
      }
      tx.set(ref, payload, SetOptions(merge: true));
      if (item.isBoosted && used == null) {
        tx.set(
            account, {'freeBoostListingId': item.id}, SetOptions(merge: true));
      }
      final reserved = item.isBoosted &&
          item.listingStatus != ListingStatus.completed &&
          item.listingStatus != ListingStatus.deleted;
      if (reserved) {
        tx.set(account, {'boostedListingId': item.id}, SetOptions(merge: true));
      } else if (slot == item.id) {
        tx.set(account, {'boostedListingId': null}, SetOptions(merge: true));
      }
    });
  }

  Future<void> updateItem(BabyItem item) => saveItem(item);

  Future<void> moderateItem(BabyItem item) async {
    if (!enabled) return;
    final store = FirebaseFirestore.instance;
    final batch = store.batch();
    batch.update(store.doc('listings/${item.id}'),
        {'listingStatus': item.listingStatus.name});
    batch.set(store.collection('adminAudit').doc(), {
      'actorUserId': FirebaseAuth.instance.currentUser?.uid,
      'action': 'listing_${item.listingStatus.name}',
      'targetId': item.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<Conversation> confirmTrade(Conversation c) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled || uid == null || !c.isMember(uid)) {
      throw StateError('Sign in required');
    }
    final store = FirebaseFirestore.instance,
        chatRef = FirebaseFirestore.instance.doc('conversations/${c.id}');
    return store.runTransaction((tx) async {
      final chatDoc = await tx.get(chatRef);
      if (!chatDoc.exists) throw StateError('Conversation has not synced');
      final current = Conversation.fromJson(chatDoc.data()!);
      if (!current.isMember(uid) ||
          current.isDirectChat ||
          (current.isSwapOffer && current.swapStatus != SwapStatus.accepted) ||
          (current.priceOffer != null &&
              current.priceOffer!.status != PriceOfferStatus.accepted)) {
        throw StateError('Trade cannot be completed');
      }
      if (uid == current.buyerUserId && !current.sellerConfirmedCompletion) {
        if (!current.completionRequestedByBuyer) {
          tx.update(chatRef, {'completionRequestedByBuyer': true});
        }
        return current.copyWith(completionRequestedByBuyer: true);
      }
      final listingRef = store.doc('listings/${current.item.id}');
      final listing = await tx.get(listingRef);
      final canonical = listing.data()?['completedConversationId'];
      if (!listing.exists ||
          (canonical != null && canonical != c.id) ||
          listing.data()?['listingStatus'] == 'blocked') {
        throw StateError(
            'Listing is unavailable or completed in another trade');
      }
      if (listing.data()?['ownerUserId'] != current.sellerUserId) {
        throw StateError('Owner mismatch');
      }
      final credits = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final user in {current.buyerUserId, current.sellerUserId}) {
        credits.add(await tx
            .get(store.doc('publicTradeCredits/${current.item.id}_$user')));
      }
      DocumentSnapshot<Map<String, dynamic>>? account;
      if (uid == current.sellerUserId) {
        account = await tx.get(store.doc('accounts/$uid'));
      }
      tx.update(
          chatRef, {'isCompleted': true, 'sellerConfirmedCompletion': true});
      tx.update(listingRef,
          {'listingStatus': 'completed', 'completedConversationId': c.id});
      for (final credit in credits) {
        if (!credit.exists) {
          tx.set(credit.reference, {
            'userId': credit.id.substring(current.item.id.length + 1),
            'itemId': current.item.id,
            'conversationId': c.id,
            'completedAt': FieldValue.serverTimestamp()
          });
        }
      }
      if (account?.data()?['boostedListingId'] == current.item.id) {
        tx.set(account!.reference, {'boostedListingId': null},
            SetOptions(merge: true));
      }
      return current.copyWith(
          isCompleted: true, sellerConfirmedCompletion: true);
    });
  }

  Stream<List<AppNotice>> watchNotifications(String uid, {int limit = 100}) =>
      FirebaseFirestore.instance
          .collection('accounts/$uid/notifications')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots(includeMetadataChanges: true)
          .map((s) => s.docs
              .where((d) => !d.metadata.hasPendingWrites)
              .map(AppNotice.fromDocument)
              .toList());

  Future<bool> saveNotification(String uid, AppNotice notice, bool read) async {
    if (!enabled || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed');
    }
    final db = FirebaseFirestore.instance,
        ref = FirebaseFirestore.instance
            .doc('accounts/$uid/notifications/${notice.id}');
    return db.runTransaction((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) {
        if (read && existing.data()?['readAt'] == null) {
          tx.update(ref, {'readAt': FieldValue.serverTimestamp()});
        }
        return true;
      }
      final account = (await tx.get(db.doc('accounts/$uid'))).data();
      if (account == null ||
          !noticeEnabled(
              decodeNotificationPreferences(account['notificationPreferences']),
              notice.kind)) {
        return false;
      }
      var text = notice.text;
      final source = Map<String, dynamic>.from(notice.source);
      if (const ['message', 'review', 'swap'].contains(notice.kind)) {
        final c = (await tx.get(db.doc(
                '${conversationCollection(notice.targetId)}/${notice.targetId}')))
            .data();
        if (c == null || ![c['buyerUserId'], c['sellerUserId']].contains(uid)) {
          return false;
        }
        if (notice.kind == 'message') {
          final messages = (c['messages'] as List? ?? []);
          final index = messages.indexWhere((m) =>
              m is Map &&
              m['id'] == source['messageId'] &&
              m['senderUserId'] != uid);
          if (index < 0) return false;
          source['messageIndex'] = index;
          source['actorUserId'] = messages[index]['senderUserId'];
          text = messages[index]['text'] as String? ?? '';
        } else if (notice.kind == 'review') {
          if (c['isCompleted'] != true ||
              c[uid == c['buyerUserId'] ? 'buyerRating' : 'sellerRating'] !=
                  null) {
            return false;
          }
          source['actorUserId'] =
              uid == c['buyerUserId'] ? c['sellerUserId'] : c['buyerUserId'];
          text = (c['item'] as Map?)?['title'] as String? ?? '';
        } else {
          final status = c['swapStatus'];
          if (c['isSwapOffer'] != true ||
              status != source['status'] ||
              !['accepted', 'declined', 'cancelled'].contains(status) ||
              uid !=
                  (status == 'cancelled'
                      ? c['sellerUserId']
                      : c['buyerUserId'])) {
            return false;
          }
          source['actorUserId'] =
              uid == c['buyerUserId'] ? c['sellerUserId'] : c['buyerUserId'];
          text = (c['item'] as Map?)?['title'] as String? ?? '';
        }
      } else if (notice.kind == 'circle') {
        final member = await tx
            .get(db.doc('parentCircles/${notice.targetId}/members/$uid'));
        if (!member.exists) return false;
        final m = (await tx.get(db.doc(
                'parentCircles/${notice.targetId}/messages/${source['messageId']}')))
            .data();
        if (m == null || m['senderUserId'] == uid) return false;
        source['actorUserId'] = m['senderUserId'];
        text = m['text'] as String? ?? '';
      } else {
        final item =
            (await tx.get(db.doc('listings/${notice.targetId}'))).data();
        if (item == null) return false;
        source['actorUserId'] = item['ownerUserId'];
        text = item['title'] as String? ?? '';
        if (notice.kind == 'listing') {
          if (item['ownerUserId'] != uid ||
              item['listingStatus'] != source['status']) {
            return false;
          }
        } else if (notice.kind == 'favorite_sold') {
          if (item['ownerUserId'] == uid ||
              item['listingStatus'] != 'completed' ||
              !(account['favoriteItemIds'] as List? ?? [])
                  .contains(notice.targetId)) {
            return false;
          }
          source['tradeType'] = item['tradeType'];
        } else if (notice.kind == 'search_match') {
          if (item['ownerUserId'] == uid || item['listingStatus'] != 'active') {
            return false;
          }
          final published = noticeDate(item['publishedAt']),
              since = noticeDate(account['searchAlertsSince']);
          if (published == null || since == null || !published.isAfter(since)) {
            return false;
          }
          final searches = [
            ...decodeSavedSearches(account['savedSearches']),
            ...decodeSavedSearches(account['recentSearches'])
          ];
          if (!searches.any((search) =>
              (search.createdAt == null ||
                  published.isAfter(search.createdAt!)) &&
              matchesSearchNotice(search, item))) {
            return false;
          }
        } else {
          return false;
        }
      }
      tx.set(ref, {
        'kind': notice.kind,
        'text': text,
        'targetId': notice.targetId,
        'source': source,
        'createdAt': FieldValue.serverTimestamp(),
        'readAt': read ? FieldValue.serverTimestamp() : null
      });
      return true;
    });
  }

  Future<void> markNotificationsRead(String uid, DateTime cutoff) async {
    final db = FirebaseFirestore.instance;
    Query<Map<String, dynamic>> query = db
        .collection('accounts/$uid/notifications')
        .orderBy('createdAt')
        .endAt([Timestamp.fromDate(cutoff)]).limit(400);
    while (FirebaseAuth.instance.currentUser?.uid == uid) {
      final page = await query.get(const GetOptions(source: Source.server));
      if (page.docs.isEmpty) return;
      final batch = db.batch();
      for (final doc in page.docs) {
        if (doc.data()['readAt'] == null) {
          batch.update(doc.reference, {'readAt': FieldValue.serverTimestamp()});
        }
      }
      await batch.commit();
      if (page.docs.length < 400) return;
      query = query.startAfterDocument(page.docs.last);
    }
  }

  Future<void> saveAccountPatch(String uid, Map<String, dynamic> patch,
      AccountProfile fallback, bool Function(String) isCurrentField) async {
    if (!enabled || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed');
    }
    if (!patch.keys.every(const {
      'name',
      'avatarUrl',
      'familySurvey',
      'savedSearches',
      'recentSearches',
      'notificationPreferences',
      'searchAlertsSince',
      'childAgeRange',
      'userId',
      'signInMethod',
      'lastActiveAt'
    }.contains)) {
      throw ArgumentError('Invalid profile field');
    }
    final store = FirebaseFirestore.instance,
        ref = FirebaseFirestore.instance.doc('accounts/$uid');
    await store.runTransaction((tx) async {
      final before = await tx.get(ref),
          public = await tx.get(store.doc('publicProfiles/$uid'));
      final activePatch = Map<String, dynamic>.fromEntries(
          patch.entries.where((e) => isCurrentField(e.key)));
      if (activePatch.isEmpty) return;
      final data = {
        if (!before.exists)
          ...fallback.toJson()
            ..remove('avatarPath')
            ..remove('lastSeenAt'),
        ...before.data() ?? <String, dynamic>{},
        ...activePatch
      };
      tx.set(ref, {if (!before.exists) ...data, ...activePatch},
          SetOptions(merge: true));
      if (!public.exists ||
          activePatch.containsKey('name') ||
          activePatch.containsKey('avatarUrl')) {
        tx.set(public.reference, {
          'name': data['name'] ?? fallback.name,
          'avatarUrl': data['avatarUrl']
        });
      }
    });
  }

  Stream<SocialCounts> watchSocialCounts(String uid) =>
      FirebaseFirestore.instance
          .doc('publicSocialStats/$uid')
          .snapshots()
          .map((doc) => SocialCounts.fromJson(doc.data() ?? {}));

  Future<void> saveFollowChange(String uid, String target, bool follow) async {
    if (!enabled ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        target == uid ||
        target.isEmpty ||
        target.contains('/')) {
      throw StateError('Invalid follow');
    }
    final store = FirebaseFirestore.instance,
        account = FirebaseFirestore.instance.doc('accounts/$uid');
    final targetStats = store.doc('publicSocialStats/$target');
    // Rules may reject a stale counter before Firestore reports a transaction conflict.
    for (var attempt = 0;; attempt++) {
      try {
        await store.runTransaction((tx) async {
          final before = await tx.get(account),
              stats = await tx.get(targetStats);
          final ids = ((before.data()?['followedUserIds'] as List?) ?? [])
              .whereType<String>()
              .toSet();
          if (ids.contains(target) == follow) return;
          if (FirebaseAuth.instance.currentUser?.uid != uid) {
            throw StateError('Account changed');
          }
          follow ? ids.add(target) : ids.remove(target);
          final count = SocialCounts.fromJson(stats.data() ?? {}).followers +
              (follow ? 1 : -1);
          if (count < 0) {
            throw StateError('Follow counters need reconciliation');
          }
          tx.set(account, {'followedUserIds': ids.toList()},
              SetOptions(merge: true));
          tx.set(
              targetStats, {'followerCount': count}, SetOptions(merge: true));
          tx.set(store.doc('publicSocialStats/$uid'),
              {'followingCount': ids.length}, SetOptions(merge: true));
        });
        return;
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied' ||
            attempt >= 2 ||
            FirebaseAuth.instance.currentUser?.uid != uid) {
          rethrow;
        }
      }
    }
  }

  Stream<Map<String, dynamic>?> watchPrivateProfile(String uid) =>
      FirebaseFirestore.instance
          .doc('accounts/$uid')
          .snapshots()
          .map((doc) => doc.data());

  Future<void> publishReview(Conversation c, String displayName) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled ||
        uid == null ||
        !c.isMember(uid) ||
        !c.isCompleted ||
        c.isDirectChat) {
      throw StateError('Invalid review author');
    }
    final isBuyer = uid == c.buyerUserId;
    final rating = isBuyer ? c.buyerRating : c.sellerRating;
    final note = (isBuyer ? c.buyerReviewNote : c.sellerReviewNote) ?? '';
    if (rating == null || rating < 0 || rating > 5 || note.length > 1000) {
      throw ArgumentError('Invalid review');
    }
    final recipient = isBuyer ? c.sellerUserId : c.buyerUserId;
    final store = FirebaseFirestore.instance,
        ref = FirebaseFirestore.instance
            .doc('publicReviews/${c.item.id}_$recipient');
    await store.runTransaction((tx) async {
      final existing = await tx.get(ref),
          profile = await tx.get(store.doc('publicProfiles/$uid'));
      final chatRef = store.doc('conversations/${c.id}');
      final chat = await tx.get(chatRef);
      if (chat.data()?['isCompleted'] != true) {
        throw StateError('Trade not completed');
      }
      if (existing.exists) {
        final data = existing.data()!;
        if (data['authorUserId'] != uid ||
            data['rating'] != rating ||
            data['note'] != note ||
            data['conversationId'] != c.id) {
          throw StateError('Review already exists');
        }
        return;
      }
      tx.update(
          chatRef,
          isBuyer
              ? {'buyerRating': rating, 'buyerReviewNote': note}
              : {'sellerRating': rating, 'sellerReviewNote': note});
      if (!profile.exists) {
        tx.set(profile.reference, {'name': displayName, 'avatarUrl': null});
      }
      tx.set(ref, {
        'itemId': c.item.id,
        'conversationId': c.id,
        'authorUserId': uid,
        'recipientUserId': recipient,
        'authorName': profile.data()?['name'] ?? displayName,
        'rating': rating,
        'note': note,
        'createdAt': FieldValue.serverTimestamp(),
        'reply': ''
      });
    });
  }

  Future<void> replyToReview(TransactionReview review, String reply) async {
    if (FirebaseAuth.instance.currentUser?.uid != review.recipientUserId ||
        reply.trim().isEmpty ||
        reply.length > 1000) {
      throw ArgumentError('Invalid reply');
    }
    await FirebaseFirestore.instance
        .doc('publicReviews/${review.id}')
        .update({'reply': reply.trim()});
  }

  Stream<UserReputation> watchReputation(String uid) {
    late StreamController<UserReputation> controller;
    StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? tradesSub,
        reviewsSub;
    Set<String>? completed;
    List<TransactionReview>? reviews;
    void emit() {
      if (completed != null && reviews != null) {
        controller.add(
            UserReputation(completedItemIds: completed!, reviews: reviews!));
      }
    }

    controller = StreamController<UserReputation>(onListen: () {
      tradesSub = FirebaseFirestore.instance
          .collection('publicTradeCredits')
          .where('userId', isEqualTo: uid)
          .snapshots()
          .listen((snap) {
        completed = snap.docs.map((d) => d.data()['itemId'] as String).toSet();
        emit();
      }, onError: controller.addError);
      reviewsSub = FirebaseFirestore.instance
          .collection('publicReviews')
          .where('recipientUserId', isEqualTo: uid)
          .snapshots()
          .listen((snap) {
        reviews = snap.docs
            .map((d) => TransactionReview.fromJson(d.id, d.data()))
            .toList()
          ..sort((a, b) => (b.createdAt ?? DateTime(1970))
              .compareTo(a.createdAt ?? DateTime(1970)));
        emit();
      }, onError: controller.addError);
    }, onCancel: () async {
      await tradesSub?.cancel();
      await reviewsSub?.cancel();
    });
    return controller.stream;
  }

  Future<Conversation> updatePriceOffer(Conversation expected,
      PriceOfferAction action, int? amountCents, String language) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled || uid == null) throw StateError('Sign in required');
    final store = FirebaseFirestore.instance;
    final ref = store.doc('conversations/${expected.id}');
    final id = newChatMessageId(uid), sentAt = DateTime.now();
    return store.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists) throw StateError('Chat not synced');
      final current = Conversation.fromJson(snapshot.data()!);
      final listing = await tx.get(store.doc('listings/${current.item.id}'));
      if (FirebaseAuth.instance.currentUser?.uid != uid ||
          current.priceOffer?.revision != expected.priceOffer?.revision ||
          listing.data()?['ownerUserId'] != current.sellerUserId ||
          listing.data()?['tradeType'] != 'sale') {
        throw StateError('Offer changed');
      }
      final offer = nextPriceOffer(
          current: current.priceOffer,
          action: action,
          userId: uid,
          buyerId: current.buyerUserId,
          sellerId: current.sellerUserId,
          askingCents: (listing.data()?['price'] as int? ?? 0) * 100,
          available: listing.data()?['listingStatus'] == 'active',
          completed: current.isCompleted,
          isSwap: current.isSwapOffer,
          amountCents: amountCents);
      final t = AppText(language), price = offerMoney(offer.amountCents);
      final text = switch (action) {
        PriceOfferAction.make => t('出價 $price', 'Offer: $price', '出价 $price'),
        PriceOfferAction.asking => t(
            '按標價購買 $price，等候賣家確認。',
            'Buy at $price. Waiting for the seller to confirm.',
            '按标价购买 $price，等候卖家确认。'),
        PriceOfferAction.counter =>
          t('還價 $price', 'Counteroffer: $price', '还价 $price'),
        PriceOfferAction.accept => t(
            '已接受 $price，請於交收後確認售出。',
            'Accepted $price. Confirm the sale after handover.',
            '已接受 $price，请于交收后确认售出。'),
        PriceOfferAction.decline =>
          t('已婉拒 $price', 'Declined $price', '已婉拒 $price'),
        PriceOfferAction.cancel => t('已取消 $price 嘅議價安排',
            'Cancelled the $price offer agreement', '已取消 $price 的议价安排'),
      };
      final message = ChatMessage(
          id: id,
          senderUserId: uid,
          text: text,
          sentAt: sentAt,
          delivery: MessageDelivery.synced);
      tx.update(ref, {
        'priceOffer': offer.toJson(),
        'completionRequestedByBuyer': false,
        'lastMessage': text,
        'messages': FieldValue.arrayUnion([message.toJson()])
      });
      return current.copyWith(
          priceOffer: offer,
          completionRequestedByBuyer: false,
          lastMessage: text,
          messages: [...current.messages, message]);
    });
  }

  Future<void> decideSwap(String id, SwapStatus decision) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled || uid == null) throw StateError('Sign in required');
    final ref = FirebaseFirestore.instance.doc('conversations/$id');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final doc = await tx.get(ref);
      final c = Conversation.fromJson(doc.data()!);
      final allowed = c.isSwapOffer &&
          c.swapStatus == SwapStatus.pending &&
          !c.isCompleted &&
          ((uid == c.sellerUserId &&
                  const [SwapStatus.accepted, SwapStatus.declined]
                      .contains(decision)) ||
              (uid == c.buyerUserId && decision == SwapStatus.cancelled));
      if (!allowed) throw StateError('Offer has already been decided');
      tx.update(ref, {'swapStatus': decision.name});
    });
  }

  Future<void> saveConversation(Conversation conversation) async {
    if (!enabled ||
        (conversation.isDirectChat && conversation.messages.isEmpty)) {
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !conversation.isMember(uid)) {
      throw StateError('Conversation account is not authorized');
    }
    final data = conversation.toJson()
      ..remove('priceOffer')
      ..remove('swapStatus')
      ..remove('isCompleted')
      ..remove('sellerConfirmedCompletion')
      ..remove('completionRequestedByBuyer');
    if (conversation.isSwapOffer) {
      final paths = <String>[];
      for (final path in conversation.offeredPhotoPaths) {
        final url =
            isCloudPhotoPath(path) ? path : await uploadPhoto(File(path));
        if (url == null) throw StateError('Swap photo upload pending');
        paths.add(url);
      }
      data['offeredPhotoPaths'] = paths;
    }
    // Never overwrite the other parent's review with an older local snapshot.
    if (uid != conversation.buyerUserId || conversation.buyerRating == null) {
      data.remove('buyerRating');
      data.remove('buyerReviewNote');
    }
    if (uid != conversation.sellerUserId || conversation.sellerRating == null) {
      data.remove('sellerRating');
      data.remove('sellerReviewNote');
    }
    if (!conversation.isCompleted) data.remove('isCompleted');
    final ref = FirebaseFirestore.instance
        .collection(
            conversation.isDirectChat ? 'directConversations' : 'conversations')
        .doc(conversation.id);
    List<ChatMessage> saved = [];
    try {
      final cached = await ref.get(const GetOptions(source: Source.cache));
      saved = ((cached.data()?['messages'] as List?) ?? [])
          .map((value) => ChatMessage.fromJson(value,
              legacySender: conversation.buyerUserId))
          .toList();
    } on FirebaseException catch (_) {
      // A new installation may not have this conversation cached yet.
    }
    final pending = unsyncedOwnMessages(conversation.messages, saved, uid);
    // Rules validate one new sender-owned message per write, including offline replay.
    // shortcut: one document per chat; split messages out if chats grow large.
    for (final message in pending) {
      final uploaded = message.photoPaths.isEmpty
          ? message
          : message.copyWith(
              photoPaths: await uploadChatPhotos(conversation, message));
      await ref.set({
        ...data,
        'messages': FieldValue.arrayUnion([uploaded.toJson()])
      }, SetOptions(merge: true));
    }
    if (pending.isEmpty) {
      await ref.set({...data, 'messages': FieldValue.arrayUnion([])},
          SetOptions(merge: true));
    }
  }

  Future<Conversation> directConversation(
      String target, String circleId, String myName) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled ||
        uid == null ||
        uid == target ||
        target.isEmpty ||
        target.contains('/') ||
        circleId.isEmpty ||
        circleId.length > 128 ||
        circleId.contains('/')) {
      throw StateError('Invalid member');
    }
    final db = FirebaseFirestore.instance, id = directChatId(uid, target);
    final saved = await db
        .doc('directConversations/$id')
        .get(const GetOptions(source: Source.server));
    if (saved.exists) {
      final chat = Conversation.fromJson(saved.data()!);
      if (!chat.isDirectChat || !chat.isMember(uid) || !chat.isMember(target)) {
        throw StateError('Invalid chat');
      }
      return chat;
    }
    final membership = await Future.wait([
      db
          .doc('parentCircles/$circleId')
          .get(const GetOptions(source: Source.server)),
      db
          .doc('parentCircles/$circleId/members/$uid')
          .get(const GetOptions(source: Source.server)),
      db
          .doc('parentCircles/$circleId/members/$target')
          .get(const GetOptions(source: Source.server)),
    ]);
    if (membership[0].data()?['isClosed'] == true ||
        !membership[1].exists ||
        !membership[2].exists) {
      throw StateError('Current group membership required');
    }
    final profile = await loadPublicProfile(target);
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed');
    }
    return Conversation(
        id: id,
        parentName: profile?['name'] as String? ?? '用戶',
        buyerName: myName,
        sellerName: profile?['name'] as String?,
        item: directChatContext,
        buyerUserId: uid,
        sellerUserId: target,
        lastMessage: '',
        tag: '私訊',
        isDirectChat: true,
        originCircleId: circleId);
  }

  Stream<List<String>> circleMembers(String id,
          {bool removed = false, int limit = 50}) =>
      FirebaseFirestore.instance
          .collection(
              'parentCircles/$id/${removed ? 'removedMembers' : 'members'}')
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((d) => d.id).toList());

  Future<void> manageCircle(String id, CircleAction action,
      {String? targetId, String? name, String? description}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled ||
        uid == null ||
        id.isEmpty ||
        id.contains('/') ||
        (targetId != null && (targetId.isEmpty || targetId.contains('/')))) {
      throw StateError('Invalid group');
    }
    final db = FirebaseFirestore.instance,
        ref = FirebaseFirestore.instance.doc('parentCircles/$id');
    final nextCode =
        action == CircleAction.rotate ? newCircleInviteCode() : null;
    await db.runTransaction((tx) async {
      final snap = await tx.get(ref), data = snap.data();
      if (FirebaseAuth.instance.currentUser?.uid != uid ||
          data == null ||
          data['ownerUserId'] != uid ||
          data['isClosed'] == true) {
        throw StateError('Owner access required');
      }
      final oldCode = data['inviteCode'] as String?;
      DocumentSnapshot<Map<String, dynamic>>? member;
      if ([CircleAction.remove, CircleAction.transfer].contains(action)) {
        if (targetId == null || targetId == uid) {
          throw StateError('Choose another member');
        }
        member = await tx.get(db.doc('parentCircles/$id/members/$targetId'));
        if (!member.exists) throw StateError('Member has left');
      }
      if (nextCode != null &&
          (await tx.get(db.doc('circleInvites/$nextCode'))).exists) {
        throw StateError('Retry invitation');
      }
      switch (action) {
        case CircleAction.rename:
          final title = (name ?? '').trim(), about = (description ?? '').trim();
          if (title.length < 2 || title.length > 40 || about.length > 160) {
            throw ArgumentError('Invalid group details');
          }
          tx.update(ref, {'name': title, 'description': about});
        case CircleAction.remove:
          final count = (data['memberCount'] as num?)?.toInt() ?? 0;
          if (count < 2) throw StateError('Invalid member count');
          tx.update(
              ref, {'memberCount': count - 1, 'lastRemovedUserId': targetId});
          tx.delete(member!.reference);
          tx.delete(db.doc('accounts/$targetId/circleMemberships/$id'));
          tx.delete(db.doc('parentCircles/$id/subscribers/$targetId'));
          tx.set(db.doc('parentCircles/$id/removedMembers/$targetId'),
              {'removedAt': FieldValue.serverTimestamp()});
        case CircleAction.restore:
          if (targetId == null || targetId == uid) {
            throw StateError('Invalid member');
          }
          tx.delete(db.doc('parentCircles/$id/removedMembers/$targetId'));
        case CircleAction.transfer:
          tx.update(ref, {'ownerUserId': targetId});
        case CircleAction.rotate:
          if (data['isPublic'] == true || nextCode == null) {
            throw StateError('Private groups only');
          }
          tx.update(ref, {'inviteCode': nextCode});
          if (oldCode != null) tx.delete(db.doc('circleInvites/$oldCode'));
          tx.set(db.doc('circleInvites/$nextCode'),
              {'circleId': id, 'createdAt': FieldValue.serverTimestamp()});
        case CircleAction.close:
          tx.update(ref, {
            'isClosed': true,
            'isPublic': false,
            'inviteCode': null,
            'closedAt': FieldValue.serverTimestamp()
          });
          if (oldCode != null) tx.delete(db.doc('circleInvites/$oldCode'));
      }
    });
  }

  Stream<List<CircleMessage>> watchCircleMessages(String circleId,
      {ValueChanged<List<CircleMessage>>? onServerSnapshot, int limit = 100}) {
    if (!enabled) return Stream.error(StateError('Firebase is unavailable'));
    return FirebaseFirestore.instance
        .collection('parentCircles')
        .doc(circleId)
        .collection('messages')
        .orderBy('sentAt')
        .limitToLast(limit)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      final messages =
          snapshot.docs.map(CircleMessage.fromDocument).toList(growable: false);
      if (!snapshot.metadata.isFromCache) onServerSnapshot?.call(messages);
      return messages;
    });
  }

  DocumentReference<Map<String, dynamic>> circleSubscription(String circleId) =>
      FirebaseFirestore.instance.doc(
          'parentCircles/$circleId/subscribers/${FirebaseAuth.instance.currentUser!.uid}');

  Stream<List<ParentCircle>> watchCircles({int limit = 50}) =>
      FirebaseFirestore.instance
          .collection('parentCircles')
          .where('isPublic', isEqualTo: true)
          .orderBy(FieldPath.documentId)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => ParentCircle.fromJson(doc.id, doc.data()))
              .toList());

  Stream<List<ParentCircle>> watchMyCircles() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance
        .collection('accounts/$uid/circleMemberships')
        .snapshots()
        .asyncMap((snapshot) async {
      final docs = await Future.wait(snapshot.docs.map((membership) =>
          FirebaseFirestore.instance
              .doc('parentCircles/${membership.id}')
              .get()));
      return docs
          .where((doc) => doc.exists && doc.data()?['isClosed'] != true)
          .map((doc) => ParentCircle.fromJson(doc.id, doc.data()!))
          .toList();
    });
  }

  Stream<ParentCircle?> watchCircle(String id) => FirebaseFirestore.instance
      .doc('parentCircles/$id')
      .snapshots()
      .map((doc) => doc.exists ? ParentCircle.fromJson(id, doc.data()!) : null);

  DocumentReference<
      Map<String,
          dynamic>> circleMember(String id) => FirebaseFirestore.instance.doc(
      'parentCircles/$id/members/${FirebaseAuth.instance.currentUser!.uid}');

  DocumentReference<
      Map<String,
          dynamic>> _circleIndex(String id) => FirebaseFirestore.instance.doc(
      'accounts/${FirebaseAuth.instance.currentUser!.uid}/circleMemberships/$id');

  Future<String> createCircle(String name, String description,
      {bool isPublic = true, int maxMembers = 100}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (!enabled || uid == null) throw StateError('Sign in first');
    if (name.trim().length < 2 ||
        name.trim().length > 40 ||
        description.trim().length > 160 ||
        !kCircleMemberLimits.contains(maxMembers)) {
      throw ArgumentError('Invalid group details');
    }
    final db = FirebaseFirestore.instance;
    final ref = db.collection('parentCircles').doc();
    final inviteCode = isPublic ? null : newCircleInviteCode();
    final batch = db.batch();
    batch.set(ref, {
      'name': name.trim(),
      'description': description.trim(),
      'ownerUserId': uid,
      'isPublic': isPublic,
      'isClosed': false,
      'maxMembers': maxMembers,
      'memberCount': 1,
      'inviteCode': inviteCode,
      'createdAt': FieldValue.serverTimestamp()
    });
    batch.set(circleMember(ref.id), {'joinedAt': FieldValue.serverTimestamp()});
    batch.set(_circleIndex(ref.id), {'joinedAt': FieldValue.serverTimestamp()});
    batch.set(circleSubscription(ref.id),
        {'enabled': true, 'updatedAt': FieldValue.serverTimestamp()});
    if (inviteCode != null) {
      batch.set(db.doc('circleInvites/$inviteCode'),
          {'circleId': ref.id, 'createdAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
    return ref.id;
  }

  Future<void> joinCircle(String id, {String? inviteCode}) async {
    final membership = circleMember(id);
    if ((await membership.get()).exists) return;
    final batch = FirebaseFirestore.instance.batch();
    batch.update(FirebaseFirestore.instance.doc('parentCircles/$id'),
        {'memberCount': FieldValue.increment(1)});
    batch.set(membership, {
      'joinedAt': FieldValue.serverTimestamp(),
      if (inviteCode != null) 'inviteCode': inviteCode
    });
    batch.set(_circleIndex(id), {'joinedAt': FieldValue.serverTimestamp()});
    batch.set(circleSubscription(id),
        {'enabled': true, 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
  }

  Future<String> joinCircleByCode(String code) async {
    final trimmed = code.trim();
    if (!RegExp(r'^[A-Za-z0-9_-]{22}$').hasMatch(trimmed)) {
      throw const FormatException('Invalid invitation');
    }
    final invite =
        await FirebaseFirestore.instance.doc('circleInvites/$trimmed').get();
    final id = invite.data()?['circleId'];
    if (id is! String || id.isEmpty || id.contains('/')) {
      throw const FormatException('Invalid invitation');
    }
    await joinCircle(id, inviteCode: trimmed);
    return id;
  }

  Future<void> leaveCircle(String id) async {
    final batch = FirebaseFirestore.instance.batch();
    batch.update(FirebaseFirestore.instance.doc('parentCircles/$id'),
        {'memberCount': FieldValue.increment(-1)});
    batch.delete(circleMember(id));
    batch.delete(_circleIndex(id));
    batch.delete(circleSubscription(id));
    await batch.commit();
  }

  Future<void> sendCircleMessage(String circleId, String text,
      {String? listingId,
      String? messageId,
      List<String> photoPaths = const []}) async {
    final user = FirebaseAuth.instance.currentUser;
    final message = text.trim();
    if (!enabled || user == null) throw StateError('Please sign in first');
    final store = FirebaseFirestore.instance;
    final ref =
        store.collection('parentCircles/$circleId/messages').doc(messageId);
    if (circleId.isEmpty ||
        circleId.contains('/') ||
        (message.isEmpty && photoPaths.isEmpty) ||
        message.length > 1000 ||
        photoPaths.length > 5 ||
        !photoPaths.every(
            (p) => validCirclePhotoPath(p, circleId, user.uid, ref.id))) {
      throw ArgumentError('Invalid group message');
    }
    final account = await store.doc('accounts/${user.uid}').get();
    final displayName =
        (account.data()?['name'] as String? ?? user.displayName)?.trim();
    await store.runTransaction((tx) async {
      final before = await tx.get(ref);
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('Account changed');
      }
      if (before.exists) {
        if (before.data()?['senderUserId'] != user.uid) {
          throw StateError('Message conflict');
        }
        return; // Acknowledgement may be lost; retry the same message without duplicating it.
      }
      tx.set(ref, {
        'senderUserId': user.uid,
        'senderName': displayName == null || displayName.isEmpty
            ? '1212 家長'
            : displayName.substring(0, min(displayName.length, 80)),
        'text': message,
        if (listingId != null) 'listingId': listingId,
        if (photoPaths.isNotEmpty) 'photoPaths': photoPaths,
        'sentAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> sendCirclePhotos(PendingCirclePhotos pending) async {
    if (!enabled ||
        FirebaseAuth.instance.currentUser?.uid != pending.senderUid) {
      throw StateError('Account changed');
    }
    if (pending.paths.isEmpty || pending.paths.length > 5) {
      throw ArgumentError('Invalid photos');
    }
    final remote = <String>[];
    for (final path in pending.paths) {
      final file = File(path), bytes = await File(path).readAsBytes();
      if (bytes.isEmpty || bytes.length >= 10 * 1024 * 1024) {
        throw StateError('Photo too large');
      }
      final target =
          'circle_photos/${pending.senderUid}/${pending.circleId}/${pending.id}/${sha256.convert(bytes)}.jpg';
      if (!validCirclePhotoPath(
          target, pending.circleId, pending.senderUid, pending.id)) {
        throw ArgumentError('Invalid path');
      }
      if (FirebaseAuth.instance.currentUser?.uid != pending.senderUid) {
        throw StateError('Account changed');
      }
      final ref = FirebaseStorage.instance.ref(target);
      try {
        await ref.getMetadata();
      } on FirebaseException catch (error) {
        if (error.code != 'object-not-found') rethrow;
        await ref
            .putFile(file, SettableMetadata(contentType: 'image/jpeg'))
            .timeout(const Duration(seconds: 40));
      }
      remote.add(target);
    }
    await sendCircleMessage(pending.circleId, pending.text,
        messageId: pending.id, photoPaths: remote);
  }

  Future<void> saveReport(ItemReport report) async {
    if (!enabled ||
        FirebaseAuth.instance.currentUser?.uid != report.reporterUserId) {
      throw StateError('Account changed');
    }
    final ref = FirebaseFirestore.instance.doc('reports/${report.id}');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final existing = await tx.get(ref);
      if (existing.exists) {
        if (existing.data()?['reporterUserId'] != report.reporterUserId) {
          throw StateError('Report owner mismatch');
        }
        return;
      }
      tx.set(ref, report.toJson());
    });
  }

  Stream<List<ItemReport>> watchReviewReports() => FirebaseFirestore.instance
      .collection('reports')
      .where('targetType', isEqualTo: 'review')
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map((doc) => ItemReport.fromJson(doc.data())).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  Future<TransactionReview?> loadReviewForModeration(String id) async {
    final store = FirebaseFirestore.instance,
        review =
            await FirebaseFirestore.instance.doc('publicReviews/$id').get();
    if (!review.exists) return null;
    final data = review.data()!;
    if (data['commentHidden'] == true) {
      final original = await store.doc('reviewModeration/$id').get();
      if (original.exists) {
        data['note'] = original.data()?['note'] ?? '';
        data['reply'] = original.data()?['reply'] ?? '';
      }
    }
    return TransactionReview.fromJson(id, data);
  }

  Future<void> moderateReviewReport(ItemReport report, {bool? hide}) async {
    final store = FirebaseFirestore.instance,
        reportRef = FirebaseFirestore.instance.doc('reports/${report.id}');
    final reviewRef = store.doc('publicReviews/${report.reviewId}'),
        backupRef = store.doc('reviewModeration/${report.reviewId}');
    await store.runTransaction((tx) async {
      final currentReport = await tx.get(reportRef),
          review = await tx.get(reviewRef),
          backup = await tx.get(backupRef);
      if (!currentReport.exists ||
          currentReport.data()?['reviewId'] != report.reviewId) {
        throw StateError('Report changed');
      }
      if (hide != null) {
        if (!review.exists) throw StateError('Review no longer exists');
        final data = review.data()!;
        if (hide && data['commentHidden'] != true) {
          tx.set(backupRef, {
            'note': data['note'],
            'reply': data['reply'],
            'authorUserId': data['authorUserId'],
            'recipientUserId': data['recipientUserId'],
            'moderatedBy': FirebaseAuth.instance.currentUser?.uid,
            'moderatedAt': FieldValue.serverTimestamp()
          });
          tx.update(
              reviewRef, {'note': '', 'reply': '', 'commentHidden': true});
        } else if (!hide && data['commentHidden'] == true) {
          if (!backup.exists) throw StateError('Original comment unavailable');
          tx.update(reviewRef, {
            'note': backup.data()?['note'] ?? '',
            'reply': backup.data()?['reply'] ?? '',
            'commentHidden': false
          });
        }
      }
      tx.update(reportRef, {
        'status': 'resolved',
        'resolution': hide == true
            ? 'comment_hidden'
            : hide == false
                ? 'comment_restored'
                : 'no_violation',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': FirebaseAuth.instance.currentUser?.uid
      });
      tx.set(store.collection('adminAudit').doc(), {
        'actorUserId': FirebaseAuth.instance.currentUser?.uid,
        'action': hide == true
            ? 'review_comment_hidden'
            : hide == false
                ? 'review_comment_restored'
                : 'review_report_closed',
        'targetId': report.reviewId,
        'createdAt': FieldValue.serverTimestamp()
      });
    });
  }

  Future<void> setUserBlocked(String userId, bool blocked) async {
    if (!enabled) return;
    final store = FirebaseFirestore.instance;
    final batch = store.batch();
    batch.set(
        store.doc('admin/blockedUsers'),
        {
          'userIds': blocked
              ? FieldValue.arrayUnion([userId])
              : FieldValue.arrayRemove([userId]),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));
    batch.set(store.doc('userStatus/$userId'), {
      'blocked': blocked,
      'updatedAt': FieldValue.serverTimestamp(),
      'changedBy': FirebaseAuth.instance.currentUser?.uid,
    });
    batch.set(store.collection('adminAudit').doc(), {
      'actorUserId': FirebaseAuth.instance.currentUser?.uid,
      'action': blocked ? 'user_blocked' : 'user_unblocked',
      'targetId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<List<AccountProfile>> loadAccounts() async {
    if (!enabled || !await isCurrentUserAdmin()) return [];
    final result =
        await FirebaseFirestore.instance.collection('accounts').get();
    return result.docs
        .map(
            (doc) => AccountProfile.fromJson({...doc.data(), 'userId': doc.id}))
        .toList();
  }

  Future<bool> isCurrentUserOwner() async {
    if (!enabled) return false;
    final token = await FirebaseAuth.instance.currentUser?.getIdTokenResult();
    return token != null && isOwnerAdminClaims(token.claims ?? {});
  }

  Future<bool> isCurrentUserAdmin() async {
    if (!enabled) return false;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    if (await isCurrentUserOwner()) return true;
    final doc = await FirebaseFirestore.instance
        .doc('adminUsers/${user.uid}')
        .get(const GetOptions(source: Source.server));
    return doc.data()?['role'] == 'admin' &&
        doc.data()?['managedByOwner'] == true;
  }

  Stream<Map<String, bool>> watchAdminMembers() => FirebaseFirestore.instance
      .collection('adminUsers')
      .snapshots()
      .map((snapshot) => {
            for (final doc in snapshot.docs)
              if (doc.data()['role'] == 'admin' &&
                  doc.data()['managedByOwner'] == true)
                doc.id: true
          });

  Future<void> setAdminMember(String uid, bool enabled) async {
    if (!await isCurrentUserOwner()) throw StateError('Owner access required');
    final store = FirebaseFirestore.instance;
    final batch = store.batch(), ref = store.doc('adminUsers/$uid');
    if (enabled) {
      batch.set(ref, {
        'role': 'admin',
        'managedByOwner': true,
        'grantedBy': FirebaseAuth.instance.currentUser!.uid,
        'grantedAt': FieldValue.serverTimestamp()
      });
    } else {
      batch.delete(ref);
    }
    batch.set(store.collection('adminAudit').doc(), {
      'actorUserId': FirebaseAuth.instance.currentUser!.uid,
      'action': enabled ? 'grant_admin' : 'revoke_admin',
      'targetId': uid,
      'createdAt': FieldValue.serverTimestamp()
    });
    await batch.commit();
  }

  Future<void> grantBoost(String uid, String grantId) async {
    if (!await isCurrentUserAdmin()) throw StateError('Admin access required');
    final store = FirebaseFirestore.instance,
        account = FirebaseFirestore.instance.doc('accounts/$uid');
    final grant = store.collection('boostGrants').doc(grantId);
    await store.runTransaction((tx) async {
      final before = await tx.get(account), previous = await tx.get(grant);
      if (previous.exists) {
        if (previous.data()?['userId'] != uid ||
            previous.data()?['amount'] != 1) {
          throw StateError('Grant conflict');
        }
        return;
      }
      if (!before.exists) throw StateError('Account does not exist');
      tx.update(account, {
        'boostCredits':
            (before.data()?['boostCredits'] as num? ?? 0).toInt() + 1,
        'boostGrantId': grant.id
      });
      tx.set(grant, {
        'userId': uid,
        'amount': 1,
        'actorUserId': FirebaseAuth.instance.currentUser!.uid,
        'createdAt': FieldValue.serverTimestamp()
      });
    });
  }

  Future<void> recordActivity(AccountProfile? profile) async {
    final user = FirebaseAuth.instance.currentUser;
    if (!enabled ||
        user == null ||
        user.isAnonymous ||
        profile?.userId != user.uid) {
      return;
    }
    final ref = FirebaseFirestore.instance.doc('accounts/${user.uid}');
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final before = await tx.get(ref);
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('Account changed');
      }
      tx.set(
          ref,
          {
            if (!before.exists)
              ...profile!.toJson()
                ..remove('avatarPath')
                ..remove('email')
                ..remove('phoneNumber')
                ..remove('lastSeenAt'),
            if (user.emailVerified && user.email != null) 'email': user.email,
            if (user.phoneNumber != null) 'phoneNumber': user.phoneNumber,
            'lastSeenAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
    });
  }

  Future<List<BabyItem>?> loadItems() async {
    if (!enabled) return null;
    final snapshot = await FirebaseFirestore.instance
        .collection('listings')
        .get(const GetOptions(source: Source.server));
    return snapshot.docs.map((doc) => BabyItem.fromJson(doc.data())).toList();
  }

  Stream<List<BabyItem>> watchItems(
      {ValueChanged<List<BabyItem>>? onServerSnapshot}) {
    if (!enabled) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('listings')
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      final items =
          snapshot.docs.map((doc) => BabyItem.fromJson(doc.data())).toList();
      if (!snapshot.metadata.isFromCache) onServerSnapshot?.call(items);
      return items;
    });
  }

  Future<List<Conversation>?> loadConversations() async {
    if (!enabled) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    final pages = await Future.wait([
      _conversationsFor(uid).get(),
      _conversationsFor(uid, direct: true).get()
    ]);
    return pages
        .expand((page) =>
            page.docs.map((doc) => _conversationFromSnapshot(doc, uid)))
        .toList();
  }

  Stream<List<Conversation>> watchConversations() {
    if (!enabled) return const Stream.empty();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return Stream.value([]);
    final latest = <bool, List<Conversation>>{};
    final subscriptions = <StreamSubscription>[];
    late StreamController<List<Conversation>> output;
    output = StreamController<List<Conversation>>(onListen: () {
      for (final direct in [false, true]) {
        subscriptions.add(_conversationsFor(uid, direct: direct)
            .snapshots(includeMetadataChanges: true)
            .listen((page) {
          latest[direct] = page.docs
              .map((doc) => _conversationFromSnapshot(doc, uid))
              .toList();
          if (latest.length == 2) {
            output.add([...latest[false]!, ...latest[true]!]);
          }
        }, onError: output.addError));
      }
    }, onCancel: () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    });
    return output.stream;
  }

  Conversation _conversationFromSnapshot(
      QueryDocumentSnapshot<Map<String, dynamic>> doc, String uid) {
    final c = Conversation.fromJson(doc.data());
    if (doc.metadata.hasPendingWrites || doc.metadata.isFromCache) return c;
    return c.copyWith(
        messages: c.messages
            .map((m) => m.senderUserId == uid
                ? m.copyWith(delivery: MessageDelivery.synced)
                : m)
            .toList());
  }

  Query<Map<String, dynamic>> _conversationsFor(String uid,
          {bool direct = false}) =>
      FirebaseFirestore.instance
          .collection(direct ? 'directConversations' : 'conversations')
          .where(Filter.or(
            Filter('buyerUserId', isEqualTo: uid),
            Filter('sellerUserId', isEqualTo: uid),
          ));

  Stream<List<String>> watchFollowedUsers(String uid) => FirebaseFirestore
      .instance
      .collection('accounts')
      .doc(uid)
      .snapshots()
      .map((doc) => ((doc.data()?['followedUserIds'] as List<dynamic>?) ?? [])
          .whereType<String>()
          .toList());

  Future<List<ItemReport>?> loadReports() async {
    if (!enabled) return null;
    final snapshot =
        await FirebaseFirestore.instance.collection('reports').get();
    return snapshot.docs.map((doc) => ItemReport.fromJson(doc.data())).toList();
  }

  Future<List<String>?> loadBlockedUsers() async {
    if (!enabled) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];
    if (!await isCurrentUserAdmin()) {
      final status =
          await FirebaseFirestore.instance.doc('userStatus/$uid').get();
      return status.data()?['blocked'] == true ? [uid] : [];
    }
    final doc = await FirebaseFirestore.instance
        .collection('admin')
        .doc('blockedUsers')
        .get();
    final userIds = doc.data()?['userIds'] as List<dynamic>?;
    return userIds?.whereType<String>().toList();
  }

  Future<String?> uploadPhoto(File file) async {
    if (!enabled || !file.existsSync()) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final name = '${sha256.convert(await file.readAsBytes())}.jpg';
    final ref = FirebaseStorage.instance.ref('listing_photos/$uid/$name');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Future<String?> uploadProfilePhoto(File file) async {
    if (!enabled || !file.existsSync()) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final ref = FirebaseStorage.instance.ref(
        'profile_photos/$uid/${sha256.convert(await file.readAsBytes())}.jpg');
    await ref.putFile(file);
    return ref.getDownloadURL();
  }

  Stream<PeerBlockState> watchPeerBlock(String peer) {
    final uid = userId;
    if (!enabled || uid == null) return Stream.value(const PeerBlockState());
    final db = FirebaseFirestore.instance;
    final values = <bool, bool>{};
    final subscriptions = <StreamSubscription>[];
    late StreamController<PeerBlockState> output;
    output = StreamController<PeerBlockState>(onListen: () {
      for (final own in [true, false]) {
        final path = own
            ? 'accounts/$uid/blockedPeers/$peer'
            : 'accounts/$peer/blockedPeers/$uid';
        subscriptions.add(db.doc(path).snapshots().listen((d) {
          values[own] = d.exists;
          if (values.length == 2) {
            output.add(
                PeerBlockState(byMe: values[true]!, byPeer: values[false]!));
          }
        }, onError: output.addError));
      }
    }, onCancel: () async {
      for (final s in subscriptions) {
        await s.cancel();
      }
    });
    return output.stream;
  }

  Stream<List<Map<String, dynamic>>> watchBlockedPeers() =>
      FirebaseFirestore.instance
          .collection('accounts/$userId/blockedPeers')
          .snapshots()
          .map((s) => s.docs
              .map((d) => <String, dynamic>{...d.data(), 'userId': d.id})
              .toList());

  Future<void> setPeerBlocked(String peer, String name, bool blocked) async {
    if (!enabled ||
        userId == null ||
        peer == userId ||
        peer.isEmpty ||
        peer.contains('/')) {
      throw StateError('Invalid account');
    }
    final ref =
        FirebaseFirestore.instance.doc('accounts/$userId/blockedPeers/$peer');
    if (blocked) {
      await ref.set({
        'name': name.substring(0, min(80, name.length)),
        'createdAt': FieldValue.serverTimestamp()
      }).timeout(const Duration(seconds: 15));
    } else {
      await ref.delete().timeout(const Duration(seconds: 15));
    }
  }

  Future<void> reportChatSafety(
      {required String target,
      required String reason,
      String scope = 'user',
      String sourceId = '',
      String messageId = '',
      int messageIndex = -1}) async {
    final uid = userId;
    if (!enabled || uid == null || target == uid || reason.trim().length < 3) {
      throw StateError('Invalid report');
    }
    final id = sha256
        .convert(utf8.encode('$uid|$target|$scope|$sourceId|$messageId'))
        .toString();
    final db = FirebaseFirestore.instance, ref = dbSafeReport(id);
    await db.runTransaction((tx) async {
      if (userId != uid) throw StateError('Account changed');
      final previous = await tx.get(ref);
      if (previous.exists) return;
      var text = '';
      var photos = <String>[];
      if (scope != 'user') {
        final source = await tx.get(db.doc(scope == 'parentCircles'
            ? '$scope/$sourceId/messages/$messageId'
            : '$scope/$sourceId'));
        final data = source.data();
        if (data == null) throw StateError('Message no longer exists');
        final Map<String, dynamic> message;
        if (scope == 'parentCircles') {
          message = data;
        } else {
          final messages = (data['messages'] as List?) ?? [];
          if (messageIndex < 0 || messageIndex >= messages.length) {
            throw StateError('Message not synchronized');
          }
          message = Map<String, dynamic>.from(messages[messageIndex] as Map);
          if (message['id'] != messageId) throw StateError('Message changed');
        }
        if (message['senderUserId'] != target) throw StateError('Wrong sender');
        text = message['text'] as String? ?? '';
        photos = ((message['photoPaths'] as List?) ?? [])
            .whereType<String>()
            .toList();
      }
      if (userId != uid) throw StateError('Account changed');
      tx.set(ref, {
        'reporterUserId': uid,
        'targetUserId': target,
        'scope': scope,
        'sourceId': sourceId,
        'messageId': messageId,
        'messageIndex': messageIndex,
        'text': text,
        'photoPaths': photos,
        'reason': reason.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp()
      });
    }).timeout(const Duration(seconds: 15));
  }

  DocumentReference<Map<String, dynamic>> dbSafeReport(String id) =>
      FirebaseFirestore.instance.doc('chatReports/$id');
  Stream<List<Map<String, dynamic>>> watchChatReports({int limit = 50}) =>
      FirebaseFirestore.instance
          .collection('chatReports')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => s.docs
              .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
              .toList());
  Future<void> resolveChatReport(String id, String status) async {
    await dbSafeReport(id).update({
      'status': status,
      'reviewedBy': userId,
      'reviewedAt': FieldValue.serverTimestamp()
    }).timeout(const Duration(seconds: 15));
  }

  Future<List<String>> uploadChatPhotos(
      Conversation c, ChatMessage message) async {
    final uid = userId;
    if (!enabled ||
        uid == null ||
        message.senderUserId != uid ||
        !c.isMember(uid)) {
      throw StateError('Account changed');
    }
    final db = FirebaseFirestore.instance,
        scope = db.doc('chatPhotoScopes/${c.id}');
    await db.runTransaction((tx) async {
      final current = await tx.get(scope);
      if (!current.exists) {
        tx.set(scope, {
          'buyerUserId': c.buyerUserId,
          'sellerUserId': c.sellerUserId,
          'isDirectChat': c.isDirectChat,
          'originCircleId': c.originCircleId ?? '',
          'listingId': c.isDirectChat ? '' : c.item.id
        });
      }
    });
    if (userId != uid) throw StateError('Account changed');
    final paths = <String>[];
    for (final path in message.photoPaths) {
      if (validPrivatePhotoPath(path, c.id, uid, message.id!)) {
        paths.add(path);
        continue;
      }
      final file = File(path), bytes = await File(path).readAsBytes();
      if (bytes.isEmpty || bytes.length >= 10 * 1024 * 1024) {
        throw StateError('Photo too large');
      }
      if (userId != uid) {
        throw StateError('Account changed');
      }
      final target =
          'chat_photos/$uid/${c.id}/${message.id}/${sha256.convert(bytes)}.jpg';
      final ref = FirebaseStorage.instance.ref(target);
      try {
        await ref.getMetadata();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') rethrow;
        await ref
            .putFile(file, SettableMetadata(contentType: 'image/jpeg'))
            .timeout(const Duration(seconds: 40));
      }
      paths.add(target);
    }
    return paths;
  }

  Future<List<String>> healthCheck() async {
    final results = <String>[];
    if (!enabled) return ['Firebase 初始化：失敗'];
    final user = FirebaseAuth.instance.currentUser ??
        (await FirebaseAuth.instance.signInAnonymously()).user;
    results.add(user == null ? 'Auth：失敗' : 'Auth：OK');
    try {
      final doc = FirebaseFirestore.instance
          .collection('accounts')
          .doc(user?.uid ?? 'unknown');
      await doc.set({'healthCheckedAt': DateTime.now().toIso8601String()},
          SetOptions(merge: true));
      await doc.get();
      results.add('Firestore 帳戶寫入/讀取：OK');
    } catch (_) {
      results.add('Firestore 帳戶寫入/讀取：失敗');
    }
    try {
      await FirebaseFirestore.instance.collection('listings').limit(1).get();
      results.add('Firestore 刊登讀取：OK');
    } catch (_) {
      results.add('Firestore 刊登讀取：失敗');
    }
    if (user == null) {
      results.add('Storage：未登入未測試');
    } else {
      try {
        final ref = FirebaseStorage.instance
            .ref('listing_photos/${user.uid}/healthcheck.png');
        await ref.putData(
          Uint8List.fromList([0]),
          SettableMetadata(contentType: 'image/png'),
        );
        results.add('Storage 相片上載：OK');
      } catch (_) {
        results.add('Storage 相片上載：未啟用或未授權');
      }
    }
    return results;
  }
}

class DraftListing {
  const DraftListing({
    required this.title,
    required this.category,
    required this.tradeType,
    required this.condition,
    required this.handover,
    required this.station,
    required this.description,
    required this.photoPaths,
    required this.ageRange,
    required this.cleanliness,
    this.meetingStations = const [],
    this.isBoosted = false,
    this.price,
    this.swapWish,
  });

  final String title;
  final String category;
  final TradeType tradeType;
  final String condition;
  final String handover;
  final String station;
  final List<String> meetingStations;
  final String description;
  final List<String> photoPaths;
  final String ageRange;
  final String cleanliness;
  final bool isBoosted;
  final int? price;
  final String? swapWish;

  DraftListing copyWith({List<String>? photoPaths}) {
    return DraftListing(
      title: title,
      category: category,
      tradeType: tradeType,
      condition: condition,
      handover: handover,
      station: station,
      meetingStations: meetingStations,
      description: description,
      photoPaths: photoPaths ?? this.photoPaths,
      ageRange: ageRange,
      cleanliness: cleanliness,
      isBoosted: isBoosted,
      price: price,
      swapWish: swapWish,
    );
  }
}

class ProductSuggestion {
  const ProductSuggestion({required this.title, required this.category});
  final String title, category;
}

ProductSuggestion? suggestFromImageLabels(Iterable<String> labels) {
  final text = labels.join(' ').toLowerCase();
  bool has(List<String> terms) => terms.any(text.contains);
  if (has(['camera', '相機', '相机', 'photographic'])) {
    return const ProductSuggestion(title: '兒童相機', category: '玩具');
  }
  if (has(['stroller', 'pram', 'baby carriage', 'car seat'])) {
    return const ProductSuggestion(title: 'BB 出行用品', category: '出行用品');
  }
  if (has(
      ['baby bottle', 'feeding bottle', 'pacifier', 'spoon', 'tableware'])) {
    return const ProductSuggestion(title: 'BB 餵食用品', category: '餵食用品');
  }
  if (has(['book', 'textbook', 'comic'])) {
    return const ProductSuggestion(title: '兒童繪本 / 教材', category: '書本教材');
  }
  if (has(['stool', 'chair', 'table', 'crib', 'bed', 'furniture'])) {
    return const ProductSuggestion(title: 'BB 傢俬用品', category: '傢俬');
  }
  if (has(['toy', 'doll', 'teddy', 'puzzle', 'building block', 'ball'])) {
    return const ProductSuggestion(title: 'BB 玩具', category: '玩具');
  }
  return null;
}

String recognizedPhotoText(Iterable<String> labels) => labels
    .where((label) => label.startsWith('text:'))
    .map((label) => label.substring(5).trim())
    .where((text) => text.isNotEmpty)
    .toSet()
    .join('\n');

const _photoRecognitionChannel = MethodChannel('app_1212/photo_recognition');

Future<List<String>> recognizePhotoLabels(String path) async {
  final labels = await _photoRecognitionChannel.invokeListMethod<String>(
    'classifyPhoto',
    {'path': path},
  );
  return labels ?? const [];
}

enum MessageDelivery { local, pending, synced, failed }

class ChatMessage {
  const ChatMessage({
    required this.senderUserId,
    required this.text,
    this.id,
    this.sentAt,
    this.delivery,
    this.photoPaths = const [],
  });

  final String? id;
  final String senderUserId;
  final String text;
  final DateTime? sentAt;
  final MessageDelivery? delivery;
  final List<String> photoPaths;
  ChatMessage copyWith({MessageDelivery? delivery, List<String>? photoPaths}) =>
      ChatMessage(
          id: id,
          senderUserId: senderUserId,
          text: text,
          sentAt: sentAt,
          delivery: delivery ?? this.delivery,
          photoPaths: photoPaths ?? this.photoPaths);

  Map<String, Object?> toJson({bool includeLocalState = false}) => {
        'id': id,
        'senderUserId': senderUserId,
        'text': text,
        'sentAt': sentAt?.toIso8601String(),
        if (photoPaths.isNotEmpty)
          'photoPaths': includeLocalState
              ? photoPaths
              : photoPaths.where((p) => p.startsWith('chat_photos/')).toList(),
        if (includeLocalState && delivery != null)
          'localDelivery': delivery!.name,
      };

  factory ChatMessage.fromJson(Object? value, {required String legacySender}) {
    if (value is String) {
      return ChatMessage(senderUserId: legacySender, text: value);
    }
    final json = Map<String, dynamic>.from(value as Map);
    return ChatMessage(
      id: json['id'] as String?,
      senderUserId: json['senderUserId'] as String? ?? legacySender,
      text: json['text'] as String? ?? '',
      photoPaths:
          ((json['photoPaths'] as List?) ?? []).whereType<String>().toList(),
      sentAt: DateTime.tryParse(json['sentAt'] as String? ?? ''),
      delivery: MessageDelivery.values
          .where((v) => v.name == json['localDelivery'])
          .firstOrNull,
    );
  }
}

List<ChatMessage> unsyncedOwnMessages(
    List<ChatMessage> local, List<ChatMessage> saved, String userId) {
  final known = saved.map((m) => '${m.senderUserId}:${m.id}').toSet();
  return local
      .where((m) =>
          m.senderUserId == userId &&
          m.id != null &&
          m.id!.isNotEmpty &&
          known.add('${m.senderUserId}:${m.id}'))
      .toList();
}

List<ChatMessage> mergeChatMessages(
    List<ChatMessage> remote, List<ChatMessage> local) {
  final byId = <String, ChatMessage>{};
  for (final message in [...remote, ...local]) {
    final key = message.id == null
        ? jsonEncode(message.toJson())
        : '${message.senderUserId}:${message.id}';
    final previous = byId[key];
    if (previous?.delivery == MessageDelivery.synced &&
        message.delivery != MessageDelivery.synced) {
      continue;
    }
    if (previous?.photoPaths.isNotEmpty == true &&
        previous!.photoPaths.every((p) => p.startsWith('chat_photos/')) &&
        message.photoPaths.any((p) => !p.startsWith('chat_photos/'))) {
      continue;
    }
    byId[key] = message;
  }
  final untimed =
      byId.values.where((message) => message.sentAt == null).toList();
  final timed = byId.values.where((message) => message.sentAt != null).toList();
  timed.sort((a, b) {
    final byTime = a.sentAt!.compareTo(b.sentAt!);
    return byTime != 0 ? byTime : (a.id ?? a.text).compareTo(b.id ?? b.text);
  });
  return [...untimed, ...timed];
}

String newChatMessageId(String userId) =>
    '$userId-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

class CircleMessage {
  const CircleMessage({
    required this.id,
    required this.senderUserId,
    required this.senderName,
    required this.text,
    this.listingId,
    this.photoPaths = const [],
    this.sentAt,
  });

  final DateTime? sentAt;
  final String id;
  final String senderUserId;
  final String senderName;
  final String text;
  final String? listingId;
  final List<String> photoPaths;

  factory CircleMessage.fromDocument(
      QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    return CircleMessage(
      id: document.id,
      sentAt: noticeDate(data['sentAt']),
      senderUserId: data['senderUserId'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '1212 家長',
      text: data['text'] as String? ?? '',
      listingId: data['listingId'] as String?,
      photoPaths: ((data['photoPaths'] as List?) ?? [])
          .whereType<String>()
          .where((path) => validCirclePhotoPath(
              path,
              document.reference.parent.parent!.id,
              data['senderUserId'] as String? ?? '',
              document.id))
          .toList(),
    );
  }
}

enum SwapStatus { pending, accepted, declined, cancelled }

class Conversation {
  const Conversation({
    required this.id,
    required this.parentName,
    required this.item,
    required this.lastMessage,
    required this.tag,
    this.buyerUserId = 'local-guest-user',
    this.sellerUserId = 'system-seed',
    this.isSwapOffer = false,
    this.buyerName,
    this.sellerName,
    this.offeredItem,
    this.offeredPhotoPaths = const [],
    this.swapStatus = SwapStatus.pending,
    this.messages = const [],
    this.isCompleted = false,
    this.completionRequestedByBuyer = false,
    this.sellerConfirmedCompletion = false,
    this.buyerRating,
    this.sellerRating,
    this.buyerReviewNote,
    this.sellerReviewNote,
    this.priceOffer,
    this.isDirectChat = false,
    this.originCircleId,
  });

  final String id;
  final String parentName;
  final String? buyerName, sellerName;
  final BabyItem item;
  final String lastMessage;
  final String tag;
  final String buyerUserId;
  final String sellerUserId;
  final bool isSwapOffer;
  final String? offeredItem;
  final List<String> offeredPhotoPaths;
  final SwapStatus swapStatus;
  final List<ChatMessage> messages;
  final bool isCompleted;
  final bool completionRequestedByBuyer, sellerConfirmedCompletion;
  // Ratings are named for their author, and apply to the other participant.
  final int? buyerRating;
  final int? sellerRating;
  final bool isDirectChat;
  final String? originCircleId;
  final PriceOffer? priceOffer;
  final String? buyerReviewNote;
  final String? sellerReviewNote;

  String counterpartyName(String uid, String language) =>
      (uid == sellerUserId ? buyerName : sellerName) ??
      AppText(language).value(parentName == '你' ? '用戶' : parentName);
  String tradeRole(String uid) => isDirectChat
      ? '私訊'
      : isSwapOffer
          ? '交換'
          : uid == sellerUserId
              ? '售賣'
              : '購買';

  bool isMember(String userId) =>
      buyerUserId == userId || sellerUserId == userId;

  int? ratingReceivedBy(String userId) {
    if (buyerUserId == sellerUserId) return null;
    if (userId == sellerUserId) return buyerRating;
    if (userId == buyerUserId) return sellerRating;
    return null;
  }

  bool hasReviewFrom(String userId) =>
      (userId == buyerUserId && buyerRating != null) ||
      (userId == sellerUserId && sellerRating != null);

  Conversation copyWith({
    SwapStatus? swapStatus,
    List<String>? offeredPhotoPaths,
    String? lastMessage,
    List<ChatMessage>? messages,
    bool? isCompleted,
    bool? completionRequestedByBuyer,
    bool? sellerConfirmedCompletion,
    int? buyerRating,
    int? sellerRating,
    String? buyerReviewNote,
    String? sellerReviewNote,
    PriceOffer? priceOffer,
  }) {
    return Conversation(
      id: id,
      isDirectChat: isDirectChat,
      originCircleId: originCircleId,
      priceOffer: priceOffer ?? this.priceOffer,
      parentName: parentName,
      buyerName: buyerName,
      sellerName: sellerName,
      item: item,
      lastMessage: lastMessage ?? this.lastMessage,
      tag: tag,
      buyerUserId: buyerUserId,
      sellerUserId: sellerUserId,
      isSwapOffer: isSwapOffer,
      offeredItem: offeredItem,
      offeredPhotoPaths: offeredPhotoPaths ?? this.offeredPhotoPaths,
      swapStatus: swapStatus ?? this.swapStatus,
      messages: messages ?? this.messages,
      isCompleted: isCompleted ?? this.isCompleted,
      completionRequestedByBuyer:
          completionRequestedByBuyer ?? this.completionRequestedByBuyer,
      sellerConfirmedCompletion:
          sellerConfirmedCompletion ?? this.sellerConfirmedCompletion,
      buyerRating: buyerRating ?? this.buyerRating,
      sellerRating: sellerRating ?? this.sellerRating,
      buyerReviewNote: buyerReviewNote ?? this.buyerReviewNote,
      sellerReviewNote: sellerReviewNote ?? this.sellerReviewNote,
    );
  }

  Map<String, Object?> toJson({bool includeLocalState = false}) => isDirectChat
      ? {
          'id': id,
          'isDirectChat': true,
          'originCircleId': originCircleId,
          'buyerUserId': buyerUserId,
          'sellerUserId': sellerUserId,
          'parentName': parentName,
          'buyerName': buyerName,
          'sellerName': sellerName,
          'tag': '私訊',
          'lastMessage': lastMessage,
          'messages': messages
              .map((m) => m.toJson(includeLocalState: includeLocalState))
              .toList(),
        }
      : {
          'id': id,
          if (priceOffer != null) 'priceOffer': priceOffer!.toJson(),
          'parentName': parentName,
          'buyerName': buyerName,
          'sellerName': sellerName,
          'item': includeLocalState ? item.toJson() : item.toCloudJson(),
          'lastMessage': lastMessage,
          'tag': tag,
          'buyerUserId': buyerUserId,
          'sellerUserId': sellerUserId,
          'isSwapOffer': isSwapOffer,
          'offeredItem': offeredItem,
          'offeredPhotoPaths': includeLocalState
              ? offeredPhotoPaths
              : offeredPhotoPaths.where(isCloudPhotoPath).toList(),
          'swapStatus': swapStatus.name,
          'messages': messages
              .map((message) =>
                  message.toJson(includeLocalState: includeLocalState))
              .toList(),
          'isCompleted': isCompleted,
          if (completionRequestedByBuyer) 'completionRequestedByBuyer': true,
          if (sellerConfirmedCompletion) 'sellerConfirmedCompletion': true,
          'buyerRating': buyerRating,
          'sellerRating': sellerRating,
          'buyerReviewNote': buyerReviewNote,
          'sellerReviewNote': sellerReviewNote,
        };

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final messages = mergeChatMessages(
      ((json['messages'] as List<dynamic>?) ?? const [])
          .map((message) => ChatMessage.fromJson(
                message,
                legacySender:
                    json['buyerUserId'] as String? ?? 'local-guest-user',
              ))
          .toList(),
      const [],
    );
    return Conversation(
      id: json['id'] as String,
      isDirectChat: json['isDirectChat'] == true,
      originCircleId: json['originCircleId'] as String?,
      priceOffer: json['priceOffer'] is Map
          ? PriceOffer.fromJson(
              Map<String, dynamic>.from(json['priceOffer'] as Map))
          : null,
      parentName: json['parentName'] as String,
      buyerName: json['buyerName'] as String?,
      sellerName: json['sellerName'] as String?,
      item: json['isDirectChat'] == true
          ? directChatContext
          : BabyItem.fromJson(json['item'] as Map<String, dynamic>),
      lastMessage:
          messages.isEmpty ? json['lastMessage'] as String : messages.last.text,
      tag: json['tag'] as String,
      buyerUserId: json['buyerUserId'] as String? ?? 'local-guest-user',
      sellerUserId: json['sellerUserId'] as String? ?? 'system-seed',
      isSwapOffer: json['isSwapOffer'] as bool? ?? false,
      isCompleted: json['isCompleted'] as bool? ?? false,
      completionRequestedByBuyer: json['completionRequestedByBuyer'] == true,
      sellerConfirmedCompletion: json['sellerConfirmedCompletion'] == true,
      buyerRating: json['buyerRating'] as int?,
      sellerRating: json['sellerRating'] as int?,
      buyerReviewNote: json['buyerReviewNote'] as String?,
      sellerReviewNote: json['sellerReviewNote'] as String?,
      offeredItem: json['offeredItem'] as String?,
      offeredPhotoPaths: ((json['offeredPhotoPaths'] as List?) ?? [])
          .whereType<String>()
          .toList(),
      swapStatus:
          SwapStatus.values.byName(json['swapStatus'] as String? ?? 'pending'),
      messages: messages,
    );
  }
}

class BabyItem {
  const BabyItem({
    required this.id,
    required this.title,
    required this.ageRange,
    required this.condition,
    required this.station,
    required this.tradeType,
    required this.trustLine,
    required this.sampleColor,
    required this.sampleIcon,
    this.ownerUserId = 'system-seed',
    this.ownerName = '',
    this.publishedAt,
    this.meetingStations = const [],
    this.category = '玩具',
    this.price,
    this.swapWish,
    this.isFavorite = false,
    this.listingStatus = ListingStatus.active,
    this.cleanliness = '已清潔',
    this.description = '少用，功能正常，有正常使用痕跡。希望俾下一個家庭繼續用。',
    this.photoPaths = const [],
    this.isReviewed = false,
    this.reviewRating,
    this.reviewNote,
    this.receivedReviewRating,
    this.receivedReviewNote,
    this.isBoosted = false,
  });

  final String id;
  final String title;
  final String ageRange;
  final String condition;
  final String station;
  final TradeType tradeType;
  final String trustLine;
  final Color sampleColor;
  final IconData sampleIcon;
  final String ownerUserId;
  final String ownerName;
  final DateTime? publishedAt;
  DateTime? get publicationTime => publishedAt ?? legacyPublicationTime(id);
  final List<String> meetingStations;
  final String category;
  final int? price;
  final String? swapWish;
  final bool isFavorite;
  final ListingStatus listingStatus;
  final String cleanliness;
  final String description;
  final List<String> photoPaths;
  final bool isReviewed;
  final int? reviewRating;
  final String? reviewNote;
  final int? receivedReviewRating;
  final String? receivedReviewNote;
  final bool isBoosted;

  bool get isHygieneRestricted => kHygieneCategories.contains(category);
  bool get acceptsSwap =>
      tradeType == TradeType.swap || (swapWish?.trim().isNotEmpty ?? false);
  List<String> get effectiveMeetingStations => meetingStations.isNotEmpty
      ? List.unmodifiable(meetingStations)
      : station.endsWith('站')
          ? [station.substring(0, station.length - 1)]
          : const [];
  String get locationLabel => effectiveMeetingStations.isEmpty
      ? station
      : effectiveMeetingStations.map((v) => '$v站').join(' / ');
  String handoverText(String language) {
    final t = AppText(language);
    final locations =
        effectiveMeetingStations.map((v) => t.value('$v站')).join(' / ');
    return locations.isEmpty
        ? t.value(station)
        : t('面交：$locations', 'Meet at $locations', '面交：$locations');
  }

  String get meta => '$ageRange · $condition · $locationLabel';
  String? get primaryPhotoPath => photoPaths.isEmpty ? null : photoPaths.first;

  String get statusLabel {
    switch (tradeType) {
      case TradeType.free:
        return '免費';
      case TradeType.sale:
        return 'HK\$$price';
      case TradeType.swap:
        return '可交換';
    }
  }

  String get listingStatusLabel {
    switch (listingStatus) {
      case ListingStatus.active:
        return tradeType == TradeType.swap ? '可交換' : '刊登中';
      case ListingStatus.paused:
        return '已暫停';
      case ListingStatus.held:
        return '已保留';
      case ListingStatus.completed:
        return tradeType == TradeType.free
            ? '已送出'
            : tradeType == TradeType.swap
                ? '已交換'
                : '已售出';
      case ListingStatus.blocked:
        return '已下架';
      case ListingStatus.deleted:
        return '已刪除';
    }
  }

  Color get listingStatusColor {
    switch (listingStatus) {
      case ListingStatus.active:
        return AppColors.green;
      case ListingStatus.paused:
      case ListingStatus.held:
        return AppColors.yellow;
      case ListingStatus.completed:
        return AppColors.red;
      case ListingStatus.blocked:
        return AppColors.red;
      case ListingStatus.deleted:
        return AppColors.muted;
    }
  }

  BabyItem copyWith({
    String? id,
    String? ownerUserId,
    String? ownerName,
    bool? isFavorite,
    ListingStatus? listingStatus,
    bool? isReviewed,
    int? reviewRating,
    String? reviewNote,
    int? receivedReviewRating,
    String? receivedReviewNote,
    bool? isBoosted,
  }) {
    return BabyItem(
      id: id ?? this.id,
      title: title,
      ageRange: ageRange,
      condition: condition,
      station: station,
      tradeType: tradeType,
      trustLine: trustLine,
      sampleColor: sampleColor,
      sampleIcon: sampleIcon,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      ownerName: ownerName ?? this.ownerName,
      publishedAt: publishedAt,
      meetingStations: meetingStations,
      category: category,
      price: price,
      swapWish: swapWish,
      isFavorite: isFavorite ?? this.isFavorite,
      listingStatus: listingStatus ?? this.listingStatus,
      cleanliness: cleanliness,
      description: description,
      photoPaths: photoPaths,
      isReviewed: isReviewed ?? this.isReviewed,
      reviewRating: reviewRating ?? this.reviewRating,
      reviewNote: reviewNote ?? this.reviewNote,
      receivedReviewRating: receivedReviewRating ?? this.receivedReviewRating,
      receivedReviewNote: receivedReviewNote ?? this.receivedReviewNote,
      isBoosted: isBoosted ?? this.isBoosted,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'ageRange': ageRange,
        'condition': condition,
        'station': station,
        'tradeType': tradeType.name,
        'trustLine': trustLine,
        'sampleColor': sampleColor.toARGB32(),
        'sampleIcon': sampleIcon.codePoint,
        'ownerUserId': ownerUserId,
        'ownerName': ownerName,
        if (publishedAt != null) 'publishedAt': publishedAt!.toIso8601String(),
        'meetingStations': meetingStations,
        'category': category,
        'price': price,
        'swapWish': swapWish,
        'isFavorite': isFavorite,
        'listingStatus': listingStatus.name,
        'cleanliness': cleanliness,
        'description': description,
        'photoPaths': photoPaths,
        'isReviewed': isReviewed,
        'reviewRating': reviewRating,
        'reviewNote': reviewNote,
        'receivedReviewRating': receivedReviewRating,
        'receivedReviewNote': receivedReviewNote,
        'isBoosted': isBoosted,
      };

  Map<String, Object?> toCloudJson() => toJson()
    ..removeWhere((key, value) =>
        (key == 'ownerName' && ownerName.isEmpty) ||
        (key == 'meetingStations' && meetingStations.isEmpty))
    ..remove('isFavorite')
    ..['photoPaths'] = photoPaths.where(isCloudPhotoPath).toList();

  factory BabyItem.fromJson(Map<String, dynamic> json) => BabyItem(
        id: json['id'] as String,
        title: json['title'] as String,
        ageRange: json['ageRange'] as String,
        condition: json['condition'] as String,
        station: json['station'] as String,
        tradeType: TradeType.values.byName(json['tradeType'] as String),
        trustLine: json['trustLine'] as String,
        sampleColor: Color(json['sampleColor'] as int),
        sampleIcon:
            IconData(json['sampleIcon'] as int, fontFamily: 'MaterialIcons'),
        ownerUserId: json['ownerUserId'] as String? ?? 'system-seed',
        ownerName: json['ownerName'] as String? ?? '',
        publishedAt: json['publishedAt'] is Timestamp
            ? (json['publishedAt'] as Timestamp).toDate()
            : DateTime.tryParse(json['publishedAt'] as String? ?? ''),
        meetingStations: ((json['meetingStations'] as List?) ?? [])
            .whereType<String>()
            .toList(),
        category: json['category'] as String? ?? '玩具',
        price: json['price'] as int?,
        swapWish: json['swapWish'] as String?,
        isFavorite: json['isFavorite'] as bool? ?? false,
        listingStatus: ListingStatus.values.byName(
            json['listingStatus'] as String? ?? ListingStatus.active.name),
        cleanliness: json['cleanliness'] as String? ?? '已清潔',
        description: json['description'] as String? ?? '功能正常，可以繼續使用。',
        photoPaths: ((json['photoPaths'] as List<dynamic>?) ?? const [])
            .map((path) => path as String)
            .toList(),
        isReviewed: json['isReviewed'] as bool? ?? false,
        reviewRating: json['reviewRating'] as int?,
        reviewNote: json['reviewNote'] as String?,
        receivedReviewRating: json['receivedReviewRating'] as int?,
        receivedReviewNote: json['receivedReviewNote'] as String?,
        isBoosted: json['isBoosted'] as bool? ?? false,
      );
}

class AccountProfile {
  const AccountProfile({
    required this.userId,
    required this.name,
    required this.signInMethod,
    required this.lastActiveAt,
    this.avatarPath,
    this.avatarUrl,
    this.familySurvey,
    this.childAgeRange = '',
    this.savedSearches = const [],
    this.recentSearches = const [],
    this.notificationPreferences = const {},
    this.searchAlertsSince,
    this.email,
    this.phoneNumber,
    this.lastSeenAt,
  });

  final List<SavedSearch> savedSearches, recentSearches;
  final Map<String, bool> notificationPreferences;
  final DateTime? searchAlertsSince;
  final String? email, phoneNumber;
  final DateTime? lastSeenAt;
  final String userId;
  final String name;
  final String signInMethod;
  final DateTime lastActiveAt;
  final String? avatarPath;
  final String? avatarUrl;
  final Map<String, String>? familySurvey;
  final String childAgeRange;

  AccountProfile copyWith({
    String? name,
    String? avatarPath,
    String? avatarUrl,
    Map<String, String>? familySurvey,
    String? childAgeRange,
    List<SavedSearch>? savedSearches,
    List<SavedSearch>? recentSearches,
    Map<String, bool>? notificationPreferences,
    DateTime? searchAlertsSince,
    String? email,
    String? phoneNumber,
    DateTime? lastSeenAt,
  }) =>
      AccountProfile(
        userId: userId,
        name: name ?? this.name,
        signInMethod: signInMethod,
        lastActiveAt: lastActiveAt,
        avatarPath: avatarPath ?? this.avatarPath,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        familySurvey: familySurvey ?? this.familySurvey,
        childAgeRange: childAgeRange ?? this.childAgeRange,
        savedSearches: savedSearches ?? this.savedSearches,
        recentSearches: recentSearches ?? this.recentSearches,
        notificationPreferences:
            notificationPreferences ?? this.notificationPreferences,
        searchAlertsSince: searchAlertsSince ?? this.searchAlertsSince,
        email: email ?? this.email,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      );

  Map<String, Object?> toJson() => {
        'userId': userId,
        'name': name,
        'signInMethod': signInMethod,
        'lastActiveAt': lastActiveAt.toIso8601String(),
        'avatarPath': avatarPath,
        'avatarUrl': avatarUrl,
        'familySurvey': familySurvey,
        'childAgeRange': childAgeRange,
        'savedSearches': savedSearches.map((v) => v.toJson()).toList(),
        'recentSearches': recentSearches.map((v) => v.toJson()).toList(),
        'notificationPreferences': notificationPreferences,
        if (searchAlertsSince != null)
          'searchAlertsSince': searchAlertsSince!.toIso8601String(),
        if (email != null) 'email': email,
        if (phoneNumber != null) 'phoneNumber': phoneNumber,
        if (lastSeenAt != null) 'lastSeenAt': lastSeenAt!.toIso8601String(),
      };

  factory AccountProfile.fromJson(Map<String, dynamic> json) => AccountProfile(
        userId: json['userId'] as String? ?? '',
        name: json['name'] as String? ?? '用戶',
        signInMethod: json['signInMethod'] as String? ?? 'Demo',
        lastActiveAt:
            DateTime.tryParse(json['lastActiveAt'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        avatarPath: json['avatarPath'] as String?,
        childAgeRange: json['childAgeRange'] as String? ?? '',
        savedSearches: decodeSavedSearches(json['savedSearches']),
        recentSearches:
            decodeSavedSearches(json['recentSearches']).take(10).toList(),
        notificationPreferences:
            decodeNotificationPreferences(json['notificationPreferences']),
        searchAlertsSince: noticeDate(json['searchAlertsSince']),
        email: json['email'] as String?,
        phoneNumber: json['phoneNumber'] as String?,
        lastSeenAt: json['lastSeenAt'] is Timestamp
            ? (json['lastSeenAt'] as Timestamp).toDate()
            : DateTime.tryParse(json['lastSeenAt']?.toString() ?? ''),
        avatarUrl: json['avatarUrl'] as String?,
        familySurvey: (json['familySurvey'] as Map<String, dynamic>?)
            ?.map((key, value) => MapEntry(key, value.toString())),
      );
}

class ReviewResult {
  const ReviewResult({required this.rating, required this.note});
  final int rating;
  final String note;
}

class ItemReport {
  const ItemReport({
    required this.id,
    required this.itemId,
    required this.reporterUserId,
    required this.reason,
    required this.createdAt,
    this.reviewId,
    this.status = 'pending',
  });

  final String id;
  final String itemId;
  final String reporterUserId;
  final String reason;
  final DateTime createdAt;
  final String? reviewId;
  final String status;
  String get targetType => reviewId == null ? 'listing' : 'review';

  Map<String, Object?> toJson() => {
        'id': id,
        'itemId': itemId,
        'reporterUserId': reporterUserId,
        'reason': reason,
        'createdAt': createdAt.toIso8601String(),
        if (reviewId != null) 'reviewId': reviewId,
        'targetType': targetType,
      };

  factory ItemReport.fromJson(Map<String, dynamic> json) => ItemReport(
        id: json['id'] as String,
        itemId: json['itemId'] as String,
        reporterUserId: json['reporterUserId'] as String? ?? 'local-guest-user',
        reason: json['reason'] as String? ?? '其他',
        reviewId: json['reviewId'] as String?,
        status: json['status'] as String? ?? 'pending',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

bool isLegacyDemoItem(BabyItem item) =>
    const {'learning-table', 'stroller', 'wood-blocks'}.contains(item.id) &&
    const {'parent-amy', 'parent-cherry', 'parent-joey', 'system-seed'}
        .contains(item.ownerUserId);
bool isLegacyDemoConversation(Conversation c) =>
    const {'seed-buy', 'seed-sell'}.contains(c.id) && isLegacyDemoItem(c.item);

List<BabyItem> recoverLegacyListings(
    Iterable<BabyItem> cached, Iterable<BabyItem> remote, String uid) {
  final known = remote.map((v) => v.id).toSet();
  return cached
      .where((v) =>
          v.ownerUserId == uid &&
          v.id.startsWith('listing-') &&
          !isLegacyDemoItem(v) &&
          !known.contains(v.id) &&
          v.listingStatus != ListingStatus.deleted &&
          v.listingStatus != ListingStatus.blocked)
      .toList();
}

class AppState extends ChangeNotifier {
  AuthorizationStatus? _pushPermission;
  AuthorizationStatus? get pushPermission => _pushPermission;

  void updatePushPermission(AuthorizationStatus? status) {
    if (_pushPermission == status) return;
    _pushPermission = status;
    notifyListeners();
  }

  AppState();

  final List<BabyItem> _items = [];
  final List<Conversation> _conversations = [];
  final List<ItemReport> _reports = [];
  final Set<String> _blockedUserIds = {};
  final Set<String> _followedUserIds = {};
  final SavedItems savedItems = SavedItems();
  final PendingWrites pendingWrites = PendingWrites();
  UserReputation? publicReputation;
  void setReputation(UserReputation value) {
    publicReputation = value;
    notifyListeners();
  }

  String? freeBoostListingId;
  void markFreeBoostUsed(String? id) {
    if (id == null || id.isEmpty || freeBoostListingId == id) return;
    freeBoostListingId = id;
    notifyListeners();
  }

  VoidCallback? onNoticesChanged;
  bool noticeAllowed(String kind) =>
      noticeEnabled(accountProfile?.notificationPreferences ?? {}, kind);
  int get unreadNoticeCount =>
      notices.keys.where((id) => !readNoticeIds.contains(id)).length;
  int get unreadMessageCount => notices.values
      .where((n) =>
          const ['message', 'circle'].contains(n.kind) &&
          !readNoticeIds.contains(n.id))
      .length;
  void addNotice(AppNotice notice) {
    final previous = notices[notice.id];
    if (previous != null &&
        (previous.persisted || previous.source.isNotEmpty)) {
      return;
    }
    notices[notice.id] = notice;
    notifyListeners();
    onNoticesChanged?.call();
  }

  void mergeCloudNotices(List<AppNotice> incoming) {
    for (final n in incoming) {
      notices[n.id] = n;
      if (n.readAt != null) readNoticeIds.add(n.id);
    }
    notifyListeners();
  }

  void readCircleNotices(String id) {
    final ids = notices.values
        .where((n) =>
            n.kind == 'circle' &&
            n.targetId == id &&
            !readNoticeIds.contains(n.id))
        .map((n) => n.id)
        .toList();
    if (ids.isEmpty) return;
    readNoticeIds.addAll(ids);
    notifyListeners();
    onNoticesChanged?.call();
  }

  void readConversationNotices(String id) {
    final ids = notices.values
        .where((n) =>
            n.targetId == id &&
            const ['message', 'swap', 'review'].contains(n.kind))
        .map((n) => n.id);
    final changed = ids.any((id) => !readNoticeIds.contains(id));
    if (!changed) return;
    readNoticeIds.addAll(ids);
    notifyListeners();
    onNoticesChanged?.call();
  }

  void discoverListingNotices(Iterable<BabyItem> catalog) {
    if (!isSignedIn) return;
    final profile = accountProfile;
    for (final item in catalog) {
      final previous = findItem(item.id);
      if (item.ownerUserId == currentUserId) {
        if (noticeAllowed('listing') &&
            previous != null &&
            previous.listingStatus != item.listingStatus) {
          addNotice(AppNotice(
              id: 'listing:${item.id}:${item.listingStatus.name}',
              kind: 'listing',
              text: item.title,
              targetId: item.id,
              createdAt: DateTime.now(),
              source: {'status': item.listingStatus.name}));
        }
        continue;
      }
      if (item.listingStatus == ListingStatus.completed &&
          savedItems.ids.contains(item.id) &&
          noticeAllowed('favorite_sold')) {
        addNotice(AppNotice(
            id: 'favorite_sold:${item.id}',
            kind: 'favorite_sold',
            text: item.title,
            targetId: item.id,
            createdAt: DateTime.now(),
            source: {'tradeType': item.tradeType.name}));
      }
      if (item.listingStatus != ListingStatus.active ||
          !noticeAllowed('search_match') ||
          item.publishedAt == null ||
          profile == null) {
        continue;
      }
      final since = profile.searchAlertsSince;
      if (since == null || !item.publishedAt!.isAfter(since)) continue;
      for (final search in [
        ...profile.recentSearches,
        ...profile.savedSearches
      ]) {
        if (search.createdAt != null &&
            !item.publishedAt!.isAfter(search.createdAt!)) {
          continue;
        }
        final resolved = SavedSearch(
            id: search.id,
            query: search.query,
            sort: search.sort,
            trades: search.trades,
            ages: search.ages,
            categories: search.categories,
            region: search.region,
            station: search.station,
            regionStations: search.regionStations.isEmpty
                ? kMtrStationsByRegion[search.region] ?? const []
                : search.regionStations);
        if (matchesSearchNotice(resolved, item.toCloudJson())) {
          addNotice(AppNotice(
              id: 'search_match:${item.id}',
              kind: 'search_match',
              text: item.title,
              targetId: item.id,
              createdAt: DateTime.now(),
              source: {'query': search.query}));
          break;
        }
      }
    }
  }

  void discoverCircleNotices(
      String circleId, List<CircleMessage> messages, DateTime since) {
    if (!isSignedIn || !noticeAllowed('circle')) return;
    for (final message in messages) {
      if (message.senderUserId == currentUserId ||
          message.sentAt == null ||
          message.sentAt!.isBefore(since)) {
        continue;
      }
      addNotice(AppNotice(
          id: 'circle:$circleId:${message.id}',
          kind: 'circle',
          text: message.text,
          targetId: circleId,
          createdAt: message.sentAt!,
          source: {'messageId': message.id}));
    }
    notifyListeners();
  }

  final Map<String, AppNotice> notices = {};
  final Set<String> readNoticeIds = {};
  void readNotice(String id) {
    readNoticeIds.add(id);
    notifyListeners();
    onNoticesChanged?.call();
  }

  void readAllNotices() {
    readNoticeIds.addAll(notices.keys);
    notifyListeners();
    onNoticesChanged?.call();
  }

  final Map<String, BabyItem> pendingListings = {};
  final Map<String, String> listingSyncErrors = {};
  bool _swapOnly = false;
  String _language = '繁體中文';
  bool _isSignedIn = false;
  bool _isAdmin = false;
  bool isOwnerAdmin = false;
  int boostCredits = 0;
  String _profileName = '訪客爸媽';
  AccountProfile? _accountProfile;
  String _childAgeRange = '';

  List<BabyItem> get availableItems {
    final visible =
        _items.where((item) => item.listingStatus == ListingStatus.active);
    final filtered = visible.toList();
    filtered.sort((a, b) {
      if (a.isBoosted != b.isBoosted) return a.isBoosted ? -1 : 1;
      final age = ageProximity(a.ageRange, _childAgeRange)
          .compareTo(ageProximity(b.ageRange, _childAgeRange));
      if (age != 0) return age;
      final aFollowed = _followedUserIds.contains(a.ownerUserId),
          bFollowed = _followedUserIds.contains(b.ownerUserId);
      if (aFollowed != bFollowed) return aFollowed ? -1 : 1;
      return comparePublicationNewest(a, b);
    });
    return filtered;
  }

  List<BabyItem> get items => _swapOnly
      ? availableItems.where((item) => item.acceptsSwap).toList()
      : availableItems;

  List<BabyItem> get allItems => List.unmodifiable(_items);
  List<BabyItem> get favorites =>
      _items.where((item) => item.isFavorite).toList(growable: false);
  List<Conversation> get conversations => List.unmodifiable(_conversations);
  List<ItemReport> get reports => List.unmodifiable(_reports);
  bool get swapOnly => _swapOnly;
  String get language => _language;
  bool get isSignedIn => _isSignedIn;
  bool get isAdmin => _isAdmin;
  String get profileName => _profileName;
  AccountProfile? get accountProfile => _accountProfile;
  String get currentUserId => _isSignedIn
      ? (_accountProfile?.userId ?? 'local-guest-user')
      : 'local-guest-user';
  bool get isCurrentUserBlocked => _blockedUserIds.contains(currentUserId);
  Set<String> get blockedUserIds => Set.unmodifiable(_blockedUserIds);
  Set<String> get followedUserIds => Set.unmodifiable(_followedUserIds);
  String get childAgeRange => _childAgeRange;
  Iterable<BabyItem> get myCompletedItems => _items.where((item) =>
      isSignedIn &&
      item.ownerUserId == currentUserId &&
      item.listingStatus == ListingStatus.completed);
  Set<String> get reviewedItemIds => _conversations
      .where((conversation) =>
          conversation.isMember(currentUserId) &&
          conversation.hasReviewFrom(currentUserId))
      .map((conversation) => conversation.item.id)
      .toSet();

  Map<String, int> get receivedTradeRatings {
    if (!isSignedIn) return {};
    final ratings = <String, int>{};
    for (final conversation in _conversations) {
      if (!conversation.isCompleted) continue;
      final rating = conversation.ratingReceivedBy(currentUserId);
      if (rating != null && rating >= 0 && rating <= 5) {
        ratings[conversation.item.id] = rating;
      }
    }
    return ratings;
  }

  int get reviewCount =>
      publicReputation?.qualifyingCount ??
      receivedTradeRatings.values.where((rating) => rating >= 4).length;
  int get ratingCount =>
      publicReputation?.reviewCount ?? receivedTradeRatings.length;

  double? get averageRating {
    if (publicReputation != null) return publicReputation!.average;
    final ratings = receivedTradeRatings.values;
    if (ratings.isEmpty) return null;
    return ratings.reduce((a, b) => a + b) / ratings.length;
  }

  int get completedCount {
    if (publicReputation != null) return publicReputation!.completedCount;
    if (!isSignedIn) return 0;
    return _conversations
        .where((conversation) =>
            conversation.isCompleted && conversation.isMember(currentUserId))
        .map((conversation) => conversation.item.id)
        .toSet()
        .length;
  }

  TradeLevel get tradeLevel => TradeLevel.fromCount(reviewCount);
  String get achievementAssetPath => tradeLevel.assetPath;
  int get achievementBadgeCount => tradeLevel.badgeCount;
  String get achievementLabel => tradeLevel.legacyLabel;
  int get achievementRemainingToNext => tradeLevel.remaining;

  int get followingCount => _followedUserIds.length;
  int? _followerCount;
  int? get followerCount => _followerCount;
  void setFollowerCount(int? count) {
    if (count != null && count < 0) return;
    _followerCount = count;
    notifyListeners();
  }

  String userNameFor(String userId) {
    return switch (userId) {
      _ when userId == currentUserId => profileName,
      _ => AppText(_language).value('賣家'),
    };
  }

  bool isFollowingOwner(BabyItem item) =>
      item.ownerUserId != currentUserId &&
      _followedUserIds.contains(item.ownerUserId);

  void toggleFollowOwner(BabyItem item) => toggleFollowUser(item.ownerUserId);
  void toggleFollowUser(String uid) {
    if (uid == currentUserId) return;
    if (!_followedUserIds.add(uid)) _followedUserIds.remove(uid);
    pendingWrites.put('follow:$uid', _followedUserIds.contains(uid));
    notifyListeners();
  }

  BabyItem? findItem(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  void replaceItems(List<BabyItem> items) {
    final merged = {
      for (final item in items) item.id: item,
      ...pendingListings
    };
    _items
      ..clear()
      ..addAll(merged.values
          .map((v) => v.copyWith(isFavorite: savedItems.ids.contains(v.id))));
    notifyListeners();
  }

  void replaceConversations(List<Conversation> conversations) {
    _conversations
      ..clear()
      ..addAll(conversations);
    notifyListeners();
  }

  void mergeRemoteConversations(List<Conversation> remote) {
    for (final c in remote.where((c) => c.isMember(currentUserId))) {
      if (noticeAllowed('message')) {
        for (final message in c.messages
            .where((m) => m.senderUserId != currentUserId && m.id != null)) {
          addNotice(AppNotice(
              id: 'message:${c.id}:${message.id}',
              kind: 'message',
              text: message.text,
              targetId: c.id,
              createdAt: message.sentAt ?? DateTime.now(),
              source: {'messageId': message.id}));
        }
      }
      if (c.isCompleted &&
          !c.hasReviewFrom(currentUserId) &&
          noticeAllowed('review')) {
        addNotice(AppNotice(
            id: 'review:${c.id}',
            kind: 'review',
            text: c.item.title,
            targetId: c.id,
            createdAt: DateTime.now(),
            source: {'conversationId': c.id}));
      }
      if (c.isSwapOffer &&
          c.swapStatus != SwapStatus.pending &&
          noticeAllowed('swap')) {
        final recipient = c.swapStatus == SwapStatus.cancelled
            ? c.sellerUserId
            : c.buyerUserId;
        if (currentUserId == recipient) {
          addNotice(AppNotice(
              id: 'swap:${c.id}:${c.swapStatus.name}',
              kind: 'swap',
              text: c.item.title,
              targetId: c.id,
              createdAt: DateTime.now(),
              source: {'status': c.swapStatus.name}));
        }
      }
    }

    final local = {for (final c in _conversations) c.id: c};
    final merged = <Conversation>[];
    for (final incoming in remote) {
      final cached = local.remove(incoming.id);
      if (cached == null) {
        merged.add(incoming);
        continue;
      }
      final messages = mergeChatMessages(incoming.messages, cached.messages);
      merged.add(incoming.copyWith(
          offeredPhotoPaths:
              cached.offeredPhotoPaths.any((v) => !isCloudPhotoPath(v))
                  ? cached.offeredPhotoPaths
                  : incoming.offeredPhotoPaths,
          messages: messages,
          lastMessage:
              messages.isEmpty ? incoming.lastMessage : messages.last.text,
          isCompleted: incoming.isCompleted ||
              (cached.isCompleted && cached.sellerConfirmedCompletion),
          sellerConfirmedCompletion: incoming.sellerConfirmedCompletion ||
              cached.sellerConfirmedCompletion,
          completionRequestedByBuyer: incoming.completionRequestedByBuyer,
          buyerRating: incoming.buyerRating ?? cached.buyerRating,
          sellerRating: incoming.sellerRating ?? cached.sellerRating,
          buyerReviewNote: incoming.buyerReviewNote ?? cached.buyerReviewNote,
          sellerReviewNote:
              incoming.sellerReviewNote ?? cached.sellerReviewNote));
    }
    merged.addAll(local.values.where((c) =>
        c.isMember(currentUserId) &&
        c.messages.any((m) =>
            m.senderUserId == currentUserId &&
            m.delivery != MessageDelivery.synced)));
    replaceConversations(merged);
  }

  void _markMessages(
      String conversationId, Set<String> ids, MessageDelivery status) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index < 0) return;
    final c = _conversations[index];
    _conversations[index] = c.copyWith(
        messages: c.messages.map((m) {
      if (m.senderUserId != currentUserId ||
          !ids.contains(m.id) ||
          (m.delivery == MessageDelivery.synced &&
              status != MessageDelivery.synced)) {
        return m;
      }
      return m.copyWith(delivery: status);
    }).toList());
    notifyListeners();
  }

  Future<bool> syncConversation(String conversationId,
      {Future<void> Function(Conversation)? save}) async {
    final uid = currentUserId;
    final c = _conversations
        .where((c) => c.id == conversationId && c.isMember(uid))
        .firstOrNull;
    if (c == null || !isSignedIn) return false;
    final ids = c.messages
        .where((m) =>
            m.senderUserId == uid &&
            m.id != null &&
            m.delivery != MessageDelivery.synced)
        .map((m) => m.id!)
        .toSet();
    if (save == null) {
      _markMessages(conversationId, ids, MessageDelivery.local);
      return false;
    }
    _markMessages(conversationId, ids, MessageDelivery.pending);
    try {
      await save(c);
      if (currentUserId != uid) return false;
      _markMessages(conversationId, ids, MessageDelivery.synced);
      return true;
    } catch (_) {
      if (currentUserId == uid) {
        _markMessages(conversationId, ids, MessageDelivery.failed);
      }
      return false;
    }
  }

  void replaceReports(List<ItemReport> reports) {
    _reports
      ..clear()
      ..addAll(reports);
    notifyListeners();
  }

  void replaceBlockedUsers(Iterable<String> userIds) {
    _blockedUserIds
      ..clear()
      ..addAll(userIds);
    notifyListeners();
  }

  void replaceFollowedUsers(Iterable<String> userIds) {
    _followedUserIds
      ..clear()
      ..addAll(userIds);
    notifyListeners();
    for (final e in pendingWrites.entries.entries
        .where((e) => e.key.startsWith('follow:'))) {
      final uid = e.key.substring(7);
      if (e.value.value == true) {
        _followedUserIds.add(uid);
      } else {
        _followedUserIds.remove(uid);
      }
    }
  }

  void setLanguage(String language) {
    _language = language;
    notifyListeners();
  }

  void setChildAgeRange(String ageRange) {
    if (!kAgeRanges.contains(ageRange)) return;
    _childAgeRange = ageRange;
    _accountProfile = _accountProfile?.copyWith(childAgeRange: ageRange);
    notifyListeners();
  }

  void signInWithProfile(AccountProfile profile) {
    if (_accountProfile?.userId != profile.userId) signOut();
    _isSignedIn = true;
    _accountProfile = profile;
    _childAgeRange = profile.childAgeRange;
    _profileName = profile.name;
    notifyListeners();
  }

  void restoreAccount(AccountProfile profile) {
    _isSignedIn = true;
    _accountProfile = profile;
    _childAgeRange = profile.childAgeRange;
    _profileName = profile.name;
    notifyListeners();
  }

  void updateAccountPhoto({required String localPath, String? cloudUrl}) {
    final account = _accountProfile;
    if (account == null) return;
    _accountProfile = account.copyWith(
      avatarPath: localPath,
      avatarUrl: cloudUrl,
    );
    notifyListeners();
  }

  void updateProfileName(String name) {
    final trimmed = name.trim();
    if (_accountProfile == null || trimmed.isEmpty || trimmed.length > 40) {
      return;
    }
    _accountProfile = _accountProfile!.copyWith(name: trimmed);
    _profileName = trimmed;
    notifyListeners();
  }

  void updateFamilySurvey(Map<String, String> survey) {
    final account = _accountProfile;
    if (account == null) return;
    _accountProfile = account.copyWith(familySurvey: survey);
    notifyListeners();
  }

  void signOut() {
    final pendingIds = pendingListings.keys.toSet();
    _items.removeWhere((v) => pendingIds.contains(v.id));
    _isSignedIn = false;
    _accountProfile = null;
    _followedUserIds.clear();
    savedItems.clear();
    pendingWrites.clear();
    _childAgeRange = '';
    freeBoostListingId = null;
    publicReputation = null;
    _followerCount = null;
    notices.clear();
    readNoticeIds.clear();
    _reports.clear();
    _blockedUserIds.clear();
    _conversations.clear();
    pendingListings.clear();
    listingSyncErrors.clear();
    replaceItems(_items.toList());
    _isAdmin = false;
    isOwnerAdmin = false;
    boostCredits = 0;
    _profileName = '訪客爸媽';
    notifyListeners();
  }

  void mergePrivateProfile(Map<String, dynamic> remote) {
    final current = _accountProfile;
    if (current == null) return;
    final data = {...remote};
    for (final e in pendingWrites.entries.entries
        .where((e) => e.key.startsWith('profile:'))) {
      data[e.key.substring(8)] = e.value.value;
    }
    final survey = data['familySurvey'];
    _accountProfile = current.copyWith(
        name: data['name'] as String?,
        avatarUrl: data['avatarUrl'] as String?,
        childAgeRange: data['childAgeRange'] as String?,
        recentSearches: data.containsKey('recentSearches')
            ? decodeSavedSearches(data['recentSearches']).take(10).toList()
            : null,
        notificationPreferences: data.containsKey('notificationPreferences')
            ? decodeNotificationPreferences(data['notificationPreferences'])
            : null,
        searchAlertsSince: noticeDate(data['searchAlertsSince']),
        savedSearches: data.containsKey('savedSearches')
            ? decodeSavedSearches(data['savedSearches'])
            : null,
        email: data['email'] as String?,
        phoneNumber: data['phoneNumber'] as String?,
        lastSeenAt: data['lastSeenAt'] is Timestamp
            ? (data['lastSeenAt'] as Timestamp).toDate()
            : null,
        familySurvey: survey is Map
            ? survey
                .map((key, value) => MapEntry(key.toString(), value.toString()))
            : null);
    _profileName = _accountProfile!.name;
    _childAgeRange = _accountProfile!.childAgeRange;
    notifyListeners();
  }

  void setAdmin(bool isAdmin) {
    _isAdmin = isAdmin;
    notifyListeners();
  }

  void showAllItems() {
    _swapOnly = false;
    notifyListeners();
  }

  void showSwapItemsOnly() {
    _swapOnly = true;
    notifyListeners();
  }

  BabyItem addListing(DraftListing draft) {
    final boosted = draft.isBoosted && canUseFreeBoost;
    final item = BabyItem(
      id: 'listing-${DateTime.now().microsecondsSinceEpoch}',
      publishedAt: DateTime.now().toUtc(),
      title: draft.title.isEmpty ? '未命名 BB 物品' : draft.title,
      ageRange: draft.ageRange,
      condition: draft.condition,
      station: draft.handover == '面交' ? '${draft.station}站' : draft.handover,
      tradeType: draft.tradeType,
      price: draft.price,
      swapWish: draft.swapWish,
      category: draft.category,
      trustLine: _trustLineFor(draft, boosted),
      sampleColor: AppColors.softBlue,
      sampleIcon: Icons.toys,
      ownerUserId: currentUserId,
      ownerName: profileName,
      meetingStations:
          draft.handover == '面交' ? draft.meetingStations : const [],
      cleanliness: draft.cleanliness,
      description:
          draft.description.isEmpty ? '功能正常，可以繼續使用。' : draft.description,
      photoPaths: draft.photoPaths,
      isBoosted: boosted,
    );
    _items.insert(0, item);
    if (boosted) {
      if (freeBoostListingId == null) {
        freeBoostListingId = item.id;
      } else {
        boostCredits = max(0, boostCredits - 1);
      }
    }
    queueListing(item);
    notifyListeners();
    return item;
  }

  BabyItem? updateListingFromDraft(String id, DraftListing draft) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return null;
    final old = _items[index];
    final boosted = draft.isBoosted && (old.isBoosted || canUseFreeBoost);
    if (boosted && !old.isBoosted) {
      if (freeBoostListingId == null) {
        freeBoostListingId = old.id;
      } else {
        boostCredits = max(0, boostCredits - 1);
      }
    }
    final item = BabyItem(
      id: old.id,
      publishedAt: old.publishedAt,
      title: draft.title.isEmpty ? old.title : draft.title,
      ageRange: draft.ageRange,
      condition: draft.condition,
      station: draft.handover == '面交' ? '${draft.station}站' : draft.handover,
      tradeType: draft.tradeType,
      price: draft.tradeType == TradeType.sale ? draft.price : null,
      swapWish: draft.tradeType == TradeType.swap ? draft.swapWish : null,
      trustLine: _trustLineFor(draft, boosted),
      sampleColor: old.sampleColor,
      sampleIcon: old.sampleIcon,
      ownerUserId: old.ownerUserId,
      ownerName: profileName,
      meetingStations:
          draft.handover == '面交' ? draft.meetingStations : const [],
      category: draft.category,
      isFavorite: old.isFavorite,
      listingStatus: old.listingStatus,
      cleanliness: draft.cleanliness,
      description:
          draft.description.isEmpty ? old.description : draft.description,
      photoPaths: draft.photoPaths,
      isReviewed: old.isReviewed,
      reviewRating: old.reviewRating,
      reviewNote: old.reviewNote,
      receivedReviewRating: old.receivedReviewRating,
      receivedReviewNote: old.receivedReviewNote,
      isBoosted: boosted,
    );
    _items[index] = item;
    queueListing(item);
    notifyListeners();
    return item;
  }

  String _trustLineFor(DraftListing draft, bool boosted) {
    final prefix = boosted ? '置頂 · ' : '';
    if (draft.tradeType == TradeType.swap) {
      return '$prefix${draft.swapWish?.isNotEmpty == true ? '想換${draft.swapWish}' : '接受交換提議'}';
    }
    return '$prefix剛剛刊登 · ${draft.cleanliness}';
  }

  bool get canUseFreeBoost =>
      (boostCredits > 0 ||
          (freeBoostListingId == null &&
              !_items.any((item) =>
                  item.ownerUserId == currentUserId && item.isBoosted))) &&
      !_items.any((item) =>
          item.ownerUserId == currentUserId &&
          item.isBoosted &&
          ![ListingStatus.completed, ListingStatus.deleted]
              .contains(item.listingStatus));
  void toggleFavorite(String id) {
    if (!isSignedIn || findItem(id) == null) return;
    savedItems.toggle(id);
    replaceItems(_items.toList());
  }

  void mergeFavoriteIds(Iterable<String> ids) {
    savedItems.merge(ids);
    replaceItems(_items.toList());
  }

  void queueListing(BabyItem item) {
    if (item.ownerUserId != currentUserId || !isSignedIn) return;
    pendingListings[item.id] = item;
    listingSyncErrors.remove(item.id);
  }

  Future<bool> syncListing(
      String id, Future<BabyItem> Function(BabyItem) save) async {
    final uid = currentUserId, item = pendingListings[id];
    if (item == null || !isSignedIn || item.ownerUserId != uid) return false;
    try {
      final saved = await save(item);
      if (currentUserId != uid) return false;
      if (identical(pendingListings[id], item)) {
        pendingListings.remove(id);
        listingSyncErrors.remove(id);
        replaceItems([saved, ..._items.where((v) => v.id != id)]);
      }
      return true;
    } catch (error) {
      if (currentUserId == uid && identical(pendingListings[id], item)) {
        listingSyncErrors[id] =
            error is FirebaseException ? error.code : 'retry';
        notifyListeners();
      }
      return false;
    }
  }

  void updateListingStatus(String id, ListingStatus status) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(listingStatus: status);
    queueListing(_items[index]);
    notifyListeners();
  }

  void deleteListing(String id) {
    updateListingStatus(id, ListingStatus.deleted);
  }

  void markReviewed(String id, {int rating = 5, String? note}) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(
      isReviewed: true,
      reviewRating: rating.clamp(1, 5),
      reviewNote: note,
    );
    notifyListeners();
  }

  void markReceivedReview(String id, {int rating = 5, String? note}) {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _items[index] = _items[index].copyWith(
      receivedReviewRating: rating.clamp(1, 5),
      receivedReviewNote: note,
    );
    notifyListeners();
  }

  Conversation addSwapOffer({
    required BabyItem item,
    required String offeredItem,
    required String message,
    List<String> photoPaths = const [],
  }) {
    if (!isSignedIn ||
        item.ownerUserId == currentUserId ||
        item.listingStatus != ListingStatus.active ||
        offeredItem.trim().isEmpty ||
        offeredItem.length > 80 ||
        message.length > 2000 ||
        photoPaths.length > 5) {
      throw ArgumentError("Invalid swap offer");
    }
    final conversation = Conversation(
      id: 'swap-${DateTime.now().microsecondsSinceEpoch}',
      parentName: '賣家',
      buyerName: profileName,
      sellerName: userNameFor(item.ownerUserId),
      item: item,
      buyerUserId: currentUserId,
      sellerUserId: item.ownerUserId,
      offeredItem:
          offeredItem.isEmpty ? AppText(_language).value('交換物品') : offeredItem,
      lastMessage: message.isEmpty
          ? AppText(_language)(
              '我想提出交換。', 'I would like to propose a swap.', '我想提出交换。')
          : message,
      tag: '交換',
      isSwapOffer: true,
      offeredPhotoPaths: List.of(photoPaths),
      messages: [
        ChatMessage(
          id: newChatMessageId(currentUserId),
          senderUserId: currentUserId,
          text: message.isEmpty
              ? AppText(_language)(
                  '我想提出交換。', 'I would like to propose a swap.', '我想提出交换。')
              : message,
          sentAt: DateTime.now(),
          delivery: MessageDelivery.local,
        ),
      ],
    );
    _conversations.insert(0, conversation);
    notifyListeners();
    return conversation;
  }

  bool decideSwap(String id, SwapStatus decision) {
    final index = _conversations.indexWhere((v) => v.id == id);
    if (index < 0 || !isSignedIn) return false;
    final c = _conversations[index];
    final allowed = c.isSwapOffer &&
        !c.isCompleted &&
        c.swapStatus == SwapStatus.pending &&
        ((currentUserId == c.sellerUserId &&
                const [SwapStatus.accepted, SwapStatus.declined]
                    .contains(decision)) ||
            (currentUserId == c.buyerUserId &&
                decision == SwapStatus.cancelled));
    if (!allowed) return false;
    _conversations[index] = c.copyWith(swapStatus: decision);
    notifyListeners();
    return true;
  }

  Conversation addContactConversation(BabyItem item) {
    final existing = _conversations.where((conversation) =>
        conversation.item.id == item.id &&
        conversation.tag == '購買' &&
        conversation.buyerUserId == currentUserId &&
        conversation.sellerUserId == item.ownerUserId);
    if (existing.isNotEmpty) return existing.first;
    final conversation = Conversation(
      id: 'contact-${DateTime.now().microsecondsSinceEpoch}',
      parentName: '賣家',
      buyerName: profileName,
      sellerName: userNameFor(item.ownerUserId),
      item: item,
      buyerUserId: currentUserId,
      sellerUserId: item.ownerUserId,
      lastMessage: AppText(_language)('你好，請問呢件物品仲有嗎？',
          'Hi, is this item still available?', '你好，请问这件物品还在吗？'),
      tag: '購買',
      messages: [
        ChatMessage(
          id: newChatMessageId(currentUserId),
          senderUserId: currentUserId,
          text: AppText(_language)('你好，請問呢件物品仲有嗎？',
              'Hi, is this item still available?', '你好，请问这件物品还在吗？'),
          sentAt: DateTime.now(),
          delivery: MessageDelivery.local,
        ),
      ],
    );
    _conversations.insert(0, conversation);
    notifyListeners();
    return conversation;
  }

  void addChatMessage(String conversationId, String message) {
    final index = _conversations
        .indexWhere((conversation) => conversation.id == conversationId);
    if (index == -1) return;
    final conversation = _conversations[index];
    if (!conversation.isMember(currentUserId) ||
        message.trim().isEmpty ||
        message.length > 2000) {
      return;
    }
    final chatMessage = ChatMessage(
      id: newChatMessageId(currentUserId),
      senderUserId: currentUserId,
      text: message,
      sentAt: DateTime.now(),
      delivery: MessageDelivery.local,
    );
    _conversations[index] = conversation.copyWith(
      lastMessage: message,
      messages: [...conversation.messages, chatMessage],
    );
    notifyListeners();
  }

  void addChatPhotos(String conversationId, List<String> paths) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index < 0 || paths.isEmpty || paths.length > 5) return;
    final c = _conversations[index];
    if (!c.isMember(currentUserId)) return;
    final text = AppText(language)('相片', 'Photo', '照片');
    final message = ChatMessage(
        id: newChatMessageId(currentUserId),
        senderUserId: currentUserId,
        text: text,
        photoPaths: List.of(paths),
        sentAt: DateTime.now(),
        delivery: MessageDelivery.local);
    _conversations[index] =
        c.copyWith(lastMessage: text, messages: [...c.messages, message]);
    notifyListeners();
  }

  void applyTradeUpdate(Conversation updated) {
    final index = _conversations.indexWhere((c) => c.id == updated.id);
    if (index < 0) return;
    final local = _conversations[index];
    _conversations[index] = updated.copyWith(
        messages: mergeChatMessages(updated.messages, local.messages));
    if (updated.isCompleted) {
      final i = _items.indexWhere((item) => item.id == updated.item.id);
      if (i >= 0) {
        _items[i] = _items[i].copyWith(listingStatus: ListingStatus.completed);
      }
      final pending = pendingListings[updated.item.id];
      if (pending != null) {
        pendingListings[updated.item.id] =
            pending.copyWith(listingStatus: ListingStatus.completed);
      }
    }
    notifyListeners();
  }

  void completeConversation(String conversationId) {
    final index = _conversations
        .indexWhere((conversation) => conversation.id == conversationId);
    if (index == -1) return;
    final conversation = _conversations[index];
    if (!conversation.isMember(currentUserId) ||
        conversation.isCompleted ||
        conversation.isDirectChat ||
        (conversation.priceOffer != null &&
            conversation.priceOffer!.status != PriceOfferStatus.accepted) ||
        (conversation.isSwapOffer &&
            conversation.swapStatus != SwapStatus.accepted)) {
      return;
    }
    if (conversation.item.ownerUserId == currentUserId) {
      updateListingStatus(conversation.item.id, ListingStatus.completed);
    }
    final message = conversation.isSwapOffer ? '交換已完成' : '交易已完成';
    final chatMessage = ChatMessage(
      id: newChatMessageId(currentUserId),
      senderUserId: currentUserId,
      text: message,
      sentAt: DateTime.now(),
    );
    _conversations[index] = conversation.copyWith(
      isCompleted: true,
      lastMessage: message,
      messages: [...conversation.messages, chatMessage],
    );
    if (noticeAllowed('review')) {
      addNotice(AppNotice(
          id: 'review:$conversationId',
          kind: 'review',
          text: conversation.item.title,
          targetId: conversationId,
          createdAt: DateTime.now(),
          source: {'conversationId': conversationId}));
    }
    notifyListeners();
  }

  bool reviewConversation(String conversationId, ReviewResult review) {
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1 || !isSignedIn) return false;
    final conversation = _conversations[index];
    if (!conversation.isCompleted ||
        conversation.isDirectChat ||
        !conversation.isMember(currentUserId) ||
        conversation.buyerUserId == conversation.sellerUserId ||
        conversation.hasReviewFrom(currentUserId) ||
        review.rating < 0 ||
        review.rating > 5 ||
        review.note.length > 1000) {
      return false;
    }
    readNoticeIds.add('review:$conversationId');
    _conversations[index] = currentUserId == conversation.buyerUserId
        ? conversation.copyWith(
            buyerRating: review.rating, buyerReviewNote: review.note)
        : conversation.copyWith(
            sellerRating: review.rating, sellerReviewNote: review.note);
    notifyListeners();
    return true;
  }

  ItemReport reportItem(BabyItem item, String reason) {
    final report = ItemReport(
      id: 'report-${DateTime.now().microsecondsSinceEpoch}',
      itemId: item.id,
      reporterUserId: currentUserId,
      reason: reason,
      createdAt: DateTime.now(),
    );
    _reports.insert(0, report);
    pendingWrites.put('report:${report.id}', report.toJson());
    notifyListeners();
    return report;
  }

  void blockUser(String userId) {
    _blockedUserIds.add(userId);
    notifyListeners();
  }

  void unblockUser(String userId) {
    _blockedUserIds.remove(userId);
    notifyListeners();
  }
}

class AppShell extends StatefulWidget {
  const AppShell({this.initialState, this.confirmTrade, super.key});
  final Future<Conversation> Function(Conversation)? confirmTrade;
  final AppState? initialState;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  static const _itemsStorageKey = '1212_items_v1';
  static const _conversationsStorageKey = '1212_conversations_v1';
  static const _blockedUsersStorageKey = '1212_blocked_users_v1';
  static const _followedUsersStorageKey = '1212_followed_users_v1';
  static const _languageStorageKey = '1212_language_v1';
  static const _signedInStorageKey = '1212_signed_in_v1';
  static const _accountStorageKey = '1212_account_v1';

  int _index = 0;
  int _publishDraftGeneration = 0;
  bool _largePhotos = true;
  List<BabyItem> _legacyItems = [];
  late final AppState _appState = widget.initialState ?? AppState();
  final Set<String> _familySurveyPromptedFor = {};
  FirebaseBackend? _backend;
  StreamSubscription<List<BabyItem>>? _itemsSubscription;
  StreamSubscription<List<Conversation>>? _conversationsSubscription;
  StreamSubscription<List<String>>? _followedUsersSubscription;
  StreamSubscription<List<String>>? _favoritesSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _boostSubscription;
  StreamSubscription<UserReputation>? _reputationSubscription;
  StreamSubscription<SocialCounts>? _socialSubscription;
  Timer? _syncTimer;
  Timer? _activityTimer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _adminRoleSubscription;
  bool _savingListings = false;
  bool _savingFavorites = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _moderationSubscription;
  Timer? _cloudRetryTimer;
  PushNotifications? _pushNotifications;
  List<AccountProfile> _adminAccounts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _appState.onNoticesChanged = _notificationsChanged;
    _initializeState();
  }

  final Map<String, bool> _noticeAcknowledged = {};
  StreamSubscription<List<AppNotice>>? _notificationsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _circleMembershipsSubscription;
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _circlePreferences = {};
  final Map<String, StreamSubscription<List<CircleMessage>>> _circleNotices =
      {};
  List<BabyItem> _confirmedCatalog = [];
  bool _noticeSyncScheduled = false;
  int _notificationLimit = 100;
  bool _hasMoreNotifications = false;

  void _stopNotificationListeners() {
    _notificationsSubscription?.cancel();
    _circleMembershipsSubscription?.cancel();
    for (final subscription in _circlePreferences.values) {
      subscription.cancel();
    }
    for (final subscription in _circleNotices.values) {
      subscription.cancel();
    }
    _circlePreferences.clear();
    _circleNotices.clear();
    _noticeAcknowledged.clear();
  }

  void _notificationsChanged() {
    if (_noticeSyncScheduled) return;
    _noticeSyncScheduled = true;
    scheduleMicrotask(() {
      _noticeSyncScheduled = false;
      if (!mounted || !_appState.isSignedIn) return;
      for (final n in _appState.notices.values) {
        if (n.source.isEmpty) {
          continue; // Legacy local notices need a verified source before upload.
        }
        final read = _appState.readNoticeIds.contains(n.id),
            ack = _noticeAcknowledged[n.id] ??
                (n.persisted ? n.readAt != null : null);
        if (ack == read) continue;
        final value = {...n.toJson(), 'read': read},
            key = 'notification:${n.id}';
        if (jsonEncode(_appState.pendingWrites.entries[key]?.value) !=
            jsonEncode(value)) {
          _appState.pendingWrites.put(key, value);
        }
      }
      _cachePrivateState();
      _flushAccountWrites();
      setState(() {});
    });
  }

  void _listenNotifications(FirebaseBackend backend, String uid) {
    _stopNotificationListeners();
    _notificationsSubscription = backend
        .watchNotifications(uid, limit: _notificationLimit)
        .listen((notices) {
      if (!mounted || _appState.currentUserId != uid) return;
      _hasMoreNotifications = notices.length >= _notificationLimit;
      for (final n in notices) {
        if (n.persisted) _noticeAcknowledged[n.id] = n.readAt != null;
      }
      _appState.mergeCloudNotices(notices);
      _notificationsChanged();
    }, onError: (_) => _retryCloudListeners());
    _circleMembershipsSubscription = FirebaseFirestore.instance
        .collection('accounts/$uid/circleMemberships')
        .snapshots()
        .listen((snapshot) {
      if (!mounted || _appState.currentUserId != uid) return;
      final ids = snapshot.docs.map((d) => d.id).toSet();
      for (final id in _circlePreferences.keys
          .toList()
          .where((id) => !ids.contains(id))) {
        _circlePreferences.remove(id)?.cancel();
        _circleNotices.remove(id)?.cancel();
      }
      for (final id in ids.where((id) => !_circlePreferences.containsKey(id))) {
        _circlePreferences[id] =
            backend.circleSubscription(id).snapshots().listen((preference) {
          _circleNotices.remove(id)?.cancel();
          if (!mounted ||
              _appState.currentUserId != uid ||
              preference.data()?['enabled'] != true ||
              !_appState.noticeAllowed('circle')) {
            return;
          }
          final since = noticeDate(preference.data()?['updatedAt']);
          if (since == null) return;
          _circleNotices[id] =
              backend.watchCircleMessages(id, onServerSnapshot: (messages) {
            if (mounted && _appState.currentUserId == uid) {
              _appState.discoverCircleNotices(id, messages, since);
            }
          }).listen((_) {}, onError: (_) => _retryCloudListeners());
        }, onError: (_) => _retryCloudListeners());
      }
    }, onError: (_) => _retryCloudListeners());
    _notificationsChanged();
  }

  void _recordRecentSearch(SavedSearch search) {
    if (!_appState.isSignedIn) return;
    final previous =
        _appState.accountProfile?.recentSearches ?? const <SavedSearch>[];
    final recent = [
      search,
      ...previous.where((s) => searchSignature(s) != searchSignature(search))
    ].take(10).toList();
    _saveAuth(changedFields: {
      'recentSearches': recent.map((s) => s.toJson()).toList()
    });
  }

  void _changeNotificationPreference(String key, bool value) {
    final prefs = {
      ..._appState.accountProfile?.notificationPreferences ?? <String, bool>{},
      key: value
    };
    final patch = <String, dynamic>{'notificationPreferences': prefs};
    if (key == 'search_matches' && value) {
      patch['searchAlertsSince'] = DateTime.now().toUtc().toIso8601String();
    }
    _saveAuth(changedFields: patch);
    if (key == 'push') _registerPush();
    if (key == 'group_messages' && _backend?.enabled == true) {
      _listenNotifications(_backend!, _appState.currentUserId);
    }
  }

  void _markAllNotificationsRead() {
    final dates = _appState.notices.values
        .where((n) => n.persisted)
        .map((n) => n.createdAt)
        .toList()
      ..sort();
    if (dates.isNotEmpty) {
      _appState.pendingWrites
          .put('notifications:readAll', dates.last.toIso8601String());
    }
    _appState.readAllNotices();
  }

  void _openNotifications() {
    if (!_requireSignIn()) return;
    _push(
        context,
        NotificationsPage(
            language: _appState.language,
            appState: _appState,
            onChanged: _notificationsChanged,
            onMarkAllRead: _markAllNotificationsRead,
            onLoadMore: () {
              if (_backend?.enabled == true) {
                _notificationLimit += 100;
                _listenNotifications(_backend!, _appState.currentUserId);
              }
            },
            hasMore: () => _hasMoreNotifications,
            onPreferenceChanged: _changeNotificationPreference,
            onOpenConversationNotice: _openConversationNotice,
            onOpenNotificationSettings: _openNotificationSettings,
            onOpenConversation: (c) {
              Navigator.pop(context);
              _openChat(c);
            },
            onOpenListings: () {
              Navigator.pop(context);
              _openMyListings();
            },
            onOpenItem: (id) {
              final item = _appState.findItem(id);
              if (item == null) {
                _showSnack(AppText(_appState.language)(
                    '物品已移除或暫未載入，請稍後再試。',
                    'Item removed or not loaded yet. Please try again later.',
                    '物品已移除或暂未加载，请稍后再试。'));
                return;
              }
              Navigator.pop(context);
              _openItem(item);
            },
            onOpenCircle: (id) {
              Navigator.pop(context);
              _push(
                  context,
                  ParentCirclesPage(
                      onReadCircle: _appState.readCircleNotices,
                      onOpenMember: _openCircleMember,
                      language: _appState.language,
                      backend: _backend,
                      items: _appState.availableItems,
                      onOpenItem: _openItem,
                      initialCircleId: id));
            }));
  }

  Future<void> _initializeState() async {
    await _retryDeletedAccountCleanup();
    await _loadSavedState();
    if (_appState.isSignedIn) await _loadAccountCache();
    if (mounted) await _connectFirebase();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _backend?.enabled == true) {
      _startCloudListeners(_backend!);
      _saveConversations();
      _registerPush();
      _flushListings();
      _saveFavorites();
      _flushAccountWrites();
    }
  }

  @override
  void dispose() {
    _appState.onNoticesChanged = null;
    _stopNotificationListeners();
    _itemsSubscription?.cancel();
    _conversationsSubscription?.cancel();
    _followedUsersSubscription?.cancel();
    _favoritesSubscription?.cancel();
    _activityTimer?.cancel();
    _adminRoleSubscription?.cancel();
    _boostSubscription?.cancel();
    _reputationSubscription?.cancel();
    _socialSubscription?.cancel();
    _moderationSubscription?.cancel();
    _cloudRetryTimer?.cancel();
    _syncTimer?.cancel();
    _activityTimer?.cancel();
    _adminRoleSubscription?.cancel();
    _pushNotifications?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _connectFirebase() async {
    final backend = await FirebaseBackend.connect();
    if (!mounted) return;
    setState(() => _backend = backend);
    if (backend.enabled) {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final cached = _decodeAccount(prefs.getString(_accountStorageKey));
      final cleanup =
          prefs.getString(user == null ? '' : accountCleanupKey(user.uid));
      if (cleanup != null && user != null) {
        try {
          if ((jsonDecode(cleanup) as Map)['uid'] == user.uid) {
            _appState.signOut();
            try {
              await FirebaseAuth.instance.signOut();
            } catch (_) {}
            return;
          }
        } catch (_) {}
      }
      if (user != null && !user.isAnonymous) {
        _appState.signInWithProfile(cached?.userId == user.uid
            ? cached!
            : AccountProfile(
                userId: user.uid,
                name: user.displayName ?? '用戶',
                signInMethod:
                    user.providerData.firstOrNull?.providerId ?? 'Firebase',
                lastActiveAt: DateTime.now()));
        await _loadAccountCache();
      } else {
        _appState.signOut();
      }
    }
    await _refreshAdminStatus();
    await _loadCloudState(backend);
    _startCloudListeners(backend);
    if (backend.enabled && _appState.isSignedIn) _saveConversations();
    if (backend.enabled) {
      _pushNotifications = PushNotifications(
        onOpen: _openPushConversation,
        onForeground: (data) {
          if (!mounted ||
              !_appState.isSignedIn ||
              data['recipientUserId'] != _appState.currentUserId) {
            return;
          }
          final t = AppText(_appState.language);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(t('你收到一則新訊息。', 'You have a new message.', '你收到一条新消息。')),
            action: SnackBarAction(
                label: t('查看', 'View', '查看'),
                onPressed: () => _openPushConversation(data)),
          ));
        },
      );
      try {
        await _pushNotifications!.initialize();
        await _registerPush();
      } catch (_) {
        // Messaging availability must not prevent browsing or signing in.
      }
    }
  }

  Future<void> _recordActivity() async {
    try {
      await _backend?.recordActivity(_appState.accountProfile);
    } catch (_) {/* Retry on resume; never invent an online status. */}
  }

  Future<void> _registerPush() async {
    final push = _pushNotifications;
    if (!_appState.isSignedIn || push == null) return;
    try {
      if (_appState.accountProfile?.notificationPreferences['push'] == false) {
        await push.unregister();
      } else {
        await push.register(_appState.language);
      }
    } catch (_) {
      // Retry registration when the app next resumes.
    } finally {
      try {
        final permission = await push.permissionStatus();
        if (mounted) _appState.updatePushPermission(permission);
      } catch (_) {
        if (mounted) _appState.updatePushPermission(null);
      }
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      const channel = MethodChannel('app_1212/notifications');
      if (await channel.invokeMethod<bool>('openSettings') == true) return;
    } on PlatformException {
      // The manual instructions below also work when Settings cannot open.
    } on MissingPluginException {
      // This platform has no native settings handler.
    }
    _showSnack(AppText(_appState.language)(
        '請喺手機設定入面搵 1212，再開啟通知。',
        'Go to your phone settings, find 1212, and enable notifications.',
        '请在手机设置中找到 1212，再开启通知。'));
  }

  Future<Conversation?> _loadNotificationConversation(
      String id, String uid) async {
    if (id.isEmpty || id.contains('/')) return null;
    final doc = await FirebaseFirestore.instance
        .collection(conversationCollection(id))
        .doc(id)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
    final data = doc.data();
    if (data == null) return null;
    final conversation = Conversation.fromJson(data);
    return conversation.id == id && conversation.isMember(uid)
        ? conversation
        : null;
  }

  final Set<String> _openingConversationNotices = {};

  Future<void> _openConversationNotice(
      BuildContext page, AppNotice notice) async {
    final uid = _appState.currentUserId;
    if (!_appState.isSignedIn || !_openingConversationNotices.add(notice.id))
      return;
    final t = AppText(_appState.language);
    bool canOpen() =>
        mounted &&
        page.mounted &&
        ModalRoute.of(page)?.isCurrent == true &&
        _appState.isSignedIn &&
        _appState.currentUserId == uid;
    void unavailable() {
      if (canOpen())
        _showSnack(t(
            '呢個對話已被移除，或者你冇權限開啟。',
            'This conversation was removed or you no longer have access.',
            '此对话已移除，或你已无权访问。'));
    }

    try {
      final cached = _appState.conversations
          .where((c) => c.id == notice.targetId && c.isMember(uid))
          .firstOrNull;
      final conversation =
          cached ?? await _loadNotificationConversation(notice.targetId, uid);
      if (!canOpen()) return;
      if (conversation == null) {
        unavailable();
        return;
      }
      if (cached == null) {
        _appState.replaceConversations([
          conversation,
          ..._appState.conversations.where((c) => c.id != conversation.id)
        ]);
      }
      _appState.readNotice(notice.id);
      _notificationsChanged();
      Navigator.of(page).pop();
      _openChat(conversation);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied' || error.code == 'not-found') {
        unavailable();
      } else if (canOpen()) {
        _showSnack(t(
            '未能載入對話，請檢查連線後再撳通知。',
            'Could not load the conversation. Check your connection and tap again.',
            '无法加载对话，请检查连接后再次点击通知。'));
      }
    } on TimeoutException {
      if (canOpen())
        _showSnack(t(
            '載入對話逾時，請再撳通知重試。',
            'Loading the conversation timed out. Tap the notification again.',
            '加载对话超时，请再次点击通知。'));
    } catch (_) {
      if (canOpen())
        _showSnack(t(
            '未能開啟對話，請稍後再試。',
            'Could not open the conversation. Please try again.',
            '无法打开对话，请稍后再试。'));
    } finally {
      _openingConversationNotices.remove(notice.id);
    }
  }

  Future<void> _openPushConversation(Map<String, dynamic> data) async {
    if (!mounted || !_appState.isSignedIn) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || data['recipientUserId'] != uid) return;
    if (data['type'] != 'chat' && data['notificationId'] is String) {
      _appState.readNotice(data['notificationId'] as String);
    }
    if (data['type'] == 'listing') {
      final id = data['listingId'];
      if (id is! String || id.isEmpty || id.contains('/')) return;
      try {
        final doc = await FirebaseFirestore.instance.doc('listings/$id').get();
        if (!mounted || _appState.currentUserId != uid) return;
        if (!doc.exists) {
          _showSnack(
              AppText(_appState.language)('物品已移除。', 'Item removed.', '物品已移除。'));
          return;
        }
        Navigator.of(context).popUntil((route) => route.isFirst);
        _openItem(BabyItem.fromJson({...doc.data()!, 'id': doc.id}));
      } catch (_) {
        if (mounted) _openNotifications();
      }
      return;
    }
    if (data['type'] == 'circle') {
      final id = data['circleId'];
      if (id is! String || id.isEmpty || id.contains('/')) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() => _index = 3);
      _push(
          context,
          ParentCirclesPage(
              onReadCircle: _appState.readCircleNotices,
              onOpenMember: _openCircleMember,
              language: _appState.language,
              backend: _backend,
              items: _appState.availableItems,
              onOpenItem: _openItem,
              initialCircleId: id));
      return;
    }
    if (data['type'] != 'chat') return;
    final id = data['conversationId'];
    if (id is! String || id.isEmpty || id.contains('/')) return;
    final t = AppText(_appState.language);
    bool sameAccount() =>
        mounted && _appState.isSignedIn && _appState.currentUserId == uid;
    final unavailable = t(
        '呢個對話已被移除，或者你冇權限開啟。',
        'This conversation was removed or you no longer have access.',
        '此对话已移除，或你已无权访问。');
    try {
      final conversation = await _loadNotificationConversation(id, uid);
      if (!sameAccount()) return;
      if (conversation == null) {
        _showSnack(unavailable);
        return;
      }
      final noticeId = data['notificationId'];
      if (noticeId is String) _appState.readNotice(noticeId);
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() {
        _index = 3;
        _appState.replaceConversations([
          conversation,
          ..._appState.conversations.where((item) => item.id != id),
        ]);
      });
      _openChat(conversation);
    } on FirebaseException catch (error) {
      if (!sameAccount()) return;
      if (error.code == 'permission-denied' || error.code == 'not-found') {
        _showSnack(unavailable);
      } else {
        _showSnack(t(
            '未能載入對話，請檢查連線後重試。',
            'Could not load the conversation. Check your connection and try again.',
            '无法加载对话，请检查连接后重试。'));
      }
    } catch (_) {
      if (sameAccount()) {
        _showSnack(t(
            '未能開啟對話，請稍後再試。',
            'Could not open the conversation. Please try again.',
            '无法打开对话，请稍后再试。'));
      }
    }
  }

  Future<void> _refreshAdminStatus() async {
    final readingUser = _appState.currentUserId;
    final isAdmin = await _tryCloudLoad(
          _backend?.isCurrentUserAdmin() ?? Future<bool?>.value(false),
        ) ??
        false;
    if (!mounted) return;
    if (_appState.currentUserId != readingUser) return;
    final owner = isAdmin &&
        (await _tryCloudLoad(_backend!.isCurrentUserOwner()) ?? false);
    if (!mounted || _appState.currentUserId != readingUser) return;
    setState(() {
      _appState.setAdmin(isAdmin);
      _appState.isOwnerAdmin = owner;
      if (!isAdmin) _adminAccounts = [];
    });
  }

  void _startCloudListeners(FirebaseBackend backend) {
    if (!backend.enabled) return;
    _cloudRetryTimer?.cancel();
    _itemsSubscription?.cancel();
    _itemsSubscription = backend.watchItems(onServerSnapshot: (items) {
      if (!mounted) return;
      _confirmedCatalog = items;
      _appState.discoverListingNotices(items);
      _notificationsChanged();
    }).listen((items) {
      if (!mounted) return;
      setState(() => _appState.replaceItems(items));
      _cacheItemsOnly();
    }, onError: (_) {
      if (!mounted) return;
      _retryCloudListeners();
    });
    _conversationsSubscription?.cancel();
    final listeningUser = _appState.currentUserId;
    _conversationsSubscription =
        backend.watchConversations().listen((conversations) {
      if (!mounted || _appState.currentUserId != listeningUser) return;
      setState(() => _appState.mergeRemoteConversations(conversations));
      _cacheConversationsOnly();
      _cachePrivateState();
    }, onError: (_) {
      if (!mounted) return;
      _retryCloudListeners();
    });
    _followedUsersSubscription?.cancel();
    _favoritesSubscription?.cancel();
    _activityTimer?.cancel();
    _adminRoleSubscription?.cancel();
    _boostSubscription?.cancel();
    _reputationSubscription?.cancel();
    _socialSubscription?.cancel();
    _moderationSubscription?.cancel();
    _stopNotificationListeners();
    final account = _appState.accountProfile;
    if (_appState.isSignedIn && account != null) {
      final uid = account.userId;
      _listenNotifications(backend, uid);
      _recordActivity();
      _activityTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          _recordActivity();
        }
      });
      _adminRoleSubscription = FirebaseFirestore.instance
          .doc('adminUsers/$uid')
          .snapshots()
          .listen((_) => _refreshAdminStatus(), onError: (_) {});
      _socialSubscription = backend.watchSocialCounts(uid).listen((value) {
        if (!mounted || _appState.currentUserId != uid) return;
        setState(() => _appState.setFollowerCount(value.followers));
      }, onError: (_) {
        if (mounted && _appState.currentUserId == uid) {
          setState(() => _appState.setFollowerCount(null));
        }
      });
      _reputationSubscription = backend.watchReputation(uid).listen((value) {
        if (!mounted || _appState.currentUserId != uid) return;
        setState(() => _appState.setReputation(value));
      }, onError: (_) => _retryCloudListeners());
      _boostSubscription = FirebaseFirestore.instance
          .doc('accounts/$uid')
          .snapshots()
          .listen((doc) {
        if (!mounted || _appState.currentUserId != uid) return;
        final data = doc.data() ?? {};
        setState(() {
          _appState.boostCredits = (data['boostCredits'] as num? ?? 0).toInt();
          _appState.markFreeBoostUsed(data['freeBoostListingId'] as String?);
          _appState.mergePrivateProfile(data);
        });
        _cachePrivateState();
        _persistAuthCache();
        _appState.discoverListingNotices(_confirmedCatalog);
      }, onError: (_) => _retryCloudListeners());
      _favoritesSubscription = backend.watchFavorites(uid).listen((ids) {
        if (!mounted || _appState.currentUserId != uid) return;
        setState(() => _appState.mergeFavoriteIds(ids));
        _appState.discoverListingNotices(_confirmedCatalog);
        _cachePrivateState();
      }, onError: (_) => _retryCloudListeners());
      _flushListings();
      _saveFavorites();
      _flushAccountWrites();
      _moderationSubscription = FirebaseFirestore.instance
          .doc('userStatus/${account.userId}')
          .snapshots()
          .listen((doc) {
        if (!mounted || _appState.currentUserId != account.userId) return;
        if (doc.data()?['blocked'] == true) {
          _appState.blockUser(account.userId);
        } else {
          _appState.unblockUser(account.userId);
        }
      }, onError: (_) => _retryCloudListeners());
      _followedUsersSubscription =
          backend.watchFollowedUsers(account.userId).listen((ids) async {
        if (!mounted || _appState.currentUserId != account.userId) return;
        setState(() => _appState.replaceFollowedUsers(ids));
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList('${_followedUsersStorageKey}_$uid', ids);
      }, onError: (_) => _retryCloudListeners());
    }
  }

  void _retryCloudListeners() {
    if (!mounted || (_cloudRetryTimer?.isActive ?? false)) return;
    _cloudRetryTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && _backend?.enabled == true) {
        _startCloudListeners(_backend!);
      }
    });
  }

  Future<void> _loadCloudState(FirebaseBackend backend) async {
    if (!backend.enabled) return;
    final readingUser = _appState.currentUserId;
    final items = await _tryCloudLoad(backend.loadItems());
    final conversations = await _tryCloudLoad(backend.loadConversations());
    final reports = await _tryCloudLoad(backend.loadReports());
    final blockedUsers = await _tryCloudLoad(backend.loadBlockedUsers());
    final accounts =
        _appState.isAdmin ? await _tryCloudLoad(backend.loadAccounts()) : null;
    final currentUserId = _appState.accountProfile?.userId;
    final cloudName = currentUserId == null
        ? null
        : await _tryCloudLoad(backend.loadProfileName(currentUserId));
    final followedUsers = currentUserId == null
        ? null
        : await _tryCloudLoad(backend.loadFollowedUsers(currentUserId));
    if (!mounted) return;
    if (_appState.currentUserId != readingUser) return;
    if (items != null && _appState.isSignedIn) {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _appState.currentUserId != readingUser) return;
      final key = '1212_legacy_listings_recovered_$readingUser';
      if (prefs.getBool(key) != true) {
        for (final item
            in recoverLegacyListings(_legacyItems, items, readingUser)) {
          _appState.queueListing(item);
        }
        await _saveItems();
        if (!mounted || _appState.currentUserId != readingUser) return;
        await prefs.setBool(key, true);
      }
    }
    if (!mounted || _appState.currentUserId != readingUser) return;

    setState(() {
      _adminAccounts = accounts ?? [];
      if (cloudName != null) _appState.mergePrivateProfile({'name': cloudName});
      if (items != null) {
        _appState.replaceItems(items);
      }
      if (conversations != null) {
        _appState.mergeRemoteConversations(conversations);
      }
      if (reports != null) {
        _appState.replaceReports(reports);
      }
      if (blockedUsers != null) {
        _appState.replaceBlockedUsers(blockedUsers);
      }
      if (followedUsers != null) {
        _appState.replaceFollowedUsers(followedUsers);
      }
    });
  }

  Future<T?> _tryCloudLoad<T>(Future<T?> load) async {
    try {
      return await load;
    } catch (_) {
      // ponytail: cloud read failure keeps the local offline cache usable.
      return null;
    }
  }

  Future<void> _loadSavedState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_itemsStorageKey);
    if (raw != null && !prefs.containsKey('1212_legacy_items_backup_v1')) {
      await prefs.setString('1212_legacy_items_backup_v1', raw);
    }
    final language = prefs.getString(_languageStorageKey);
    final largePhotos = prefs.getBool('1212_large_photos_v1') ?? true;

    if (!mounted) return;
    setState(() {
      _largePhotos = largePhotos;
      final savedItems = _decodeList(raw, BabyItem.fromJson);
      if (savedItems != null) {
        _legacyItems = savedItems.where((v) => !isLegacyDemoItem(v)).toList();
        _appState.replaceItems(
            savedItems.where((v) => !isLegacyDemoItem(v)).toList());
      }
      if (language != null && kLanguages.contains(language)) {
        _appState.setLanguage(language);
      }

      // Authentication is restored only after Firebase confirms this account.
    });
  }

  AccountProfile? _decodeAccount(String? raw) {
    if (raw == null) return null;
    try {
      return AccountProfile.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return null;
    }
  }

  List<T>? _decodeList<T>(String? raw, T Function(Map<String, dynamic>) parse) {
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .map((item) => parse(Map<String, dynamic>.from(item as Map)))
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveItems() async {
    final uid = _appState.isSignedIn ? _appState.currentUserId : null;
    final pending = jsonEncode(
        _appState.pendingListings.values.map((v) => v.toJson()).toList());
    final public = jsonEncode(_appState.allItems
        .where((v) => !_appState.pendingListings.containsKey(v.id))
        .map((v) => v.toCloudJson())
        .toList());
    final prefs = await SharedPreferences.getInstance();
    if (uid != null) await prefs.setString('1212_listing_outbox_$uid', pending);
    await prefs.setString(_itemsStorageKey, public);
    await _cachePrivateState();
  }

  Future<void> _cacheItemsOnly() => _saveItems();

  Future<bool> _updatePriceOffer(
      Conversation expected, PriceOfferAction action, int? amountCents) async {
    final uid = _appState.currentUserId;
    final t = AppText(_appState.language);
    if (!_requireSignIn()) return false;
    try {
      if (_backend?.enabled != true) throw StateError('Server unavailable');
      await _queueConversationSave(expected.id, uid);
      final updated = await _backend!
          .updatePriceOffer(expected, action, amountCents, _appState.language)
          .timeout(const Duration(seconds: 15));
      if (!mounted || _appState.currentUserId != uid) return false;
      _appState.applyTradeUpdate(updated);
      await _cacheConversationsOnly();
      return true;
    } catch (_) {
      if (mounted && _appState.currentUserId == uid) {
        _showSnack(t(
            '未能確認議價，請檢查連線及最新出價後重試。',
            'Offer not confirmed. Check your connection and the latest offer, then retry.',
            '未能确认议价，请检查连接及最新出价后重试。'));
      }
      return false;
    }
  }

  Future<bool> _decideSwap(String id, SwapStatus status) async {
    try {
      await _queueConversationSave(id, _appState.currentUserId);
      if (_backend?.enabled != true) throw StateError('Connection required');
      final uid = _appState.currentUserId;
      await _backend!
          .decideSwap(id, status)
          .timeout(const Duration(seconds: 15));
      if (!mounted || _appState.currentUserId != uid) return false;
      _appState.decideSwap(id, status);
      await _cacheConversationsOnly();
      return true;
    } catch (_) {
      _showSnack(AppText(_appState.language)(
          '未能更新交換提議，請連線後重試；對方亦可能已處理。',
          'Could not update this offer. Reconnect and retry; it may already have been decided.',
          '未能更新交换提议，请连线后重试；对方也可能已处理。'));
      return false;
    }
  }

  final Map<String, Future<void>> _conversationSaves = {};

  Future<void> _saveConversations() async {
    await _cacheConversationsOnly();
    final uid = _appState.currentUserId;
    final chats =
        _appState.conversations.where((c) => c.isMember(uid)).toList();
    await Future.wait(chats.map((c) => _queueConversationSave(c.id, uid)));
  }

  Future<void> _queueConversationSave(String id, String uid) {
    final previous = _conversationSaves[id] ?? Future<void>.value();
    final task = previous.catchError((_) {}).then((_) async {
      if (!mounted || _appState.currentUserId != uid) return;
      final backend = _backend;
      await _appState.syncConversation(id,
          save: backend?.enabled == true
              ? (c) => backend!
                  .saveConversation(c)
                  .timeout(const Duration(seconds: 15))
              : null);
      if (mounted && _appState.currentUserId == uid) {
        await _cacheConversationsOnly();
      }
    });
    _conversationSaves[id] = task;
    void clearQueue() {
      if (identical(_conversationSaves[id], task)) {
        _conversationSaves.remove(id);
      }
    }

    task.then<void>((_) => clearQueue(),
        onError: (Object _, StackTrace __) => clearQueue());
    return task;
  }

  Future<void> _cacheConversationsOnly() async {
    final uid = _appState.currentUserId;
    final value = jsonEncode(_appState.conversations
        .where((c) => c.isMember(uid))
        .map((c) => c.toJson(includeLocalState: true))
        .toList());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${_conversationsStorageKey}_$uid', value);
    await _cachePrivateState();
  }

  Future<void> _saveReports() async {
    await _cachePrivateState();
    await _flushAccountWrites();
  }

  Future<void> _saveBlockedUsers() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        '${_blockedUsersStorageKey}_${_appState.currentUserId}',
        _appState.blockedUserIds.toList());
  }

  Future<void> _saveFollowedUsers() async {
    final uid = _appState.currentUserId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        '${_followedUsersStorageKey}_$uid', _appState.followedUserIds.toList());
    await _cachePrivateState();
    await _flushAccountWrites();
  }

  void _saveItemToCloud(BabyItem item) {
    _appState.queueListing(item);
    _saveItems().then((_) => _flushListings());
  }

  Future<void> _loadAccountCache() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = _appState.currentUserId;
    if (!_appState.isSignedIn) return;
    final raw = prefs.getString('1212_private_v2_$uid');
    if (raw != null) {
      try {
        final data = Map<String, dynamic>.from(jsonDecode(raw));
        _appState.savedItems.restore(data);
        _appState.pendingWrites.restore(
            Map<String, dynamic>.from(data['pendingWrites'] as Map? ?? {}));
        _appState.mergePrivateProfile({});
        _appState.markFreeBoostUsed(data['freeBoostListingId'] as String?);
        for (final value in (data['notices'] as List?) ?? []) {
          final notice = AppNotice.fromJson(Map<String, dynamic>.from(value));
          _appState.notices[notice.id] = notice;
        }
        _appState.readNoticeIds
            .addAll(((data['readNotices'] as List?) ?? []).whereType<String>());
      } catch (_) {}
    }
    _appState.mergeFavoriteIds(_appState.savedItems.ids.toList());
    _appState.replaceFollowedUsers(
        prefs.getStringList('${_followedUsersStorageKey}_$uid') ?? []);
    final chats = _decodeList(
            prefs.getString('${_conversationsStorageKey}_$uid'),
            Conversation.fromJson) ??
        _decodeList(
            prefs.getString(_conversationsStorageKey), Conversation.fromJson);
    if (chats != null) {
      _appState.replaceConversations(chats
          .where((c) => c.isMember(uid) && !isLegacyDemoConversation(c))
          .toList());
    }
    final pending = _decodeList(
            prefs.getString('1212_listing_outbox_$uid'), BabyItem.fromJson) ??
        [];
    for (final item in pending.where((v) => v.ownerUserId == uid)) {
      _appState.queueListing(item);
    }
    _appState.replaceItems(_appState.allItems.toList());
  }

  Future<void> _cachePrivateState() async {
    final uid = _appState.currentUserId;
    if (!_appState.isSignedIn) return;
    final value = jsonEncode({
      ..._appState.savedItems.toJson(),
      'pendingWrites': _appState.pendingWrites.toJson(),
      'notices': _appState.notices.values.map((v) => v.toJson()).toList(),
      'readNotices': _appState.readNoticeIds.toList(),
      'freeBoostListingId': _appState.freeBoostListingId
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('1212_private_v2_$uid', value);
  }

  Future<void> _saveFavorites() async {
    await _cachePrivateState();
    if (_savingFavorites ||
        _backend?.enabled != true ||
        !_appState.isSignedIn) {
      return;
    }
    _savingFavorites = true;
    final uid = _appState.currentUserId;
    try {
      while (_appState.currentUserId == uid &&
          _appState.savedItems.changes.isNotEmpty) {
        final sent = Map.of(_appState.savedItems.changes);
        await _backend!
            .saveFavorites(uid, sent)
            .timeout(const Duration(seconds: 15));
        if (_appState.currentUserId != uid) return;
        _appState.savedItems.acknowledge(sent);
        await _cachePrivateState();
      }
    } catch (_) {
      _scheduleSync();
    } finally {
      _savingFavorites = false;
    }
  }

  void _scheduleSync() {
    if (!mounted || (_syncTimer?.isActive ?? false)) return;
    _syncTimer = Timer(const Duration(seconds: 60), () {
      _flushListings();
      _saveFavorites();
      _flushAccountWrites();
    });
  }

  Future<void> _flushListings() async {
    if (_savingListings || _backend?.enabled != true || !_appState.isSignedIn) {
      return;
    }
    _savingListings = true;
    final uid = _appState.currentUserId;
    try {
      for (final id in _appState.pendingListings.keys.toList()) {
        if (!mounted || _appState.currentUserId != uid) return;
        await _appState.syncListing(id, (item) async {
          // Text can publish while Storage is unavailable. Local paths stay private.
          await _backend!.saveItem(item).timeout(const Duration(seconds: 15));
          if (item.listingStatus != ListingStatus.deleted &&
              item.photoPaths.any((v) => !isCloudPhotoPath(v))) {
            final paths = <String>[];
            for (final path in item.photoPaths) {
              final url = isCloudPhotoPath(path)
                  ? path
                  : await _backend!
                      .uploadPhoto(File(path))
                      .timeout(const Duration(seconds: 15));
              if (url == null) throw StateError('Photo upload pending');
              paths.add(url);
            }
            final uploaded =
                BabyItem.fromJson({...item.toJson(), 'photoPaths': paths});
            if (_appState.currentUserId != uid) {
              throw StateError('Account changed');
            }
            await _backend!
                .saveItem(uploaded)
                .timeout(const Duration(seconds: 15));
            return uploaded;
          }
          return item;
        });
        await _saveItems();
      }
    } finally {
      _savingListings = false;
      if (_appState.pendingListings.isNotEmpty) _scheduleSync();
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText(_appState.language).value(message))));
  }

  Future<void> _saveLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageStorageKey, _appState.language);
    await _registerPush();
  }

  Future<void> _persistAuthCache() async {
    final account = _appState.accountProfile, uid = _appState.currentUserId;
    final signedIn = _appState.isSignedIn;
    final prefs = await SharedPreferences.getInstance();
    if (_appState.currentUserId != uid) return;
    await prefs.setBool(_signedInStorageKey, signedIn);
    if (account != null) {
      await prefs.setString(_accountStorageKey, jsonEncode(account.toJson()));
    } else {
      await prefs.remove(_accountStorageKey);
    }
  }

  Future<void> _saveAuth(
      {Map<String, dynamic> changedFields = const {}}) async {
    final uid = _appState.currentUserId, account = _appState.accountProfile;
    if (account == null) {
      await _persistAuthCache();
      return;
    }
    final fields = changedFields.isEmpty
        ? <String, dynamic>{
            'userId': account.userId,
            'signInMethod': account.signInMethod,
            'lastActiveAt': account.lastActiveAt.toIso8601String()
          }
        : changedFields;
    for (final e in fields.entries) {
      _appState.pendingWrites.put('profile:${e.key}', e.value);
    }
    _appState.mergePrivateProfile({});
    if (mounted) setState(() {});
    await _cachePrivateState();
    if (_appState.currentUserId != uid) return;
    await _persistAuthCache();
    await _flushAccountWrites();
    if (mounted &&
        _appState.currentUserId == uid &&
        _appState.pendingWrites.entries.keys
            .any((key) => key.startsWith('profile:'))) {
      _showSnack(AppText(_appState.language)(
          '資料已保存在本機，連線後會重試同步。',
          'Saved on this phone. Sync will retry when connected.',
          '资料已保存在本机，连接后会重试同步。'));
    }
  }

  Future<void>? _accountFlush;
  Future<void> _flushAccountWrites() async {
    if (_accountFlush != null) return _accountFlush!;
    if (_backend?.enabled != true || !_appState.isSignedIn) return;
    final uid = _appState.currentUserId;
    final task = () async {
      while (mounted &&
          _appState.currentUserId == uid &&
          _appState.pendingWrites.entries.isNotEmpty) {
        final sent = Map.of(_appState.pendingWrites.entries);
        var failed = false;
        final profile = Map.fromEntries(sent.entries
            .where((e) => e.key.startsWith('profile:'))
            .map((e) => MapEntry(e.key.substring(8), e.value.value)));
        if (profile.isNotEmpty) {
          try {
            await _backend!
                .saveAccountPatch(
                    uid,
                    profile,
                    _appState.accountProfile!,
                    (key) =>
                        mounted &&
                        _appState.currentUserId == uid &&
                        _appState.pendingWrites.entries['profile:$key']
                                ?.revision ==
                            sent['profile:$key']?.revision)
                .timeout(const Duration(seconds: 15));
            if (!mounted || _appState.currentUserId != uid) return;
            for (final e
                in sent.entries.where((e) => e.key.startsWith('profile:'))) {
              _appState.pendingWrites.acknowledge(e.key, e.value.revision);
            }
          } catch (_) {
            failed = true;
          }
        }
        for (final e
            in sent.entries.where((e) => !e.key.startsWith('profile:'))) {
          if (!mounted || _appState.currentUserId != uid) return;
          try {
            if (e.key.startsWith('follow:')) {
              await _backend!
                  .saveFollowChange(
                      uid, e.key.substring(7), e.value.value == true)
                  .timeout(const Duration(seconds: 15));
            } else if (e.key == 'avatar:upload') {
              final path = e.value.value as String;
              final url = await _backend!
                  .uploadProfilePhoto(File(path))
                  .timeout(const Duration(seconds: 30));
              if (url == null) throw StateError('Photo upload unavailable');
              bool current() =>
                  mounted &&
                  _appState.currentUserId == uid &&
                  _appState.pendingWrites.entries[e.key]?.revision ==
                      e.value.revision;
              if (!current()) continue;
              await _backend!
                  .saveAccountPatch(uid, {'avatarUrl': url},
                      _appState.accountProfile!, (_) => current())
                  .timeout(const Duration(seconds: 15));
              if (current()) {
                setState(() => _appState.updateAccountPhoto(
                    localPath: path, cloudUrl: url));
              }
              await _persistAuthCache();
            } else if (e.key.startsWith('report:')) {
              await _backend!
                  .saveReport(ItemReport.fromJson(
                      Map<String, dynamic>.from(e.value.value as Map)))
                  .timeout(const Duration(seconds: 15));
            } else if (e.key.startsWith('notification:')) {
              final value = Map<String, dynamic>.from(e.value.value as Map),
                  notice = AppNotice.fromJson(
                      Map<String, dynamic>.from(e.value.value as Map));
              final saved = await _backend!
                  .saveNotification(uid, notice, value['read'] == true)
                  .timeout(const Duration(seconds: 15));
              if (!mounted || _appState.currentUserId != uid) return;
              if (saved) {
                _noticeAcknowledged[notice.id] = value['read'] == true;
              } else if (_appState.notices[notice.id]?.persisted != true) {
                _appState.notices.remove(notice.id);
              }
            } else if (e.key == 'notifications:readAll') {
              await _backend!
                  .markNotificationsRead(
                      uid, DateTime.parse(e.value.value as String))
                  .timeout(const Duration(seconds: 30));
            } else {
              failed = true;
              continue;
            }
            if (!mounted || _appState.currentUserId != uid) return;
            _appState.pendingWrites.acknowledge(e.key, e.value.revision);
          } catch (_) {
            failed = true;
          }
        }
        await _cachePrivateState();
        if (mounted && _appState.currentUserId == uid) setState(() {});
        if (failed) {
          break; // Keep failed entries, but never block unrelated account writes.
        }
      }
    }();
    _accountFlush = task;
    try {
      await task;
    } finally {
      _accountFlush = null;
      if (_appState.pendingWrites.entries.isNotEmpty) _scheduleSync();
    }
  }

  Future<void> _retryDeletedAccountCleanup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs
          .getKeys()
          .where((k) => k.startsWith(accountCleanupPrefix))
          .toList()) {
        try {
          final raw = prefs.getString(key);
          if (raw == null) continue;
          final data = jsonDecode(raw) as Map;
          final uid = data['uid'];
          if (uid is! String ||
              uid.isEmpty ||
              uid.contains('/') ||
              key != accountCleanupKey(uid)) {
            continue;
          }
          await _finishDeletedAccountCleanup(uid,
              ((data['paths'] as List?) ?? []).whereType<String>().toSet());
        } catch (_) {
          /* Keep this account's marker while allowing other cleanup to continue. */
        }
      }
    } catch (_) {/* Retry when preferences become available. */}
  }

  Future<Set<String>> _finishDeletedAccountCleanup(
      String uid, Set<String> paths) async {
    final failures = await runCleanupSteps({
      'retryMarker': () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(accountCleanupKey(uid),
            jsonEncode({'uid': uid, 'paths': paths.toList()}));
      },
      'push': () async {
        if (Firebase.apps.isNotEmpty &&
            FirebaseAuth.instance.currentUser?.uid == uid) {
          await _pushNotifications?.unregister();
        }
      },
      'authentication': () async {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform);
        }
        if (FirebaseAuth.instance.currentUser?.uid == uid) {
          await FirebaseAuth.instance.signOut();
        }
      },
      'privateCache': () async {
        final prefs = await SharedPreferences.getInstance();
        for (final key in [
          '1212_private_v2_$uid',
          '1212_circle_photo_outbox_$uid',
          '${_conversationsStorageKey}_$uid',
          '1212_listing_outbox_$uid',
          _listingDraftKey(uid),
          '${_followedUsersStorageKey}_$uid'
        ]) {
          await prefs.remove(key);
        }
        final raw = prefs.getString(_accountStorageKey);
        final cached = raw == null ? null : jsonDecode(raw);
        if (cached is Map && cached['userId'] == uid ||
            _appState.currentUserId == uid) {
          await prefs.remove(_accountStorageKey);
          await prefs.remove(_signedInStorageKey);
        }
      },
      'files': () async {
        final documents = (await getApplicationDocumentsDirectory()).path;
        final privatePhotos = Directory('$documents/chat_photos_local/$uid');
        if (await privatePhotos.exists()) {
          await privatePhotos.delete(recursive: true);
        }
        final unpublished = Directory('$documents/listing_draft_photos/$uid');
        if (await unpublished.exists())
          await unpublished.delete(recursive: true);
        final group = Directory('$documents/circle_photos_local/$uid');
        if (await group.exists()) await group.delete(recursive: true);
        for (final path in paths.where(
            (p) => !isCloudPhotoPath(p) && p.startsWith('$documents/'))) {
          final file = File(path);
          if (await file.exists()) await file.delete();
        }
      },
      'state': () async {
        if (_appState.currentUserId == uid) _appState.signOut();
        _appState.replaceItems(
            _appState.allItems.where((v) => v.ownerUserId != uid).toList());
        if (mounted) setState(() {});
        await _saveItems();
      },
    });
    if (failures.isEmpty) {
      try {
        await (await SharedPreferences.getInstance())
            .remove(accountCleanupKey(uid));
      } catch (_) {
        failures.add('retryMarker');
      }
    }
    return failures;
  }

  Future<void> _deleteAccount() async {
    if (!_appState.isSignedIn) {
      _requireSignIn();
      return;
    }
    final t = AppText(_appState.language), uid = _appState.currentUserId;
    final confirm = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(t('刪除帳戶？', 'Delete account?', '删除账户？')),
                content: Text(t(
                    '會刪除帳戶、個人資料、刊登及你發出嘅訊息。其他交易參與者會保留去識別化交易紀錄。有其他成員嘅群組會交由另一位成員管理。此操作無法復原。',
                    'This deletes your account, profile, listings and messages you sent. Other participants keep a de-identified transaction record. Groups with other members transfer to another member. This cannot be undone.',
                    '会删除账户、个人资料、刊登及你发出的消息。其他交易参与者会保留去标识化交易记录。有其他成员的群组会交由另一位成员管理。此操作无法复原。')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('確認刪除', 'Delete permanently', '确认删除')))
                ]));
    if (confirm != true || !mounted) return;
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
            canPop: false, child: Center(child: CircularProgressIndicator())));
    String? error;
    final localPaths = <String>{
      if (_appState.accountProfile?.avatarPath != null)
        _appState.accountProfile!.avatarPath!,
      for (final item in _appState.allItems.where((v) => v.ownerUserId == uid))
        ...item.photoPaths,
      for (final c
          in _appState.conversations.where((v) => v.buyerUserId == uid))
        ...c.offeredPhotoPaths,
    };
    var remoteDeleted = false;
    try {
      if (_backend?.enabled != true) throw StateError('Service unavailable');
      await _backend!.deleteCurrentAccount();
      remoteDeleted = true;
      final failures = await _finishDeletedAccountCleanup(uid, localPaths);

      if (failures.isNotEmpty) {
        error = t(
            '帳戶已刪除。此裝置部分清理未完成，重開 App 會再試。',
            'Your account was deleted. Some device cleanup is pending and will retry when you reopen the app.',
            '账户已删除。此设备部分清理未完成，重新打开 App 会重试。');
      }
    } on FirebaseAuthException catch (e) {
      error = e.code == 'requires-recent-login'
          ? t(
              '請重新登入，再試刪除帳戶。',
              'Sign in again, then retry deleting your account.',
              '请重新登录，再试删除账户。')
          : t('未能驗證帳戶，請重新登入。', 'Could not verify the account. Sign in again.',
              '未能验证账户，请重新登录。');
    } catch (_) {
      error = remoteDeleted
          ? t(
              '帳戶已刪除。此裝置清理未完成，請重開 App 再試。',
              'Your account was deleted. Device cleanup is pending; reopen the app to retry.',
              '账户已删除。此设备清理未完成，请重新打开 App 重试。')
          : t(
              '刪除服務未啟用，或清理未完成。帳戶未確認刪除；請稍後重試。',
              'The deletion service is unavailable or cleanup is incomplete. Deletion is not confirmed; please retry later.',
              '删除服务未启用，或清理未完成。账户未确认删除；请稍后重试。');
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    _showSnack(error ?? t('帳戶已刪除。', 'Account deleted.', '账户已删除。'));
  }

  Future<void> _editProfileName() async {
    if (!_requireSignIn()) return;
    final t = AppText(_appState.language);
    var editedName = _appState.profileName;
    final name = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                    title: Text(t('編輯名稱', 'Edit name', '编辑名称')),
                    content: TextFormField(
                        initialValue: editedName,
                        autofocus: true,
                        maxLength: 40,
                        onChanged: (value) => update(() => editedName = value),
                        decoration: InputDecoration(
                            labelText: t('顯示名稱', 'Display name', '显示名称'))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: Text(t('取消', 'Cancel', '取消'))),
                      FilledButton(
                          onPressed: editedName.trim().isEmpty
                              ? null
                              : () => Navigator.pop(
                                  dialogContext, editedName.trim()),
                          child: Text(t('儲存', 'Save', '保存')))
                    ])));
    if (name == null || !mounted) return;
    setState(() => _appState.updateProfileName(name));
    await _saveAuth(changedFields: {'name': name});
    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(name);
    } catch (_) {}
  }

  Future<void> _changeProfilePhoto() async {
    if (!_requireSignIn()) return;
    final t = AppText(_appState.language);
    final uid = _appState.currentUserId;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(t('從相簿選擇', 'Choose from library', '从相册选择')),
            onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(t('即時拍攝', 'Take a photo', '立即拍摄')),
            onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
          ),
        ]),
      ),
    );
    if (source == null || !mounted || _appState.currentUserId != uid) return;
    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 900,
        maxHeight: 900,
      );
      if (photo == null || !mounted || _appState.currentUserId != uid) return;
      final folder = await getApplicationDocumentsDirectory();
      final avatarFolder = Directory('${folder.path}/profile_photos');
      await avatarFolder.create(recursive: true);
      final savedPhoto = await File(photo.path).copy(
        '${avatarFolder.path}/${uid}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (!mounted || _appState.currentUserId != uid) return;
      setState(() {
        _appState.updateAccountPhoto(localPath: savedPhoto.path);
        _appState.pendingWrites.put('avatar:upload', savedPhoto.path);
      });
      await _cachePrivateState();
      await _persistAuthCache();
      await _flushAccountWrites();
      if (!mounted || _appState.currentUserId != uid) return;
      _showSnack(_appState.pendingWrites.entries.containsKey('avatar:upload')
          ? t(
              '頭像已保存在此手機，連線及相片服務可用時會自動重試上傳。',
              'Profile photo saved on this phone. Upload will retry when your connection and photo service are available.',
              '头像已保存在此手机，连接和照片服务可用时会自动重试上传。')
          : t('頭像已更新並同步到雲端。', 'Profile photo updated and synced to the cloud.',
              '头像已更新并同步到云端。'));
    } catch (_) {
      if (mounted) _showSnack('未能更新頭像，請檢查相片權限後再試。');
    }
  }

  Future<void> _saveChildAgeRange() async {
    await _saveAuth(changedFields: {'childAgeRange': _appState.childAgeRange});
  }

  List<Conversation> _tradeCandidates(BabyItem item) {
    final related = _appState.conversations
        .where((c) =>
            c.item.id == item.id &&
            c.isMember(_appState.currentUserId) &&
            c.buyerUserId != c.sellerUserId &&
            (c.priceOffer == null ||
                c.priceOffer!.status == PriceOfferStatus.accepted))
        .toList();
    final completed = related.where((c) => c.isCompleted).toList();
    return completed.isNotEmpty ? completed : related;
  }

  Future<({Conversation? conversation, bool outside})?> _chooseTrade(
      BabyItem item,
      {bool allowOutside = false}) {
    final candidates = _tradeCandidates(item);
    final t = AppText(_appState.language);
    return showDialog<({Conversation? conversation, bool outside})>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(t('確認交易對象', 'Confirm who traded with you', '确认交易对象')),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(candidates.isEmpty
                ? t(
                    '未有相關交易對話，暫時無法給對方評價。',
                    'There is no linked conversation to review yet.',
                    '未有相关交易对话，暂时无法给对方评价。')
                : t(
                    '請揀返實際完成交收嘅對話，評價只會給該位對方。',
                    'Choose the conversation for the completed trade. Only that person receives your review.',
                    '请选择实际完成交收的对话，评价只会给该位对方。')),
          ),
          for (var i = 0; i < candidates.length; i++)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext)
                  .pop((conversation: candidates[i], outside: false)),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_bubble_outline),
                title:
                    Text('${t('交易對話', 'Trade conversation', '交易对话')} ${i + 1}'),
                subtitle: Text(candidates[i].lastMessage,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ),
          if (allowOutside)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext)
                  .pop((conversation: null, outside: true)),
              child: Text(t('已於平台外完成（不評價）',
                  'Completed outside the app (no review)', '已于平台外完成（不评价）')),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(t('取消', 'Cancel', '取消')),
          ),
        ],
      ),
    );
  }

  Future<bool> _changeListingStatus(BabyItem item, ListingStatus status) async {
    if (!_requireSignIn()) return false;
    if (status == ListingStatus.completed) {
      final choice = await _chooseTrade(item, allowOutside: true);
      if (choice == null || !mounted) return false;
      final conversation = choice.conversation;
      if (conversation != null) {
        if (!await _completeConversation(conversation) || !mounted) {
          return false;
        }
        await _reviewListing(item, selected: conversation);
        return true;
      }
    }
    _appState.updateListingStatus(item.id, status);
    await _saveItems();
    _saveItemToCloud(_appState.findItem(item.id) ?? item);
    return true;
  }

  Future<void> _reviewListing(BabyItem item, {Conversation? selected}) async {
    if (!_requireSignIn()) return;
    final choice = selected == null ? await _chooseTrade(item) : null;
    var conversation = selected ?? choice?.conversation;
    if (conversation == null || !mounted) return;
    conversation =
        _appState.conversations.firstWhere((c) => c.id == conversation!.id);
    final t = AppText(_appState.language);
    if (conversation.hasReviewFrom(_appState.currentUserId)) {
      _showSnack(
          t('呢宗交易已經評價。', 'You have already reviewed this trade.', '这宗交易已经评价。'));
      return;
    }
    if (!conversation.isCompleted &&
        !await _completeConversation(conversation)) {
      return;
    }
    if (!mounted) return;
    final id = conversation.id;
    final reviewerId = _appState.currentUserId;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => ReviewSheet(
        item: item,
        language: _appState.language,
        onSubmit: (review) async {
          if (_appState.currentUserId != reviewerId) {
            throw StateError('Account changed');
          }
          final current = _appState.conversations.firstWhere((c) => c.id == id);
          if (current.hasReviewFrom(_appState.currentUserId)) {
            final priorRating = _appState.currentUserId == current.buyerUserId
                ? current.buyerRating
                : current.sellerRating;
            final priorNote = _appState.currentUserId == current.buyerUserId
                ? current.buyerReviewNote
                : current.sellerReviewNote;
            if (priorRating != review.rating ||
                (priorNote ?? '') != review.note) {
              throw StateError('Review already submitted');
            }
          }
          final rated = _appState.currentUserId == current.buyerUserId
              ? current.copyWith(
                  buyerRating: review.rating, buyerReviewNote: review.note)
              : current.copyWith(
                  sellerRating: review.rating, sellerReviewNote: review.note);
          // Completion must be acknowledged before rules will accept a review.
          if (_backend?.enabled == true) {
            await _backend!
                .publishReview(rated, _appState.profileName)
                .timeout(const Duration(seconds: 15));
          } else if (widget.confirmTrade == null) {
            throw StateError('Review service unavailable');
          }
          if (_appState.currentUserId != reviewerId) {
            throw StateError('Account changed');
          }
          final latest = _appState.conversations.firstWhere((c) => c.id == id);
          // The live listener may have applied this successful write already.
          if (latest.hasReviewFrom(reviewerId)) {
            final rating = reviewerId == latest.buyerUserId
                ? latest.buyerRating
                : latest.sellerRating;
            final note = reviewerId == latest.buyerUserId
                ? latest.buyerReviewNote
                : latest.sellerReviewNote;
            if (rating != review.rating || note != review.note) {
              throw StateError('Review differs from the saved review');
            }
          } else if (!_appState.reviewConversation(id, review)) {
            throw StateError('Review is no longer eligible');
          }
          await _cacheConversationsOnly();
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          _showSnack(t('評價已提交。', 'Review submitted.', '评价已提交。'));
        },
      ),
    );
  }

  Future<void> _moderateListing(BabyItem item, ListingStatus status) async {
    if (!_appState.isAdmin || _backend?.enabled != true) {
      _showSnack(AppText(_appState.language)(
          '未能連接管理服務，未有更改刊登。',
          'Admin service unavailable. The listing was not changed.',
          '未能连接管理服务，尚未更改刊登。'));
      return;
    }
    final uid = _appState.currentUserId;
    final updated = item.copyWith(listingStatus: status);
    try {
      await _backend!
          .moderateItem(updated)
          .timeout(const Duration(seconds: 15));
      if (!mounted || _appState.currentUserId != uid || !_appState.isAdmin) {
        return;
      }
      _appState.pendingListings.remove(item.id);
      setState(() => _appState.replaceItems(
          [updated, ..._appState.allItems.where((v) => v.id != item.id)]));
      await _saveItems();
    } catch (_) {
      _showSnack(AppText(_appState.language)(
          '管理操作未確認成功，請重新整理後再試。',
          'Admin action was not confirmed. Refresh and retry.',
          '管理操作尚未确认成功，请刷新后再试。'));
    }
  }

  Future<void> _moderateUser(String target, bool blocked) async {
    if (!_appState.isAdmin || _backend?.enabled != true) return;
    final uid = _appState.currentUserId;
    try {
      await _backend!
          .setUserBlocked(target, blocked)
          .timeout(const Duration(seconds: 15));
      if (!mounted || _appState.currentUserId != uid || !_appState.isAdmin) {
        return;
      }
      setState(() {
        blocked ? _appState.blockUser(target) : _appState.unblockUser(target);
      });
      await _saveBlockedUsers();
    } catch (_) {
      _showSnack(AppText(_appState.language)(
          '管理操作未確認成功，請重新整理後再試。',
          'Admin action was not confirmed. Refresh and retry.',
          '管理操作尚未确认成功，请刷新后再试。'));
    }
  }

  void _openMyListings() {
    if (!_requireSignIn()) return;
    _push(
        context,
        ListenableBuilder(
          listenable: _appState,
          builder: (_, __) => ListingManagementPage(
            language: _appState.language,
            pendingIds: _appState.pendingListings.keys.toSet(),
            syncErrors: _appState.listingSyncErrors,
            onRetrySync: _flushListings,
            reviewedItemIds: _appState.reviewedItemIds,
            items: _appState.allItems
                .where((item) => item.ownerUserId == _appState.currentUserId)
                .toList(),
            onStatusChanged: _changeListingStatus,
            onReview: _reviewListing,
            onEdit: (item) => _editListing(context, item),
            onDelete: (item) => _deleteListing(context, item),
          ),
        ));
  }

  Future<void> _reportItem(BabyItem item) async {
    if (!_requireSignIn()) return;
    final t = AppText(_appState.language);
    final reason = await _chooseReportReason(
        t('舉報物品', 'Report listing', '举报物品'),
        ['物品描述不符', '疑似危險用品', '衛生問題', '可疑用戶', '其他']);
    if (reason == null || !mounted) return;
    final report = _appState.reportItem(item, reason);
    await _submitReport(report);
  }

  Future<String?> _chooseReportReason(String title, List<String> reasons) =>
      showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(title: Text(title), children: [
                for (final reason in reasons)
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(c, reason),
                      child: Text(AppText(_appState.language).value(reason))),
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(c),
                    child: Text(
                        AppText(_appState.language)('取消', 'Cancel', '取消'))),
              ]));

  Future<void> _reportReview(TransactionReview review) async {
    if (!_requireSignIn()) return;
    final t = AppText(_appState.language);
    final reason = await _chooseReportReason(t('舉報評語', 'Report review', '举报评语'),
        ['騷擾或不當內容', '包含私人資料', '虛假或與交易無關', '其他']);
    if (reason == null || !mounted) return;
    final report = ItemReport(
        id: 'report-${DateTime.now().microsecondsSinceEpoch}',
        itemId: review.itemId,
        reviewId: review.id,
        reporterUserId: _appState.currentUserId,
        reason: reason,
        createdAt: DateTime.now());
    _appState.pendingWrites.put('report:${report.id}', report.toJson());
    await _submitReport(report);
  }

  Future<void> _submitReport(ItemReport report) async {
    final uid = _appState.currentUserId, t = AppText(_appState.language);
    await _saveReports();
    if (!mounted || _appState.currentUserId != uid) return;
    _showSnack(_appState.pendingWrites.entries
            .containsKey('report:${report.id}')
        ? t(
            '舉報已保存在本機，尚未送達；連線後會自動重試。',
            'Report saved on this phone, not delivered yet. It will retry when connected.',
            '举报已保存在本机，尚未送达；连接后会自动重试。')
        : t('舉報已提交，會交由管理員審核。', 'Report submitted for admin review.',
            '举报已提交，将交由管理员审核。'));
  }

  void _editListing(BuildContext context, BabyItem item) {
    _push(
      context,
      PublishPage(
        language: _appState.language,
        canUseFreeBoost: _appState.canUseFreeBoost || item.isBoosted,
        boostCredits:
            _appState.freeBoostListingId == null ? 0 : _appState.boostCredits,
        initialItem: item,
        onPreview: (_) {},
        onSaveEdit: (draft) async {
          try {
            final updated = _appState.updateListingFromDraft(item.id, draft);
            if (!context.mounted) return;
            setState(() {});
            await _saveItems();
            if (updated != null) _saveItemToCloud(updated);
            if (!context.mounted) return;
            Navigator.of(context).pop();
            _showSnack('刊登已更新');
          } catch (_) {
            _showSnack('更新失敗，請稍後再試。');
          }
        },
      ),
    );
  }

  Future<bool> _deleteListing(BuildContext context, BabyItem item) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(AppText(_appState.language).value('刪除刊登？')),
            content: Text(AppText(_appState.language)(
                '刪除「${item.title}」後，首頁同搜尋都唔會再顯示。',
                '“${item.title}” will no longer appear on Home or Search.',
                '删除「${item.title}」后，首页和搜索将不再显示。')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(AppText(_appState.language).value('取消')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(AppText(_appState.language).value('刪除')),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return false;
    setState(() => _appState.deleteListing(item.id));
    _saveItemToCloud(_appState.findItem(item.id)!);
    await _saveItems();
    await _flushListings();
    if (context.mounted) {
      final t = AppText(_appState.language);
      _showSnack(_appState.pendingListings.containsKey(item.id)
          ? t(
              '刪除要求已保存在此手機，等待同步；其他人仍可能見到刊登。',
              'Deletion saved on this phone and waiting to sync. Others may still see the listing.',
              '删除请求已保存在此手机，等待同步；其他人仍可能看到刊登。')
          : t('刊登已刪除並同步。', 'Listing deleted and synced.', '刊登已删除并同步。'));
    }
    return true;
  }

  Future<bool> _completeConversation(Conversation conversation) async {
    final uid = _appState.currentUserId, t = AppText(_appState.language);
    try {
      late final Conversation updated;
      if (widget.confirmTrade != null) {
        updated = await widget.confirmTrade!(conversation);
      } else {
        if (_backend?.enabled != true) throw StateError('Server unavailable');
        await _queueConversationSave(conversation.id, uid);
        final current =
            _appState.conversations.firstWhere((c) => c.id == conversation.id);
        updated = await _backend!
            .confirmTrade(current)
            .timeout(const Duration(seconds: 15));
      }
      if (!mounted || _appState.currentUserId != uid) return false;
      _appState.applyTradeUpdate(updated);
      await _cacheConversationsOnly();
      await _saveItems();
      if (!updated.isCompleted) {
        _showSnack(t(
            '已提出完成交收，等候物主確認。',
            'Completion requested. Waiting for the owner to confirm.',
            '已提出完成交收，等候物主确认。'));
      }
      return updated.isCompleted;
    } catch (_) {
      if (mounted && _appState.currentUserId == uid) {
        _showSnack(t(
            '未能確認交易完成，請檢查連線後重試；狀態未有更改。',
            'Completion was not confirmed. Check your connection and retry; the status has not been changed.',
            '未能确认交易完成，请检查连接后重试；状态尚未更改。'));
      }
      return false;
    }
  }

  Future<bool> _completeAndReview(Conversation conversation) async {
    final current =
        _appState.conversations.firstWhere((c) => c.id == conversation.id);
    if (!current.isCompleted && !await _completeConversation(current)) {
      return false;
    }
    if (!mounted) return false;
    final item = _appState.findItem(conversation.item.id);
    if (item != null) await _reviewListing(item, selected: conversation);
    return true;
  }

  Future<void> _applySignedInAccount(
      AccountProfile? account, String message) async {
    if (!mounted) return;
    if (account == null) {
      final t = AppText(_appState.language);
      _showSnack(t(
          '未能完成登入，請檢查網絡後再試。',
          'Could not sign in. Check your connection and try again.',
          '未能完成登录，请检查网络后再试。'));
      return;
    }
    final previousAccount = _appState.accountProfile;
    final cloudAvatarUrl = await _tryCloudLoad(
        _backend?.loadProfilePhotoUrl(account.userId) ??
            Future<String?>.value(null));
    final cloudSurvey = await _tryCloudLoad(
        _backend?.loadFamilySurvey(account.userId) ??
            Future<Map<String, String>?>.value(null));
    final cloudName = await _tryCloudLoad(
        _backend?.loadProfileName(account.userId) ??
            Future<String?>.value(null));
    final cloudAge = await _tryCloudLoad(
        _backend?.loadChildAgeRange(account.userId) ??
            Future<String?>.value(null));
    final resolvedAccount = account.copyWith(
      childAgeRange: cloudAge,
      name: cloudName,
      avatarPath: previousAccount?.userId == account.userId
          ? previousAccount?.avatarPath
          : account.avatarPath,
      avatarUrl: cloudAvatarUrl ?? account.avatarUrl,
      familySurvey: cloudSurvey ??
          (previousAccount?.userId == account.userId
              ? previousAccount?.familySurvey
              : account.familySurvey),
    );
    setState(() {
      _appState.signInWithProfile(resolvedAccount);
    });
    await _loadAccountCache();
    await _refreshAdminStatus();
    final followedUsers = await _tryCloudLoad(
        _backend?.loadFollowedUsers(resolvedAccount.userId) ??
            Future<List<String>?>.value(null));
    if (followedUsers != null && mounted) {
      setState(() => _appState.replaceFollowedUsers(followedUsers));
    }
    await _saveAuth();
    if (_backend?.enabled == true) _startCloudListeners(_backend!);
    await _registerPush();
    _showSnack(message);
    await _showFamilySurveyIfNeeded(resolvedAccount);
  }

  Future<void> _showFamilySurveyIfNeeded(AccountProfile account) async {
    if (account.familySurvey != null ||
        !_familySurveyPromptedFor.add(account.userId) ||
        !mounted) {
      return;
    }
    final t = AppText(_appState.language);
    final questions = [
      (
        'caregiverRole',
        t('平時係以咩身份照顧小朋友？', 'Who usually looks after the little ones?',
            '平时以什么身份照顾小朋友？'),
        <String, String>{
          'dad': t('爸爸', 'Dad', '爸爸'),
          'mom': t('媽媽', 'Mom', '妈妈'),
          'guardian': t('其他照顧者', 'Another caregiver', '其他照护者'),
          'prefer_not_to_say': t('暫時唔想講', 'Skip this one', '暂时不想说'),
        },
      ),
      (
        'childrenCount',
        t('屋企有幾多位小朋友？', 'How many little ones are in your family?',
            '家里有几位小朋友？'),
        <String, String>{
          '0': t('暫時未有', 'Not yet', '暂时没有'),
          '1': '1',
          '2': '2',
          '3': '3',
          '4+': t('4 位或以上', '4 or more', '4 位或以上'),
          'prefer_not_to_say': t('暫時唔想講', 'Skip this one', '暂时不想说'),
        },
      ),
      (
        'reusableItemsRange',
        t(
            '屋企大概有幾多件仲用得嘅兒童用品？',
            'Roughly how many children’s items at home could be reused?',
            '家里大概有多少件还可以再用的儿童用品？'),
        <String, String>{
          '0': t('0 件', 'None', '0 件'),
          '1-5': '1–5',
          '6-10': '6–10',
          '11-20': '11–20',
          '21+': t('21 件或以上', '21 or more', '21 件或以上'),
          'prefer_not_to_say': t('暫時唔想講', 'Skip this one', '暂时不想说'),
        },
      ),
    ];
    final answers = <String, String>{};
    var step = 0;
    final survey = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final question = questions[step];
          void answer(String value) {
            answers[question.$1] = value;
            if (step == questions.length - 1) {
              Navigator.pop(dialogContext, {
                ...answers,
                'updatedAt': DateTime.now().toIso8601String(),
              });
            } else {
              setDialogState(() => step++);
            }
          }

          return AlertDialog(
            title: Text(
                t('認識下你屋企 👋', 'A little about your family 👋', '了解一下你的家庭 👋')),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t(
                      '幾條小問題，幫我哋了解家庭需要，改善 1212；答案唔會公開。',
                      'A few quick questions to help us understand families and improve 1212. Your answers stay private.',
                      '几个小问题，帮我们了解家庭需要，改善 1212；答案不会公开。')),
                  const SizedBox(height: 18),
                  LinearProgressIndicator(value: (step + 1) / questions.length),
                  const SizedBox(height: 10),
                  Text(t(
                      '第 ${step + 1} 題，共 ${questions.length} 題',
                      'Question ${step + 1} of ${questions.length}',
                      '第 ${step + 1} 题，共 ${questions.length} 题')),
                  const SizedBox(height: 12),
                  Text(question.$2,
                      style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final option in question.$3.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: AppColors.softPink,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => answer(option.key),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Expanded(child: Text(option.value)),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(t('遲啲先', 'Maybe later', '稍后再填'))),
              if (step > 0)
                TextButton(
                    onPressed: () => setDialogState(() => step--),
                    child: Text(t('上一題', 'Back', '上一题'))),
            ],
          );
        },
      ),
    );
    if (survey == null || !mounted) return;
    setState(() => _appState.updateFamilySurvey(survey));
    await _saveAuth(changedFields: {'familySurvey': survey});
  }

  Future<void> _signIn(String method) async {
    if (method == 'Phone') {
      await _signInWithPhone();
      return;
    }
    try {
      final account = await _backend?.signIn(method);
      await _applySignedInAccount(
        account,
        switch (account?.signInMethod) {
          'Google' => '已用 Google 登入',
          'Apple' => '已用 Apple 登入',
          _ => '已登入 Firebase 帳戶',
        },
      );
    } catch (error) {
      if (!mounted) return;
      if (method == 'Google') {
        _showSnack('Google 登入未能完成，請稍後再試。');
        return;
      }
      if (method == 'Apple') {
        _showSnack('Apple 登入未能完成，請稍後再試。');
        return;
      }
      _showSnack('未能完成登入，請稍後再試。');
    }
  }

  Future<void> _signInWithPhone() async {
    final t = AppText(_appState.language), guard = PhoneLoginAttempt();
    final phoneController = TextEditingController(text: '+852 '),
        codeController = TextEditingController();
    String? verificationId, errorText, verifiedPhone;
    var isSending = false, isVerifying = false, cooldown = false;
    Timer? resendTimer;
    AccountProfile? signedIn;
    String message(Object error) {
      final code = error is FirebaseAuthException ? error.code : '';
      final description = switch (code) {
        'hk-phone-only' || 'phone-number-mismatch' => t(
            '只支援香港 +852 號碼；請確認輸入嘅電話。',
            'Only Hong Kong +852 numbers are supported. Check the number.',
            '只支持香港 +852 号码；请确认输入的电话。'),
        'billing-not-enabled' => t(
            'SMS 驗證服務尚未開通，請先用 Google 登入。',
            'SMS verification is not activated yet. Please use Google sign-in.',
            'SMS 验证服务尚未开通，请先用 Google 登录。'),
        'quota-exceeded' => t(
            'SMS 驗證服務暫時額滿，請改用 Google 登入或稍後重試。',
            'The SMS verification limit has been reached. Use Google sign-in or try later.',
            'SMS 验证服务暂时额满，请改用 Google 登录或稍后重试。'),
        'operation-not-allowed' ||
        'app-not-authorized' ||
        'invalid-app-credential' ||
        'captcha-check-failed' =>
          t(
              '手機驗證暫時未能使用，請改用 Google 登入或稍後重試。',
              'Phone verification is unavailable. Use Google sign-in or retry later.',
              '手机验证暂时无法使用，请改用 Google 登录或稍后重试。'),
        'invalid-verification-code' || 'session-expired' => t(
            '驗證碼不正確或已過期，請重新輸入或重發驗證碼。',
            'The code is incorrect or expired. Check it or request another code.',
            '验证码不正确或已过期，请重新输入或重发验证码。'),
        'too-many-requests' => t('嘗試次數太多，請稍後再試。',
            'Too many attempts. Please try later.', '尝试次数太多，请稍后再试。'),
        _ => t(
            '驗證未完成，請檢查電話及連線後重試。',
            'Verification did not finish. Check the number and connection, then retry.',
            '验证未完成，请检查电话及连接后重试。'),
      };
      // Keep numbers, credentials and provider error bodies out of UI diagnostics.
      return RegExp(r'^[a-z][a-z0-9-]{0,79}$').hasMatch(code)
          ? '$description\n${t('錯誤代碼', 'Error code', '错误代码')}: auth/$code'
          : description;
    }

    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) =>
            StatefulBuilder(builder: (dialogContext, setDialogState) {
              void finish(AccountProfile profile, int token) {
                if (!mounted ||
                    !dialogContext.mounted ||
                    !guard.finish(token)) {
                  return;
                }
                signedIn = profile;
                Navigator.pop(dialogContext);
              }

              return PopScope(
                  canPop: !isVerifying && !isSending,
                  child: AlertDialog(
                      title: Text(t('手機號碼登入', 'Sign in with phone', '手机号登录')),
                      content: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        TextField(
                            controller: phoneController,
                            enabled: !isSending &&
                                !isVerifying &&
                                verificationId == null,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                                labelText: t('香港手機號碼', 'Hong Kong phone number',
                                    '香港手机号码'),
                                hintText: '+852 9123 4567',
                                helperText: t(
                                    '支援 +852 或直接輸入 8 位號碼',
                                    'Enter +852 or an 8-digit HK number',
                                    '支持 +852 或直接输入 8 位号码'))),
                        if (verificationId != null) ...[
                          const SizedBox(height: 12),
                          TextField(
                              controller: codeController,
                              keyboardType: TextInputType.number,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              decoration: InputDecoration(
                                  labelText:
                                      t('SMS 驗證碼', 'SMS code', 'SMS 验证码')))
                        ],
                        const SizedBox(height: 8),
                        Text(
                            t(
                                '電話號碼會交予 Google 作驗證及防濫用。',
                                'Your number is sent to Google for verification and abuse prevention.',
                                '电话号码会发送至 Google 作验证及防滥用。'),
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.muted)),
                        if (errorText != null)
                          Text(errorText!,
                              style: const TextStyle(
                                  color: AppColors.red, fontSize: 14)),
                      ])),
                      actions: [
                        TextButton(
                            onPressed: isVerifying || isSending
                                ? null
                                : () {
                                    guard.cancel();
                                    Navigator.pop(dialogContext);
                                  },
                            child: Text(t('取消', 'Cancel', '取消'))),
                        if (verificationId != null)
                          TextButton(
                              onPressed: isSending || isVerifying
                                  ? null
                                  : () => setDialogState(() {
                                        guard.start();
                                        verificationId = null;
                                        verifiedPhone = null;
                                        codeController.clear();
                                        errorText = null;
                                        cooldown = false;
                                        resendTimer?.cancel();
                                      }),
                              child: Text(t('更改電話', 'Change number', '更改电话'))),
                        TextButton(
                            onPressed: isSending || isVerifying || cooldown
                                ? null
                                : () async {
                                    final phone = normalizeHongKongPhoneNumber(
                                        phoneController.text);
                                    if (!isHongKongPhoneNumber(phone)) {
                                      setDialogState(() => errorText = message(
                                          FirebaseAuthException(
                                              code: 'hk-phone-only')));
                                      return;
                                    }
                                    final token = guard.start();
                                    setDialogState(() {
                                      isSending = true;
                                      errorText = null;
                                      verifiedPhone = phone;
                                    });
                                    try {
                                      if (_backend?.enabled != true) {
                                        throw StateError('Service unavailable');
                                      }
                                      final id = await _backend!.sendPhoneCode(
                                          phone,
                                          isCurrent: () =>
                                              mounted &&
                                              dialogContext.mounted &&
                                              guard.isCurrent(token),
                                          onVerified: (profile) =>
                                              finish(profile, token),
                                          beginAutomaticVerification: () {
                                            if (!guard
                                                .beginVerification(token)) {
                                              return false;
                                            }
                                            setDialogState(
                                                () => isVerifying = true);
                                            return true;
                                          },
                                          onFailure: (error) {
                                            if (dialogContext.mounted &&
                                                guard.isCurrent(token)) {
                                              setDialogState(() {
                                                guard.releaseVerification();
                                                isVerifying = false;
                                                errorText = message(error);
                                              });
                                            }
                                          });
                                      if (!dialogContext.mounted ||
                                          !guard.isCurrent(token)) {
                                        return;
                                      }
                                      setDialogState(() {
                                        verificationId = id;
                                        cooldown = id != null;
                                      });
                                      resendTimer?.cancel();
                                      resendTimer = Timer(
                                          const Duration(seconds: 60), () {
                                        if (dialogContext.mounted) {
                                          setDialogState(
                                              () => cooldown = false);
                                        }
                                      });
                                    } catch (error) {
                                      if (dialogContext.mounted &&
                                          guard.isCurrent(token)) {
                                        setDialogState(
                                            () => errorText = message(error));
                                      }
                                    } finally {
                                      if (dialogContext.mounted) {
                                        setDialogState(() => isSending = false);
                                      }
                                    }
                                  },
                            child: Text(isSending
                                ? t('發送中…', 'Sending…', '发送中…')
                                : cooldown
                                    ? t('稍後可重發', 'Resend shortly', '稍后可重发')
                                    : verificationId == null
                                        ? t('發送驗證碼', 'Send code', '发送验证码')
                                        : t('重發驗證碼', 'Resend code', '重发验证码'))),
                        FilledButton(
                            onPressed: verificationId == null ||
                                    isVerifying ||
                                    isSending
                                ? null
                                : () async {
                                    final token = guard.current;
                                    if (!guard.beginVerification(token)) return;
                                    setDialogState(() {
                                      isVerifying = true;
                                      errorText = null;
                                    });
                                    try {
                                      final profile = await _backend!
                                          .signInWithPhoneCode(
                                              verificationId!,
                                              codeController.text,
                                              verifiedPhone!);
                                      if (profile != null) {
                                        finish(profile, token);
                                      }
                                    } catch (error) {
                                      if (dialogContext.mounted &&
                                          guard.isCurrent(token)) {
                                        setDialogState(
                                            () => errorText = message(error));
                                      }
                                    } finally {
                                      guard.releaseVerification();
                                      if (dialogContext.mounted) {
                                        setDialogState(
                                            () => isVerifying = false);
                                      }
                                    }
                                  },
                            child: Text(isVerifying
                                ? t('登入中…', 'Signing in…', '登录中…')
                                : t('登入', 'Sign in', '登录'))),
                      ]));
            }));
    guard.cancel();
    resendTimer?.cancel();
    // Dialog controls own their exit animation; dispose after that route has left.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      phoneController.dispose();
      codeController.dispose();
    });
    if (signedIn != null && mounted) {
      await _applySignedInAccount(
          signedIn, t('已用手機號碼登入', 'Signed in with phone', '已用手机号登录'));
    }
  }

  bool _requireSignIn() {
    if (_appState.isSignedIn) {
      if (!_appState.isCurrentUserBlocked) return true;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(AppText(_appState.language).value('帳戶已被暫停')),
          content:
              Text(AppText(_appState.language).value('此帳戶暫時不能發布、聊天、交換或收藏。')),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AppText(_appState.language).value('知道')),
            ),
          ],
        ),
      );
      return false;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppText(_appState.language).value('請先登入')),
        content: Text(AppText(_appState.language).value('登入後可以發布、收藏、聊天同評價。')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppText(_appState.language).value('稍後')),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _signIn('Apple');
            },
            child: const Text('Apple'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _signIn('Google');
            },
            child: const Text('Google'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _signIn('Phone');
            },
            child: Text(AppText(_appState.language).value('手機')),
          ),
        ],
      ),
    );
    return false;
  }

  void _openFollowing() {
    if (!_requireSignIn()) return;
    _push(
        context,
        FollowingPage(
            language: _appState.language,
            appState: _appState,
            backend: _backend,
            onOpen: _openSeller,
            onChanged: _saveFollowedUsers));
  }

  void _openCircleMember(String uid, String circleId) {
    if (!_requireSignIn()) return;
    _push(
        context,
        SellerProfilePage(
            language: _appState.language,
            userId: uid,
            appState: _appState,
            backend: _backend,
            onOpenItem: _openItem,
            onReportReview: _reportReview,
            onChanged: _saveFollowedUsers,
            onMessage: uid == _appState.currentUserId
                ? null
                : () => _startPrivateChat(uid, circleId)));
  }

  Future<void> _startPrivateChat(String target, String circleId) async {
    if (!_requireSignIn()) return;
    final uid = _appState.currentUserId, t = AppText(_appState.language);
    try {
      if (_backend?.enabled != true) throw StateError('Service unavailable');
      final id = directChatId(uid, target);
      final cached = _appState.conversations
          .where((c) => c.id == id && c.isDirectChat)
          .firstOrNull;
      final chat = cached ??
          await _backend!
              .directConversation(target, circleId, _appState.profileName)
              .timeout(const Duration(seconds: 15));
      if (!mounted || _appState.currentUserId != uid) return;
      _appState.replaceConversations(
          [chat, ..._appState.conversations.where((c) => c.id != id)]);
      _openChat(chat);
    } catch (_) {
      if (mounted) {
        _showSnack(t(
            '未能開啟私訊，請確認連線及群組成員資格後重試。',
            'Could not open the chat. Check your connection and group membership, then retry.',
            '未能打开私信，请确认连接及群组成员资格后重试。'));
      }
    }
  }

  void _openSeller(String uid) {
    _push(
        context,
        SellerProfilePage(
            language: _appState.language,
            userId: uid,
            appState: _appState,
            backend: _backend,
            onOpenItem: _openItem,
            onReportReview: _reportReview,
            onChanged: _saveFollowedUsers));
  }

  void _openChat(Conversation c) {
    for (final event in _appState.notices.values
        .where((v) => v.targetId == c.id && v.kind != 'review')) {
      _appState.readNotice(event.id);
    }
    _cachePrivateState();
    _push(
        context,
        ChatPage(
            backend: _backend,
            language: _appState.language,
            conversation: c,
            appState: _appState,
            onRetryMessages: _saveConversations,
            onDecideSwap: _decideSwap,
            onPriceOffer: _updatePriceOffer,
            isCompleted: c.isCompleted,
            onSendMessage: (text) {
              _appState.addChatMessage(c.id, text);
              _saveConversations();
            },
            onComplete: () => _completeAndReview(c)));
  }

  void _openItem(BabyItem item) => _push(
        context,
        ItemDetailPage(
          backend: _backend,
          appState: _appState,
          onRetryMessages: _saveConversations,
          onDecideSwap: _decideSwap,
          onPriceOffer: _updatePriceOffer,
          language: _appState.language,
          item: item,
          onOpenSeller: () => _openSeller(item.ownerUserId),
          sellerName: _appState.userNameFor(item.ownerUserId),
          isFollowingOwner: _appState.isFollowingOwner(item),
          onToggleFollowOwner: () {
            if (!_requireSignIn()) return;
            setState(() => _appState.toggleFollowOwner(item));
            _saveFollowedUsers();
          },
          onToggleFavorite: () {
            if (!_requireSignIn()) return;
            setState(() => _appState.toggleFavorite(item.id));
            _saveFavorites();
          },
          onCreateSwapOffer: (offeredItem, message, photos) {
            if (!_requireSignIn()) return;
            setState(() {
              _appState.addSwapOffer(
                item: item,
                offeredItem: offeredItem,
                photoPaths: photos,
                message: message,
              );
              _index = 3;
            });
            _saveConversations();
          },
          onContact: () {
            if (!_requireSignIn()) return null;
            late Conversation conversation;
            setState(() {
              conversation = _appState.addContactConversation(item);
            });
            _saveConversations();
            return conversation;
          },
          onSendContactMessage: (conversation, message) {
            setState(() => _appState.addChatMessage(conversation.id, message));
            _saveConversations();
          },
          onCompleteConversation: _completeAndReview,
          onReport: () => _reportItem(item),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppText(_appState.language);
    final pages = [
      HomePage(
        items: _appState.items,
        swapOnly: _appState.swapOnly,
        largePhotos: _largePhotos,
        childAgeRange: _appState.childAgeRange,
        language: _appState.language,
        onToggleFavorite: (item) {
          if (!_requireSignIn()) return;
          setState(() => _appState.toggleFavorite(item.id));
          _saveFavorites();
        },
        onOpenItem: _openItem,
        onOpenSearch: () => setState(() {
          _appState.showAllItems();
          _index = 1;
        }),
        onQuickPublish: () {
          if (!_requireSignIn()) return;
          setState(() => _index = 2);
        },
        onOpenSwapItems: () => setState(() {
          _appState.swapOnly
              ? _appState.showAllItems()
              : _appState.showSwapItemsOnly();
        }),
        onOpenChildAge: () => _push(
          context,
          ChildProfilePage(
            language: _appState.language,
            ageRange: _appState.childAgeRange,
            onAgeRangeChanged: (ageRange) {
              setState(() => _appState.setChildAgeRange(ageRange));
              _saveChildAgeRange();
            },
          ),
        ),
      ),
      SearchPage(
        key: ValueKey('search-${_appState.currentUserId}'),
        savedSearches: _appState.accountProfile?.savedSearches ?? const [],
        onSearchPerformed: _recordRecentSearch,
        onSaveSearches: (searches) {
          if (!_requireSignIn()) return;
          _appState.pendingWrites.put('profile:savedSearches',
              searches.map((v) => v.toJson()).toList());
          setState(() => _appState.mergePrivateProfile({}));
          _saveAuth(changedFields: {
            'savedSearches': searches.map((v) => v.toJson()).toList()
          });
        },
        items: _appState.availableItems,
        language: _appState.language,
        onToggleFavorite: (item) {
          if (!_requireSignIn()) return;
          setState(() => _appState.toggleFavorite(item.id));
          _saveFavorites();
        },
        onOpenItem: (item) => _push(
          context,
          ItemDetailPage(
            backend: _backend,
            appState: _appState,
            onRetryMessages: _saveConversations,
            onDecideSwap: _decideSwap,
            onPriceOffer: _updatePriceOffer,
            language: _appState.language,
            item: item,
            onOpenSeller: () => _openSeller(item.ownerUserId),
            sellerName: _appState.userNameFor(item.ownerUserId),
            isFollowingOwner: _appState.isFollowingOwner(item),
            onToggleFollowOwner: () {
              if (!_requireSignIn()) return;
              setState(() => _appState.toggleFollowOwner(item));
              _saveFollowedUsers();
            },
            onToggleFavorite: () {
              if (!_requireSignIn()) return;
              setState(() => _appState.toggleFavorite(item.id));
              _saveFavorites();
            },
            onCreateSwapOffer: (offeredItem, message, photos) {
              if (!_requireSignIn()) return;
              setState(() {
                _appState.addSwapOffer(
                  item: item,
                  offeredItem: offeredItem,
                  photoPaths: photos,
                  message: message,
                );
                _index = 3;
              });
              _saveConversations();
            },
            onContact: () {
              if (!_requireSignIn()) return null;
              late Conversation conversation;
              setState(() {
                conversation = _appState.addContactConversation(item);
              });
              _saveConversations();
              return conversation;
            },
            onSendContactMessage: (conversation, message) {
              setState(
                  () => _appState.addChatMessage(conversation.id, message));
              _saveConversations();
            },
            onCompleteConversation: _completeAndReview,
            onReport: () => _reportItem(item),
          ),
        ),
        onShowAll: () {},
        onShowSwap: () {},
      ),
      PublishPage(
        draftAccountId: _appState.isSignedIn ? _appState.currentUserId : null,
        key: ValueKey(
            'publish-${_appState.currentUserId}-$_publishDraftGeneration'),
        language: _appState.language,
        canUseFreeBoost: _appState.canUseFreeBoost,
        boostCredits:
            _appState.freeBoostListingId == null ? 0 : _appState.boostCredits,
        onPreview: (draft) {
          if (!_requireSignIn()) return;
          final draftOwnerId = _appState.currentUserId;
          BabyItem? createdItem;
          _push(
            context,
            PublishPreviewPage(
              language: _appState.language,
              draft: draft,
              onPublish: () async {
                try {
                  if (!_requireSignIn() ||
                      _appState.currentUserId != draftOwnerId) {
                    throw StateError('Draft account changed');
                  }
                  final item = createdItem ??= _appState.addListing(draft);
                  if (!context.mounted) return;
                  await _saveItems();
                  final prefs = await SharedPreferences.getInstance();
                  if (!await prefs.remove(_listingDraftKey(draftOwnerId))) {
                    throw StateError('Could not clear the published draft');
                  }
                  if (mounted && _appState.currentUserId == draftOwnerId) {
                    setState(() {
                      _index = 0;
                      _publishDraftGeneration++;
                    });
                  }
                  _saveItemToCloud(item);
                  if (!context.mounted ||
                      _appState.currentUserId != draftOwnerId) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => SoftBackground(
                          child: PublishSuccessPage(
                              appState: _appState,
                              onRetry: _flushListings,
                              language: _appState.language,
                              item: item)),
                    ),
                  );
                } catch (_) {
                  _showSnack('發布失敗，請稍後再試。');
                  rethrow;
                }
              },
            ),
          );
        },
      ),
      MessagesPage(
        onReadCircle: _appState.readCircleNotices,
        onOpenMember: _openCircleMember,
        currentUserId: _appState.currentUserId,
        language: _appState.language,
        backend: _backend,
        conversations: _appState.conversations,
        items: _appState.availableItems,
        onOpenItem: _openItem,
        onOpenChat: _openChat,
        onRequireSignIn: _requireSignIn,
      ),
      ProfilePage(
        backend: _backend,
        onReviewReports: () => _push(
            context,
            ReviewReportsPage(
                language: _appState.language, backend: _backend!)),
        onDeleteAccount: _deleteAccount,
        onFollowing: _openFollowing,
        onFavorites: () {
          if (!_requireSignIn()) return;
          _push(
              context,
              FavoritesPage(
                appState: _appState,
                language: _appState.language,
                items: _appState.favorites,
                onToggleFavorite: (item) {
                  setState(() => _appState.toggleFavorite(item.id));
                  _saveFavorites();
                },
              ));
        },
        onListings: _openMyListings,
        onNotifications: _openNotifications,
        onPurchases: () {
          if (!_requireSignIn()) return;
          _push(
              context,
              RecordPage(
                  language: _appState.language,
                  type: '購買',
                  conversations: _appState.conversations,
                  items: _appState.conversations
                      .where((conversation) =>
                          conversation.buyerUserId == _appState.currentUserId)
                      .map((conversation) => conversation.item)
                      .toList(growable: false),
                  onOpenConversation: (conversation) => _push(
                        context,
                        ChatPage(
                          backend: _backend,
                          language: _appState.language,
                          conversation: conversation,
                          appState: _appState,
                          onRetryMessages: _saveConversations,
                          onDecideSwap: _decideSwap,
                          onPriceOffer: _updatePriceOffer,
                          isCompleted: conversation.isCompleted,
                          onSendMessage: (message) {
                            setState(() => _appState.addChatMessage(
                                conversation.id, message));
                            _saveConversations();
                          },
                          onComplete: () => _completeAndReview(conversation),
                        ),
                      )));
        },
        onSales: () {
          if (!_requireSignIn()) return;
          _push(
              context,
              RecordPage(
                  language: _appState.language,
                  type: '售賣',
                  onOpenConversation: _openChat,
                  conversations: _appState.conversations,
                  items: _appState.myCompletedItems.toList(growable: false),
                  onOpenItem: (item) => _push(
                        context,
                        ItemDetailPage(
                          backend: _backend,
                          appState: _appState,
                          onRetryMessages: _saveConversations,
                          onDecideSwap: _decideSwap,
                          onPriceOffer: _updatePriceOffer,
                          language: _appState.language,
                          item: item,
                          onOpenSeller: () => _openSeller(item.ownerUserId),
                          sellerName: _appState.userNameFor(item.ownerUserId),
                          isFollowingOwner: _appState.isFollowingOwner(item),
                          onToggleFollowOwner: () {
                            if (!_requireSignIn()) return;
                            setState(() => _appState.toggleFollowOwner(item));
                            _saveFollowedUsers();
                          },
                          onToggleFavorite: () {
                            setState(() => _appState.toggleFavorite(item.id));
                            _saveFavorites();
                          },
                          onCreateSwapOffer: (offeredItem, message, photos) {
                            setState(() {
                              _appState.addSwapOffer(
                                  item: item,
                                  offeredItem: offeredItem,
                                  photoPaths: photos,
                                  message: message);
                              _index = 3;
                            });
                            _saveConversations();
                          },
                          onContact: () {
                            late Conversation conversation;
                            setState(() {
                              conversation =
                                  _appState.addContactConversation(item);
                            });
                            _saveConversations();
                            return conversation;
                          },
                          onSendContactMessage: (conversation, message) {
                            setState(() => _appState.addChatMessage(
                                conversation.id, message));
                            _saveConversations();
                          },
                          onCompleteConversation: _completeAndReview,
                          onReport: () => _reportItem(item),
                        ),
                      )));
        },
        onChildProfile: () {
          if (!_requireSignIn()) return;
          _push(
            context,
            ChildProfilePage(
              language: _appState.language,
              ageRange: _appState.childAgeRange,
              onAgeRangeChanged: (ageRange) {
                setState(() => _appState.setChildAgeRange(ageRange));
                _saveChildAgeRange();
              },
            ),
          );
        },
        onLanguage: () => _push(
          context,
          LanguagePage(
            language: _appState.language,
            onLanguageChanged: (language) {
              setState(() => _appState.setLanguage(language));
              _saveLanguage();
            },
          ),
        ),
        onAdminReports: () async {
          if (!_appState.isAdmin) return;
          if (_backend?.enabled == true) await _loadCloudState(_backend!);
          if (!context.mounted) return;
          _push(
            context,
            ListenableBuilder(
                listenable: _appState,
                builder: (context, _) => AdminReportsPage(
                      backend: _backend,
                      isOwner: _appState.isOwnerAdmin,
                      appState: _appState,
                      accounts: _adminAccounts,
                      language: _appState.language,
                      reports: _appState.reports
                          .where((r) => r.targetType == 'listing')
                          .toList(),
                      items: _appState.allItems,
                      conversations: _appState.conversations,
                      blockedUserIds: _appState.blockedUserIds,
                      onBlockItem: (item) =>
                          _moderateListing(item, ListingStatus.blocked),
                      onRestoreItem: (item) =>
                          _moderateListing(item, ListingStatus.active),
                      onBlockUser: (uid) => _moderateUser(uid, true),
                      onUnblockUser: (uid) => _moderateUser(uid, false),
                    )),
          );
        },
        onTerms: () {
          final document = legalDocument('terms', _appState.language);
          _push(
              context,
              LegalPage(
                  documentId: 'terms',
                  language: _appState.language,
                  title: document.title,
                  sections: document.sections));
        },
        onPrivacy: () {
          final document = legalDocument('privacy', _appState.language);
          _push(
              context,
              LegalPage(
                  documentId: 'privacy',
                  language: _appState.language,
                  title: document.title,
                  sections: document.sections));
        },
        onSafety: () {
          final document = legalDocument('safety', _appState.language);
          _push(
              context,
              LegalPage(
                  documentId: 'safety',
                  language: _appState.language,
                  title: document.title,
                  sections: document.sections));
        },
        onCloudHealth: () => _push(
          context,
          CloudHealthPage(language: _appState.language, backend: _backend),
        ),
        language: _appState.language,
        isSignedIn: _appState.isSignedIn,
        isAdmin: _appState.isAdmin,
        currentUserId: _appState.currentUserId,
        profileName: _appState.profileName,
        reviewCount: _appState.reviewCount,
        averageRating: _appState.averageRating,
        ratingCount: _appState.ratingCount,
        unreadNoticeCount: _appState.unreadNoticeCount,
        onViewReviews: () => _openSeller(_appState.currentUserId),
        completedCount: _appState.completedCount,
        achievementAssetPath: _appState.achievementAssetPath,
        achievementBadgeCount: _appState.achievementBadgeCount,
        achievementLabel: _appState.achievementLabel,
        achievementRemainingToNext: _appState.achievementRemainingToNext,
        avatarPath: _appState.accountProfile?.avatarPath,
        avatarUrl: _appState.accountProfile?.avatarUrl,
        followingCount: _appState.followingCount,
        followerCount: _appState.followerCount,
        onEditName: _editProfileName,
        largePhotos: _largePhotos,
        onLayoutChanged: (value) async {
          setState(() => _largePhotos = value);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('1212_large_photos_v1', value);
        },
        onSignIn: _signIn,
        onChangeProfilePhoto: _changeProfilePhoto,
        onSignOut: () async {
          try {
            await _pushNotifications?.unregister();
          } catch (_) {}
          if (_backend?.enabled == true) await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          setState(_appState.signOut);
          _saveAuth();
          if (_backend?.enabled == true) _startCloudListeners(_backend!);
        },
      ),
    ];

    return Scaffold(
      body: SoftBackground(
          child: Stack(fit: StackFit.expand, children: [
        Offstage(
            offstage: _index != 2,
            child: TickerMode(enabled: _index == 2, child: pages[2])),
        if (_index != 2) pages[_index],
      ])),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) {
          if ((value == 2 || value == 3) && !_requireSignIn()) return;
          FocusScope.of(context).unfocus();
          setState(() => _index = value);
        },
        backgroundColor: Colors.white,
        indicatorColor: AppColors.headerBlue,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: t('首頁', 'Home', '首页')),
          NavigationDestination(
              icon: const Icon(Icons.search), label: t('搜尋', 'Search', '搜索')),
          NavigationDestination(
              icon: const Icon(Icons.add_circle_outline),
              selectedIcon: const Icon(Icons.add_circle),
              label: t('刊登', 'Post', '刊登')),
          NavigationDestination(
              icon: Badge.count(
                  count: _appState.unreadMessageCount,
                  isLabelVisible: _appState.unreadMessageCount > 0,
                  child: const Icon(Icons.chat_bubble_outline)),
              selectedIcon: Badge.count(
                  count: _appState.unreadMessageCount,
                  isLabelVisible: _appState.unreadMessageCount > 0,
                  child: const Icon(Icons.chat_bubble)),
              label: t('訊息', 'Messages', '消息')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: t('我的', 'Me', '我的')),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Scaffold(
            backgroundColor: Colors.transparent,
            body: SoftBackground(child: page))));
  }
}

class SoftBackground extends StatelessWidget {
  const SoftBackground({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColors.pageGradient,
      ),
      child: Material(
        type: MaterialType.transparency,
        textStyle: Theme.of(context).textTheme.bodyMedium!.copyWith(
              color: AppColors.ink,
              decoration: TextDecoration.none,
            ),
        child: SafeArea(child: child),
      ),
    );
  }
}

class BrandedHeader extends StatelessWidget {
  const BrandedHeader({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          gradient: AppColors.headerGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        child: child,
      );
}

class HomePage extends StatelessWidget {
  const HomePage(
      {required this.items,
      this.largePhotos = true,
      required this.swapOnly,
      required this.childAgeRange,
      required this.language,
      required this.onToggleFavorite,
      required this.onOpenItem,
      required this.onOpenSearch,
      required this.onQuickPublish,
      required this.onOpenSwapItems,
      required this.onOpenChildAge,
      super.key});
  final List<BabyItem> items;
  final bool swapOnly;
  final bool largePhotos;
  final String childAgeRange;
  final String language;
  final ValueChanged<BabyItem> onToggleFavorite;
  final ValueChanged<BabyItem> onOpenItem;
  final VoidCallback onOpenSearch;
  final VoidCallback onQuickPublish;
  final VoidCallback onOpenSwapItems;
  final VoidCallback onOpenChildAge;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    final actions = LayoutBuilder(builder: (context, constraints) {
      final buttons = [
        FilledButton.icon(
            onPressed: onQuickPublish,
            icon: const Icon(Icons.add),
            label: Text(t('刊登物品', 'Post item', '刊登物品'))),
        OutlinedButton.icon(
            onPressed: onOpenSwapItems,
            icon: const Icon(Icons.swap_horiz),
            style:
                OutlinedButton.styleFrom(backgroundColor: AppColors.softPink),
            label: Text(swapOnly
                ? t('查看全部', 'All items', '查看全部')
                : t('查看交換', 'Swap items', '查看交换'))),
      ];
      if (MediaQuery.textScalerOf(context).scale(16) > 23) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [buttons[0], const SizedBox(height: 8), buttons[1]]);
      }
      return IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: buttons[0]),
        const SizedBox(width: 12),
        Expanded(child: buttons[1])
      ]));
    });
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        BrandedHeader(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Image.asset('assets/images/logo_1212_cutout.png',
              key: const ValueKey('home-brand-logo'),
              height: 40,
              width: 110,
              fit: BoxFit.contain),
          const SizedBox(height: 12),
          if (childAgeRange.isNotEmpty) ...[
            AgeRecommendationPill(
                text: t('適合年齡：$childAgeRange', 'Age: ${t.value(childAgeRange)}',
                    '适合年龄：$childAgeRange'),
                onTap: onOpenChildAge),
            const SizedBox(height: 12),
          ],
          actions,
        ])),
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(swapOnly
                      ? t('可交換好物', 'Swap items', '可交换好物')
                      : t('精選好物', 'Selected for you', '精选好物')),
                  const SizedBox(height: 12),
                  if (largePhotos)
                    LayoutBuilder(
                        builder: (context, constraints) => Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: items
                                .map((item) => SizedBox(
                                      width: MediaQuery.textScalerOf(context)
                                                  .scale(16) >
                                              24
                                          ? constraints.maxWidth
                                          : (constraints.maxWidth - 12) / 2,
                                      child: ItemPhotoCard(
                                          item: item,
                                          language: language,
                                          onTap: () => onOpenItem(item),
                                          onFavorite: () =>
                                              onToggleFavorite(item)),
                                    ))
                                .toList()))
                  else
                    ...items.map((item) => ItemTile(
                        language: language,
                        title: item.title,
                        meta: item.meta,
                        status: item.statusLabel,
                        trust: item.trustLine,
                        sampleColor: item.sampleColor,
                        sampleIcon: item.sampleIcon,
                        photoPath: item.primaryPhotoPath,
                        isFavorite: item.isFavorite,
                        onToggleFavorite: () => onToggleFavorite(item),
                        onTap: () => onOpenItem(item))),
                ])),
      ],
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage(
      {this.savedSearches = const [],
      this.onSaveSearches,
      this.onSearchPerformed,
      required this.items,
      required this.language,
      required this.onToggleFavorite,
      required this.onOpenItem,
      required this.onShowAll,
      required this.onShowSwap,
      super.key});
  final List<SavedSearch> savedSearches;
  final ValueChanged<List<SavedSearch>>? onSaveSearches;
  final ValueChanged<SavedSearch>? onSearchPerformed;
  final List<BabyItem> items;
  final String language;
  final ValueChanged<BabyItem> onToggleFavorite;
  final ValueChanged<BabyItem> onOpenItem;
  final VoidCallback onShowAll;
  final VoidCallback onShowSwap;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final SearchController _searchController = SearchController();
  final Set<TradeType> _tradeFilters = {};
  final Set<String> _ageFilters = {};
  final Set<String> _categoryFilters = {};
  String? _regionFilter;
  String? _stationFilter;
  String _query = '';
  bool _showSuggestions = false;
  String _sort = '最近刊登';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  SavedSearch _searchSnapshot() => SavedSearch(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      query: _query.trim(),
      sort: _sort,
      trades: _tradeFilters.map((v) => v.name).toList(),
      ages: _ageFilters.toList(),
      categories: _categoryFilters.toList(),
      region: _regionFilter,
      station: _stationFilter,
      createdAt: DateTime.now().toUtc(),
      regionStations: kMtrStationsByRegion[_regionFilter] ?? const []);
  void _rememberSearch() {
    final search = _searchSnapshot();
    if (search.query.isNotEmpty ||
        search.trades.isNotEmpty ||
        search.ages.isNotEmpty ||
        search.categories.isNotEmpty ||
        search.region != null ||
        search.station != null) {
      widget.onSearchPerformed?.call(search);
    }
  }

  bool get _isBookmarked => widget.savedSearches
      .any((v) => searchSignature(v) == searchSignature(_searchSnapshot()));

  void _bookmark() {
    if (!_hasSearchCriteria) return;
    final snapshot = _searchSnapshot();
    final signature = searchSignature(snapshot);
    final rest =
        widget.savedSearches.where((v) => searchSignature(v) != signature);
    if (_isBookmarked) {
      widget.onSaveSearches?.call(rest.toList());
      return;
    }
    if (rest.length >= 20) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppText(widget.language)(
              '已儲存 20 個搜尋。請先移除一個，再儲存新搜尋。',
              'You have 20 saved searches. Remove one before saving another.',
              '已保存 20 个搜索，请先移除一个再保存新搜索。'))));
      return;
    }
    widget.onSaveSearches?.call([snapshot, ...rest]);
  }

  void _restoreSearch(SavedSearch saved) {
    widget.onShowAll();
    setState(() {
      _query = saved.query;
      _searchController.text = saved.query;
      _sort = const ['最近刊登', '價錢低至高', '價錢高至低', '免費／交換優先'].contains(saved.sort)
          ? saved.sort
          : '最近刊登';
      _tradeFilters
        ..clear()
        ..addAll(TradeType.values.where((v) => saved.trades.contains(v.name)));
      _ageFilters
        ..clear()
        ..addAll(saved.ages);
      _categoryFilters
        ..clear()
        ..addAll(saved.categories);
      _regionFilter = saved.region;
      _stationFilter = saved.station;
      _showSuggestions = false;
    });
    _rememberSearch();
    FocusScope.of(context).unfocus();
  }

  String _savedLabel(SavedSearch saved) {
    final t = AppText(widget.language);
    return [
      if (saved.query.isNotEmpty) saved.query,
      ...saved.categories.map(t.value),
      ...saved.ages.map(t.value),
      ...saved.trades.map((v) =>
          t.value(switch (v) { 'swap' => '可交換', 'free' => '免費', _ => '出售' })),
      if (saved.station != null)
        t.value('${saved.station}站')
      else if (saved.region != null)
        t.value(saved.region!)
    ].join(' · ');
  }

  bool get _hasSearchCriteria =>
      _query.isNotEmpty ||
      _tradeFilters.isNotEmpty ||
      _ageFilters.isNotEmpty ||
      _categoryFilters.isNotEmpty ||
      _regionFilter != null ||
      _stationFilter != null;

  List<BabyItem> get _filteredItems {
    if (!_hasSearchCriteria) return [];
    final items = widget.items.where((item) {
      if (_query.isNotEmpty && !_matchesQuery(item, _query)) return false;
      if (_tradeFilters.isNotEmpty && !_tradeFilters.contains(item.tradeType)) {
        return false;
      }
      if (_ageFilters.isNotEmpty && !_ageFilters.contains(item.ageRange)) {
        return false;
      }
      if (_categoryFilters.isNotEmpty &&
          !_categoryFilters.contains(item.category)) {
        return false;
      }
      if (_regionFilter != null) {
        final stations = kMtrStationsByRegion[_regionFilter] ?? const [];
        if (!stations.any(item.effectiveMeetingStations.contains)) {
          return false;
        }
      }
      if (_stationFilter != null &&
          !item.effectiveMeetingStations.contains(_stationFilter)) {
        return false;
      }
      return true;
    }).toList();
    items.sort((a, b) => switch (_sort) {
          _ when a.isBoosted != b.isBoosted => a.isBoosted ? -1 : 1,
          '最近刊登' => comparePublicationNewest(a, b),
          '價錢低至高' => (a.price ?? 0).compareTo(b.price ?? 0),
          '價錢高至低' => (b.price ?? 0).compareTo(a.price ?? 0),
          '免費／交換優先' =>
            _tradeRank(a.tradeType).compareTo(_tradeRank(b.tradeType)),
          _ => 0,
        });
    return items;
  }

  int _tradeRank(TradeType type) => switch (type) {
        TradeType.free => 0,
        TradeType.swap => 1,
        TradeType.sale => 2,
      };

  List<String> get _suggestions {
    if (_query.isEmpty) return const [];
    final options = <String>{
      for (final item in widget.items) ...[
        item.title,
        item.category,
        item.ageRange,
        item.locationLabel,
      ],
      ...kCategories,
      ...kAgeRanges,
    };
    return options
        .where((option) =>
            option.toLowerCase().contains(_query.toLowerCase()) ||
            AppText(widget.language)
                .value(option)
                .toLowerCase()
                .contains(_query.toLowerCase()))
        .take(3)
        .toList(growable: false);
  }

  bool _matchesQuery(BabyItem item, String query) {
    final needle = query.toLowerCase();
    return [
      item.title,
      item.category,
      item.ageRange,
      item.condition,
      item.locationLabel,
      item.cleanliness,
      item.swapWish ?? '',
    ].any((value) =>
        value.toLowerCase().contains(needle) ||
        AppText(widget.language).value(value).toLowerCase().contains(needle));
  }

  String get _filterSummary {
    final t = AppText(widget.language);
    final count = _tradeFilters.length +
        _ageFilters.length +
        _categoryFilters.length +
        (_regionFilter == null ? 0 : 1) +
        (_stationFilter == null ? 0 : 1);
    return count == 0
        ? t('全部', 'All', '全部')
        : t('已選 $count 項', '$count selected', '已选 $count 项');
  }

  String get _selectedFilterText {
    final t = AppText(widget.language);
    final labels = [
      for (final type in _tradeFilters) _tradeLabel(type),
      ..._ageFilters.map(t.value),
      ..._categoryFilters.map(t.value),
      if (_regionFilter != null) t.value(_regionFilter!),
      if (_stationFilter != null) t.value('$_stationFilter站'),
    ];
    return labels.isEmpty ? t('全部物品', 'All items', '全部物品') : labels.join(' · ');
  }

  String _tradeLabel(TradeType type) => switch (type) {
        TradeType.free => AppText(widget.language).value('免費'),
        TradeType.sale => AppText(widget.language).value('出售'),
        TradeType.swap => AppText(widget.language).value('可交換'),
      };

  void _clearFilters() {
    setState(() {
      _tradeFilters.clear();
      _ageFilters.clear();
      _categoryFilters.clear();
      _regionFilter = null;
      _stationFilter = null;
    });
    widget.onShowAll();
  }

  Future<void> _openFilters() async {
    final t = AppText(widget.language);
    final trades = {..._tradeFilters};
    final ages = {..._ageFilters};
    final categories = {..._categoryFilters};
    var region = _regionFilter;
    var station = _stationFilter;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.72,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        SectionTitle(t('篩選', 'Filters', '筛选')),
                        const SizedBox(height: 12),
                        FilterGroup<TradeType>(
                          title: t('方式', 'Type', '方式'),
                          values: const {
                            TradeType.free: '免費',
                            TradeType.sale: '出售',
                            TradeType.swap: '可交換',
                          },
                          selected: trades,
                          language: widget.language,
                          onToggle: (value) => setSheetState(() {
                            trades.contains(value)
                                ? trades.remove(value)
                                : trades.add(value);
                          }),
                        ),
                        FilterGroup<String>(
                          title: t('地區', 'Region', '地区'),
                          values: {
                            for (final region in kMtrStationsByRegion.keys)
                              region: region
                          },
                          selected: {if (region != null) region!},
                          language: widget.language,
                          onToggle: (value) => setSheetState(() {
                            region = region == value ? null : value;
                            station = null;
                          }),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.train_outlined,
                              color: AppColors.purpleInk),
                          title: Text(t('港鐵站', 'MTR station', '港铁站')),
                          subtitle: Text(station == null
                              ? t('撳入去選擇指定港鐵站', 'Choose a station', '点入选择指定港铁站')
                              : t.value('${station!}站')),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: region == null
                              ? null
                              : () async {
                                  final picked =
                                      await showModalBottomSheet<String>(
                                    context: context,
                                    showDragHandle: true,
                                    isScrollControlled: true,
                                    builder: (stationContext) {
                                      var stationQuery = '';
                                      final options =
                                          kMtrStationsByRegion[region]!;
                                      return StatefulBuilder(
                                        builder:
                                            (stationContext, setStationState) {
                                          final filteredOptions = options
                                              .where((option) =>
                                                  ('$option ${t.value('$option站')}')
                                                      .toLowerCase()
                                                      .contains(stationQuery
                                                          .trim()
                                                          .toLowerCase()))
                                              .toList();
                                          return SafeArea(
                                            child: SizedBox(
                                              height: MediaQuery.sizeOf(context)
                                                      .height *
                                                  0.7,
                                              child: Column(
                                                children: [
                                                  ListTile(
                                                      title: Text(t(
                                                          '選擇港鐵站',
                                                          'Choose an MTR station',
                                                          '选择港铁站'))),
                                                  Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 16),
                                                    child: TextField(
                                                      decoration:
                                                          InputDecoration(
                                                        prefixIcon: const Icon(
                                                            Icons.search),
                                                        hintText: t(
                                                            '搜尋港鐵站',
                                                            'Search stations',
                                                            '搜索港铁站'),
                                                        border:
                                                            const OutlineInputBorder(),
                                                      ),
                                                      onChanged: (value) =>
                                                          setStationState(() =>
                                                              stationQuery =
                                                                  value),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Expanded(
                                                    child: ListView(
                                                      children: [
                                                        for (final option
                                                            in filteredOptions)
                                                          ListTile(
                                                            title: Text(t.value(
                                                                '$option站')),
                                                            onTap: () =>
                                                                Navigator.pop(
                                                                    stationContext,
                                                                    option),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                  if (picked == null) return;
                                  setSheetState(() => station = picked);
                                },
                        ),
                        FilterGroup<String>(
                          title: t('年齡', 'Age', '年龄'),
                          values: {for (final age in kAgeRanges) age: age},
                          selected: ages,
                          language: widget.language,
                          onToggle: (value) => setSheetState(() {
                            ages.contains(value)
                                ? ages.remove(value)
                                : ages.add(value);
                          }),
                        ),
                        FilterGroup<String>(
                          title: t('類別', 'Category', '类别'),
                          values: {
                            for (final category in kCategories)
                              category: category
                          },
                          selected: categories,
                          language: widget.language,
                          onToggle: (value) => setSheetState(() {
                            categories.contains(value)
                                ? categories.remove(value)
                                : categories.add(value);
                          }),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(t('清除', 'Clear', '清除')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(t('套用篩選', 'Apply filters', '应用筛选')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (applied == true) {
      setState(() {
        _tradeFilters
          ..clear()
          ..addAll(trades);
        _ageFilters
          ..clear()
          ..addAll(ages);
        _categoryFilters
          ..clear()
          ..addAll(categories);
        _regionFilter = region;
        _stationFilter = station;
      });
      _rememberSearch();
      if (_tradeFilters.contains(TradeType.swap)) widget.onShowSwap();
    } else if (applied == false) {
      _clearFilters();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    const sortOptions = ['最近刊登', '價錢低至高', '價錢高至低', '免費／交換優先'];
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        BrandedHeader(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              SectionTitle(t('搜尋', 'Search', '搜索')),
              const SizedBox(height: 12),
              SearchBar(
                controller: _searchController,
                leading: const Icon(Icons.search),
                trailing: [
                  IconButton(
                      key: const ValueKey('save-search'),
                      tooltip: _isBookmarked
                          ? t('取消儲存搜尋', 'Remove saved search', '取消保存搜索')
                          : t('儲存搜尋', 'Save search', '保存搜索'),
                      onPressed:
                          _hasSearchCriteria && widget.onSaveSearches != null
                              ? _bookmark
                              : null,
                      icon: Icon(
                          _isBookmarked
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: _isBookmarked ? AppColors.action : null))
                ],
                hintText: t('搜尋玩具、BB 車、床仔...',
                    'Search toys, strollers, cots...', '搜索玩具、BB 车、婴儿床...'),
                onChanged: (value) => setState(() {
                  _query = value.trim();
                  _showSuggestions = true;
                }),
                onSubmitted: (_) {
                  setState(() => _showSuggestions = false);
                  _rememberSearch();
                },
              ),
            ])),
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.savedSearches.isNotEmpty) ...[
                    Text(t('已儲存搜尋', 'Saved searches', '已保存搜索'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    for (final saved in widget.savedSearches)
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.star_rounded,
                              color: AppColors.action),
                          title: Text(_savedLabel(saved),
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text(t.value(saved.sort)),
                          onTap: () => _restoreSearch(saved),
                          trailing: IconButton(
                              tooltip: t('移除搜尋', 'Remove search', '移除搜索'),
                              icon: const Icon(Icons.close),
                              onPressed: () => widget.onSaveSearches?.call(
                                  widget.savedSearches
                                      .where((v) => v.id != saved.id)
                                      .toList()))),
                  ],
                  if (_showSuggestions && _suggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 10, 12, 0),
                                  child: Text(t('搜尋建議', 'Suggestions', '搜索建议'),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.muted))),
                              for (final suggestion in _suggestions)
                                ListTile(
                                  dense: true,
                                  minTileHeight: 44,
                                  leading: const Icon(Icons.search, size: 18),
                                  title: Text(t.value(suggestion),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  onTap: () {
                                    setState(() {
                                      _query = suggestion;
                                      _searchController.text =
                                          t.value(suggestion);
                                      _showSuggestions = false;
                                    });
                                    _rememberSearch();
                                    FocusScope.of(context).unfocus();
                                  },
                                ),
                            ])),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 68 +
                              (MediaQuery.textScalerOf(context).scale(15) -
                                      15) *
                                  2,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.softPurple),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.sort,
                                  color: AppColors.muted, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(t('排序', 'Sort', '排序'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12)),
                                    DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isExpanded: true,
                                        value: _sort,
                                        isDense: true,
                                        icon: const Icon(
                                            Icons.keyboard_arrow_down,
                                            color: AppColors.muted,
                                            size: 20),
                                        items: [
                                          for (final option in sortOptions)
                                            DropdownMenuItem(
                                              value: option,
                                              child: Text(t.value(option),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 15)),
                                            ),
                                        ],
                                        onChanged: (value) => setState(
                                            () => _sort = value ?? _sort),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: _openFilters,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            height: 68 +
                                (MediaQuery.textScalerOf(context).scale(15) -
                                        15) *
                                    2,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.softPurple),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.tune,
                                    color: AppColors.purpleInk, size: 20),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(t('篩選', 'Filter', '筛选'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: AppColors.muted,
                                              fontSize: 12)),
                                      Text(_filterSummary,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 15)),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down,
                                    color: AppColors.muted, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_hasSearchCriteria)
                    Row(children: [
                      Expanded(
                          child: Text(
                              t(
                                  '${_filteredItems.length} 件相符物品',
                                  '${_filteredItems.length} matching items',
                                  '${_filteredItems.length} 件相符物品'),
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.muted))),
                      if (_filterSummary != t('全部', 'All', '全部'))
                        TextButton(
                            onPressed: _clearFilters,
                            child: Text(t('清除篩選', 'Clear filters', '清除筛选'))),
                    ]),
                  if (_filterSummary != t('全部', 'All', '全部'))
                    Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_selectedFilterText,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.muted))),
                  const SizedBox(height: 8),
                  if (!_hasSearchCriteria)
                    CardBlock(
                        child: Text(t(
                            '輸入關鍵字，或選擇篩選條件開始搜尋。',
                            'Enter a keyword or choose filters to start searching.',
                            '输入关键词或选择筛选条件开始搜索。')))
                  else if (_filteredItems.isEmpty)
                    CardBlock(
                      child: Text(
                          t('暫時冇相符物品', 'No matching items yet', '暂时没有相符物品'),
                          style: const TextStyle(color: AppColors.muted)),
                    )
                  else
                    ..._filteredItems.map(
                      (item) => ItemTile(
                        language: widget.language,
                        title: item.title,
                        meta: item.meta,
                        status: item.statusLabel,
                        trust: item.trustLine,
                        sampleColor: item.sampleColor,
                        sampleIcon: item.sampleIcon,
                        photoPath: item.primaryPhotoPath,
                        isFavorite: item.isFavorite,
                        onToggleFavorite: () => widget.onToggleFavorite(item),
                        onTap: () => widget.onOpenItem(item),
                      ),
                    ),
                ])),
      ],
    );
  }
}

String _listingDraftKey(String uid) => '1212_unpublished_listing_v1:$uid';

class PublishPage extends StatefulWidget {
  const PublishPage(
      {required this.language,
      required this.canUseFreeBoost,
      this.boostCredits = 0,
      required this.onPreview,
      this.initialItem,
      this.draftAccountId,
      this.onSaveEdit,
      super.key});
  final String language;
  final bool canUseFreeBoost;
  final int boostCredits;
  final ValueChanged<DraftListing> onPreview;
  final BabyItem? initialItem;
  final String? draftAccountId;
  final Future<void> Function(DraftListing draft)? onSaveEdit;

  @override
  State<PublishPage> createState() => _PublishPageState();
}

class _PublishPageState extends State<PublishPage> {
  String _category = '';
  String _tradeType = '免費送贈';
  String _condition = '';
  String _handover = '面交';
  List<String> _meetingStations = [];
  String _ageRange = '';
  String _cleanliness = '';
  bool _hygieneConfirmed = false;
  String _swapWishCategory = '玩具';
  bool _isBoosted = false;
  bool _smartSuggestionApplied = false;
  bool _recognizingPhoto = false;
  ProductSuggestion? _photoSuggestion;
  String _recognizedText = '';
  String? _photoRecognitionStatus;
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _photos = [];
  late final TextEditingController _titleController;
  late final TextEditingController _priceController;
  late final TextEditingController _swapWishController;
  late final TextEditingController _descriptionController;

  SharedPreferences? _draftPreferences;
  bool _draftLoading = false;
  bool _draftRestored = false;
  bool _draftWriteFailed = false;
  bool _resettingDraft = false;
  int _draftWriteRevision = 0;
  int _photoSelectionRevision = 0;

  bool get _isHygieneCategory => kHygieneCategories.contains(_category);
  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    if (item != null) {
      _category = item.category;
      _tradeType = switch (item.tradeType) {
        TradeType.sale => '出售',
        TradeType.swap => '以物易物',
        TradeType.free => '免費送贈',
      };
      _condition = item.condition;
      _ageRange = item.ageRange;
      _cleanliness = item.cleanliness;
      _isBoosted = item.isBoosted;
      _photos.addAll(item.photoPaths.map((path) => XFile(path)));
      if (item.effectiveMeetingStations.isNotEmpty) {
        _handover = '面交';
        _meetingStations = item.effectiveMeetingStations.toList();
      } else {
        _handover = item.station;
      }
      final swapParts = _splitSwapWish(item.swapWish);
      _swapWishCategory = swapParts.$1;
      _swapWishController = TextEditingController(text: swapParts.$2);
    } else {
      _swapWishController = TextEditingController();
    }
    _titleController = TextEditingController(text: item?.title ?? '');
    _priceController =
        TextEditingController(text: item?.price?.toString() ?? '');
    _descriptionController =
        TextEditingController(text: item?.description ?? '');
    _syncHygieneRule();
    if (!_isEditing && widget.draftAccountId != null) {
      _draftLoading = true;
      unawaited(_restoreDraft(widget.draftAccountId!));
    }
  }

  Future<void> _restoreDraft(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      _draftPreferences = prefs;
      final raw = prefs.getString(_listingDraftKey(uid));
      if (raw == null) return;
      final draft = jsonDecode(raw) as Map<String, dynamic>;
      String text(String key, [String fallback = '']) =>
          draft[key] is String ? draft[key] as String : fallback;
      Iterable<String> strings(String key) =>
          (draft[key] is List ? draft[key] as List : const [])
              .whereType<String>();
      _titleController.text = text('title');
      _priceController.text = text('price');
      _swapWishController.text = text('swapWish');
      _descriptionController.text = text('description');
      _category = text('category');
      _condition = text('condition');
      _ageRange = text('ageRange');
      _cleanliness = text('cleanliness');
      _tradeType = text('tradeType', '免費送贈');
      _handover = text('handover', '面交');
      _swapWishCategory = text('swapWishCategory', '玩具');
      _meetingStations = strings('meetingStations').toList();
      _hygieneConfirmed = draft['hygieneConfirmed'] == true;
      _isBoosted = draft['isBoosted'] == true;
      _photos.addAll(strings('photos').take(5).map((path) => XFile(path)));
      _syncHygieneRule();
      _draftRestored = true;
    } catch (_) {
      _draftWriteFailed = true;
    } finally {
      if (mounted) {
        _titleController.addListener(_saveDraft);
        _priceController.addListener(_saveDraft);
        _swapWishController.addListener(_saveDraft);
        _descriptionController.addListener(_saveDraft);
        setState(() => _draftLoading = false);
      }
    }
  }

  void _updateDraft(VoidCallback update) {
    setState(update);
    _saveDraft();
  }

  void _saveDraft() {
    if (_draftPreferences == null || _resettingDraft) return;
    final snapshot = jsonEncode({
      'title': _titleController.text,
      'price': _priceController.text,
      'swapWish': _swapWishController.text,
      'description': _descriptionController.text,
      'category': _category,
      'condition': _condition,
      'ageRange': _ageRange,
      'cleanliness': _cleanliness,
      'tradeType': _tradeType,
      'handover': _handover,
      'swapWishCategory': _swapWishCategory,
      'meetingStations': _meetingStations,
      'hygieneConfirmed': _hygieneConfirmed,
      'isBoosted': _isBoosted,
      'photos': _photos.map((photo) => photo.path).toList(),
    });
    unawaited(_writeDraft(snapshot));
  }

  Future<void> _writeDraft(String? snapshot) async {
    final prefs = _draftPreferences;
    final uid = widget.draftAccountId;
    if (prefs == null || uid == null) return;
    final revision = ++_draftWriteRevision;
    final key = _listingDraftKey(uid);
    var saved = false;
    try {
      saved = snapshot == null
          ? await prefs.remove(key)
          : await prefs.setString(key, snapshot);
    } catch (_) {
      // Keep the form available so the user can continue editing.
    }
    if (mounted &&
        revision == _draftWriteRevision &&
        _draftWriteFailed == saved) {
      setState(() => _draftWriteFailed = !saved);
    }
  }

  (String, String) _splitSwapWish(String? swapWish) {
    if (swapWish == null || swapWish.isEmpty) return ('玩具', '');
    final cleaned = swapWish.replaceFirst('想換', '');
    final parts = cleaned.split('：');
    if (parts.length >= 2 && kCategories.contains(parts.first)) {
      return (parts.first, parts.sublist(1).join('：'));
    }
    return ('玩具', cleaned);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _swapWishController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _syncHygieneRule() {
    if (_isHygieneCategory) {
      _condition = '全新未拆';
      _cleanliness = '全新未拆';
    }
  }

  Future<void> _discardDraft() async {
    final t = AppText(widget.language);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(t('清除未刊登草稿？', 'Discard this draft?', '清除未发布草稿？')),
                content: Text(t(
                    '未刊登嘅文字同相片選擇會清空。',
                    'This clears the unpublished text and selected photos.',
                    '未发布的文字和照片选择会清空。')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('繼續編輯', 'Keep editing', '继续编辑'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('清除草稿', 'Discard draft', '清除草稿'))),
                ]));
    if (confirmed != true || !mounted) return;
    _photoSelectionRevision++;
    _resettingDraft = true;
    setState(() {
      _draftRestored = false;
      _titleController.clear();
      _priceController.clear();
      _descriptionController.clear();
      _swapWishController.clear();
      _photos.clear();
      _category = _condition = _ageRange = _cleanliness = '';
      _tradeType = '免費送贈';
      _handover = '面交';
      _meetingStations = [];
      _swapWishCategory = '玩具';
      _isBoosted = _hygieneConfirmed = _smartSuggestionApplied = false;
      _photoSuggestion = null;
      _recognizedText = '';
      _photoRecognitionStatus = null;
    });
    _resettingDraft = false;
    await _writeDraft(null);
  }

  Future<void> _pickPhoto() async {
    await _addPhoto(ImageSource.gallery);
  }

  Future<void> _takePhoto() async {
    await _addPhoto(ImageSource.camera);
  }

  Future<void> _addPhoto(ImageSource source) async {
    if (_photos.length >= 5) return;
    final revision = _photoSelectionRevision;
    try {
      final photo = await _picker.pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (photo == null || !mounted || revision != _photoSelectionRevision) {
        return;
      }
      final saved = await _savePickedPhoto(photo);
      if (!mounted ||
          revision != _photoSelectionRevision ||
          _photos.length >= 5) {
        await File(saved.path).delete();
        return;
      }
      _updateDraft(() => _photos.add(saved));
      if (!_isEditing && _photos.length == 1) {
        await _recognizeAndSuggest(saved);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppText(widget.language).value('未能加入相片，請再試一次。'))),
      );
    }
  }

  Future<XFile> _savePickedPhoto(XFile photo) async {
    final folder = await getApplicationDocumentsDirectory();
    final name = '1212_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final uid = widget.draftAccountId;
    final directory = uid == null
        ? folder
        : await Directory('${folder.path}/listing_draft_photos/$uid')
            .create(recursive: true);
    final savedPath = '${directory.path}/$name';
    await File(photo.path).copy(savedPath);
    return XFile(savedPath);
  }

  Future<void> _recognizeAndSuggest(XFile photo) async {
    if (_recognizingPhoto) return;
    final t = AppText(widget.language);
    setState(() {
      _recognizingPhoto = true;
      _photoRecognitionStatus = null;
      _photoSuggestion = null;
      _recognizedText = '';
      _smartSuggestionApplied = false;
    });
    try {
      final labels = await recognizePhotoLabels(photo.path);
      final suggestion = suggestFromImageLabels(labels);
      if (!mounted || !_photos.any((item) => item.path == photo.path)) return;
      _updateDraft(() {
        _photoSuggestion = suggestion;
        _recognizedText = recognizedPhotoText(labels);
        _smartSuggestionApplied = suggestion != null &&
            !_isEditing &&
            !kHygieneCategories.contains(suggestion.category);
        if (suggestion != null &&
            !_isEditing &&
            !kHygieneCategories.contains(suggestion.category)) {
          _category = suggestion.category;
        }
      });
      if (suggestion == null) {
        _showPhotoHint(t(
            '相片未能可靠辨認物品，請自行選擇類別。',
            'Could not identify this item reliably. Choose the category manually.',
            '照片未能可靠识别物品，请自行选择类别。'));
      } else if (kHygieneCategories.contains(suggestion.category)) {
        _showPhotoHint(t(
            '可能係衛生用品；請自行確認全新未拆，再手動選擇類別。',
            'Possible hygiene item. Confirm it is unopened, then select its category.',
            '可能是卫生用品；请确认全新未拆，再手动选择类别。'));
      } else {
        _showPhotoHint(t(
            '已建議分類；辨識文字只供核對，其他資料請自行填寫。',
            'Category suggested. Check the extracted text and enter the other details yourself.',
            '已建议分类；识别文字仅供核对，其他资料请自行填写。'));
      }
    } catch (_) {
      if (mounted) {
        _showPhotoHint(t(
            '相片辨識未能完成，請手動填寫刊登資料。',
            'Photo scanning failed. Retry or enter the listing details manually.',
            '照片识别未能完成，请手动填写刊登资料。'));
      }
    } finally {
      if (mounted) setState(() => _recognizingPhoto = false);
    }
  }

  void _showPhotoHint(String message) {
    setState(() => _photoRecognitionStatus = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _removePhoto(int index) {
    _updateDraft(() {
      _photos.removeAt(index);
      _photoSuggestion = null;
      _recognizedText = '';
      _photoRecognitionStatus = null;
      _smartSuggestionApplied = false;
    });
  }

  void _clearPhotos() {
    _updateDraft(() {
      _photos.clear();
      _photoSuggestion = null;
      _recognizedText = '';
      _photoRecognitionStatus = null;
      _smartSuggestionApplied = false;
    });
  }

  bool _validateBeforePreview(AppText t) {
    String? message;
    if (!_isEditing && _photos.isEmpty) {
      message =
          t('請先加入至少 1 張相片', 'Please add at least 1 photo', '请先加入至少 1 张相片');
    } else if (_titleController.text.trim().isEmpty) {
      message = t('請填寫標題', 'Please enter a title', '请填写标题');
    } else if (!kCategories.contains(_category)) {
      message = t('請選擇物品類別', 'Please choose a category', '请选择物品类别');
    } else if (_tradeType == '出售' &&
        ((int.tryParse(_priceController.text.trim()) ?? 0) <= 0)) {
      message = t('請填寫有效價錢', 'Please enter a valid price', '请填写有效价钱');
    } else if (_tradeType == '以物易物' &&
        _swapWishController.text.trim().isEmpty) {
      message =
          t('請填寫想換取嘅物品', 'Please enter what you want to swap for', '请填写想换取的物品');
    } else if (_condition.isEmpty) {
      message = t('請確認物品狀況', 'Please confirm the item condition', '请确认物品状况');
    } else if (!kAgeRanges.contains(_ageRange)) {
      message = t('請確認適合年齡', 'Please confirm the suitable age', '请确认适合年龄');
    } else if (_cleanliness.isEmpty) {
      message = t('請確認清潔狀態', 'Please confirm the cleanliness', '请确认清洁状态');
    } else if (_isHygieneCategory && !_hygieneConfirmed && !_isEditing) {
      message = t('請確認衛生用品全新未拆',
          'Please confirm the hygiene item is new and unopened', '请确认卫生用品全新未拆');
    } else if (_handover == '面交' && _meetingStations.isEmpty) {
      message = t('請選擇至少一個交收站', 'Please choose at least one meeting station',
          '请选择至少一个交收车站');
    } else if (_descriptionController.text.trim().isEmpty) {
      message = t('請簡單描述物品情況', 'Please describe the item briefly', '请简单描述物品情况');
    }
    if (message == null) return true;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    if (_draftLoading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (_isEditing)
          PageHeader(title: t('編輯刊登', 'Edit listing', '编辑刊登'))
        else
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                SectionTitle(t('刊登物品', 'Post item', '刊登物品')),
                TextButton(
                    onPressed: _recognizingPhoto ? null : _discardDraft,
                    child: Text(t('清除草稿', 'Discard draft', '清除草稿'))),
              ]),
        if (_draftRestored)
          Text(t(
              '已還原上次嘅草稿，可以繼續編輯或清除。',
              'Your draft is restored. Continue editing or discard it.',
              '已恢复上次的草稿，可以继续编辑或清除。')),
        if (_draftWriteFailed)
          Text(t(
              '未能讀取或儲存草稿，關閉 App 前請留意。',
              'The draft could not be loaded or saved. Check before closing the app.',
              '无法读取或保存草稿，请在关闭应用前留意。')),
        const SizedBox(height: 6),
        Text(
            t(
                '相片可協助分類及辨識文字；年齡、價錢及物品描述請自行填寫。',
                'Photos help with classification and text recognition. Enter the age, price and description yourself.',
                '照片可协助分类及识别文字；年龄、价格及物品描述请自行填写。'),
            style: const TextStyle(color: AppColors.muted)),
        const SizedBox(height: 12),
        PhotoFirstCard(
          language: widget.language,
          photoCount: _photos.length,
          previewPath: _photos.isEmpty ? null : _photos.first.path,
          onTap: _pickPhoto,
          onCamera: _takePhoto,
          onGallery: _pickPhoto,
          onRemove: _photos.isEmpty ? null : () => _removePhoto(0),
        ),
        const SizedBox(height: 8),
        PhotoSlots(
          language: widget.language,
          photos: _photos,
          onAddPhoto: _pickPhoto,
          onRemovePhoto: _removePhoto,
        ),
        if (_photos.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _clearPhotos,
              icon: const Icon(Icons.delete_outline),
              label: Text(t('清除相片', 'Clear photos', '清除相片')),
            ),
          ),
        if (_photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
              key: const ValueKey('scan-photo'),
              onPressed: _recognizingPhoto
                  ? null
                  : () => _recognizeAndSuggest(_photos.first),
              icon: const Icon(Icons.auto_awesome),
              label: Text(_recognizingPhoto
                  ? t('正在辨識相片…', 'Scanning photo…', '正在识别照片…')
                  : t('辨識分類及文字', 'Recognize category and text', '识别分类及文字'))),
          if (_photoRecognitionStatus != null)
            Text(t.value(_photoRecognitionStatus!),
                style: const TextStyle(color: AppColors.muted, fontSize: 14)),
        ],
        if (_recognizingPhoto)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          ),
        if (_photoSuggestion != null || _recognizedText.isNotEmpty) ...[
          const SizedBox(height: 12),
          SmartSuggestionCard(
            language: widget.language,
            category: _photoSuggestion?.category,
            recognizedText: _recognizedText,
            applied: _smartSuggestionApplied,
            onRefresh: _photos.isEmpty || _recognizingPhoto
                ? null
                : () => _recognizeAndSuggest(_photos.first),
          ),
        ],
        const SizedBox(height: 12),
        QuickStepLabel(
            step: '1', label: t('確認基本資料', 'Confirm basics', '确认基本资料')),
        AppTextField(
            label: t('標題 *', 'Title *', '标题 *'),
            hint: t('例如：VTech 益智學習桌', 'e.g. VTech learning table',
                '例如：VTech 益智学习桌'),
            controller: _titleController),
        OptionDropdown(
          language: widget.language,
          label: t('類別 *', 'Category *', '类别 *'),
          value: _category,
          values: kCategories,
          onChanged: (value) => _updateDraft(() {
            if (_isHygieneCategory && !kHygieneCategories.contains(value)) {
              _condition = _cleanliness = '';
            }
            _category = value;
            _hygieneConfirmed = false;
            _syncHygieneRule();
          }),
        ),
        if (_isHygieneCategory) HygieneNotice(language: widget.language),
        if (_isHygieneCategory && !_isEditing)
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _hygieneConfirmed,
              onChanged: (value) =>
                  _updateDraft(() => _hygieneConfirmed = value == true),
              title: Text(t('我確認物品全新未拆',
                  'I confirm this item is new and unopened', '我确认物品全新未拆'))),
        SegmentedField(
          language: widget.language,
          label: t('方式 *', 'Type *', '方式 *'),
          value: _tradeType,
          values: const ['免費送贈', '出售', '以物易物'],
          onChanged: (value) => _updateDraft(() => _tradeType = value),
        ),
        if (_tradeType == '出售')
          AppTextField(
              label: t('價錢 *', 'Price *', '价钱 *'),
              hint: t('輸入 HK\$ 金額', 'Enter HKD amount', '输入 HK\$ 金额'),
              controller: _priceController),
        if (_tradeType == '免費送贈') GiveawayHint(language: widget.language),
        if (_tradeType == '以物易物')
          SwapWishField(
            language: widget.language,
            category: _swapWishCategory,
            onCategoryChanged: (value) =>
                _updateDraft(() => _swapWishCategory = value),
            controller: _swapWishController,
          ),
        QuickStepLabel(
            step: '2',
            label: t('確認狀況同年齡', 'Confirm condition and age', '确认状况和年龄')),
        ConditionSelector(
          language: widget.language,
          value: _condition,
          lockedToNew: _isHygieneCategory,
          onChanged: (value) => _updateDraft(() => _condition = value),
        ),
        SelectableChoiceRow(
          language: widget.language,
          label: t('適合年齡 *', 'Suitable age *', '适合年龄 *'),
          values: kAgeRanges,
          value: _ageRange,
          onChanged: (value) => _updateDraft(() => _ageRange = value),
        ),
        SelectableChoiceRow(
          language: widget.language,
          label: t('清潔狀態 *', 'Cleanliness *', '清洁状态 *'),
          values: _isHygieneCategory
              ? const ['全新未拆']
              : const ['已清潔', '需自行清潔', '全新未拆'],
          value: _cleanliness,
          onChanged: (value) => _updateDraft(() => _cleanliness = value),
        ),
        QuickStepLabel(step: '3', label: t('確認交收', 'Confirm handover', '确认交收')),
        ChoiceSelectionField(
          language: widget.language,
          label: t('交收方式 *', 'Handover method *', '交收方式 *'),
          value: _handover,
          values: const ['上門收取', '面交', '速遞到付'],
          onChanged: (value) => _updateDraft(() => _handover = value),
        ),
        if (_handover == '面交')
          MultiStationSelector(
              language: widget.language,
              value: _meetingStations,
              onChanged: (value) =>
                  _updateDraft(() => _meetingStations = value)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(widget.boostCredits > 0
              ? t('使用贈送置頂', 'Use a gift boost', '使用赠送置顶')
              : t('免費置頂（每個帳戶一次）', 'One free boost per account',
                  '免费置顶（每个账户一次）')),
          subtitle: Text(
            widget.boostCredits > 0
                ? t(
                    '可用贈送名額：${widget.boostCredits}。每次使用會扣除一次；目前每個帳戶同時只置頂一件。',
                    '${widget.boostCredits} gift boost(s) available. One credit is used per boost; one listing can be boosted at a time.',
                    '可用赠送名额：${widget.boostCredits}，每次使用扣除一次，目前每个账户同时只置顶一件。')
                : widget.canUseFreeBoost
                    ? t(
                        '每個帳戶只可免費使用一次，售出或刪除後不會重置。',
                        'One free use per account. Selling or deleting the item does not reset it.',
                        '每个账户仅可免费使用一次，售出或删除后不会重置。')
                    : t(
                        '你已使用一次免費置頂；其他刊登不能再次免費置頂。',
                        'Your free boost has been used. Another listing cannot be boosted for free.',
                        '你已使用一次免费置顶；其他刊登不能再次免费置顶。'),
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          value: _isBoosted && widget.canUseFreeBoost,
          onChanged: widget.canUseFreeBoost
              ? (value) => _updateDraft(() => _isBoosted = value)
              : null,
        ),
        AppTextField(
            label: t('描述 *', 'Description *', '描述 *'),
            hint: t('簡單講物品情況', 'Briefly describe item condition', '简单说明物品情况'),
            controller: _descriptionController),
        const SizedBox(height: 12),
        const SizedBox(height: 16),
        PrimaryButton(
            label: _isEditing
                ? t('保存修改', 'Save changes', '保存修改')
                : t('確認並預覽', 'Confirm and preview', '确认并预览'),
            icon: Icons.check_circle_outline,
            onPressed: () {
              if (!_validateBeforePreview(t)) return;
              final saveEdit = widget.onSaveEdit;
              if (saveEdit == null) {
                widget.onPreview(_draft);
              } else {
                saveEdit(_draft);
              }
            }),
      ],
    );
  }

  DraftListing get _draft {
    final tradeType = switch (_tradeType) {
      '出售' => TradeType.sale,
      '以物易物' => TradeType.swap,
      _ => TradeType.free,
    };
    return DraftListing(
      title: _titleController.text.trim(),
      category: _category,
      tradeType: tradeType,
      condition: _condition,
      handover: _handover,
      station: _meetingStations.firstOrNull ?? '',
      meetingStations: _handover == '面交' ? List.of(_meetingStations) : const [],
      description: _descriptionController.text.trim(),
      photoPaths: _photos.map((photo) => photo.path).toList(),
      ageRange: _ageRange,
      cleanliness: _cleanliness,
      isBoosted: _isBoosted,
      price: int.tryParse(_priceController.text.trim()),
      swapWish: tradeType == TradeType.swap
          ? '$_swapWishCategory：${_swapWishController.text.trim()}'
          : null,
    );
  }
}

class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({
    this.appState,
    this.backend,
    this.onRetryMessages,
    this.onDecideSwap,
    this.onPriceOffer,
    this.onOpenSeller,
    required this.language,
    required this.item,
    required this.sellerName,
    required this.isFollowingOwner,
    required this.onToggleFollowOwner,
    required this.onToggleFavorite,
    required this.onCreateSwapOffer,
    required this.onContact,
    required this.onSendContactMessage,
    required this.onCompleteConversation,
    required this.onReport,
    super.key,
  });
  final Future<bool> Function(Conversation, PriceOfferAction, int?)?
      onPriceOffer;
  final AppState? appState;
  final Future<void> Function()? onRetryMessages;
  final Future<bool> Function(String, SwapStatus)? onDecideSwap;
  final VoidCallback? onOpenSeller;
  final FirebaseBackend? backend;
  final String language;
  final BabyItem item;
  final String sellerName;
  final bool isFollowingOwner;
  final VoidCallback onToggleFollowOwner;
  final VoidCallback onToggleFavorite;
  final void Function(String offeredItem, String message, List<String> photos)
      onCreateSwapOffer;
  final Conversation? Function() onContact;
  final void Function(Conversation conversation, String message)
      onSendContactMessage;
  final Future<bool> Function(Conversation) onCompleteConversation;
  final VoidCallback onReport;

  void _openContact(BuildContext context, {PriceOfferAction? action}) {
    final conversation = onContact();
    if (conversation == null) return;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SoftBackground(
            child: ChatPage(
                backend: backend,
                language: language,
                conversation: conversation,
                appState: appState,
                onRetryMessages: onRetryMessages,
                onDecideSwap: onDecideSwap,
                onPriceOffer: onPriceOffer,
                initialPriceAction: action,
                isCompleted: conversation.isCompleted,
                onSendMessage: (message) =>
                    onSendContactMessage(conversation, message),
                onComplete: () => onCompleteConversation(conversation)))));
  }

  @override
  Widget build(BuildContext context) {
    if (appState == null) return _buildDetails(context);
    return ListenableBuilder(
        listenable: appState!, builder: (_, __) => _buildDetails(context));
  }

  Widget _buildDetails(BuildContext context) {
    final item = appState?.findItem(this.item.id) ?? this.item;
    final isFollowingOwner =
        appState?.isFollowingOwner(item) ?? this.isFollowingOwner;
    final t = AppText(language);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: PageHeader(title: t('物品詳情', 'Item details', '物品详情'))),
        ItemPhotoGallery(
            paths: item.photoPaths,
            language: language,
            fallbackIcon: item.sampleIcon),
        Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(item.title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700))),
                IconButton(
                    tooltip: item.isFavorite
                        ? t('取消收藏', 'Remove favorite', '取消收藏')
                        : t('收藏', 'Favorite', '收藏'),
                    onPressed: onToggleFavorite,
                    icon: Icon(
                        item.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: AppColors.action)),
              ]),
              const SizedBox(height: 4),
              if (item.listingStatus != ListingStatus.active)
                Align(
                    alignment: Alignment.centerLeft,
                    child: StatusPill(
                        label: t.value(item.listingStatusLabel),
                        color: item.listingStatusColor)),
              Text(t.value(item.statusLabel),
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 16),
              SellerFollowCard(
                  backend: backend,
                  sellerUserId: item.ownerUserId,
                  fallbackOwnerName: item.ownerName,
                  onOpenProfile: onOpenSeller,
                  language: language,
                  sellerName: sellerName,
                  isFollowing: isFollowingOwner,
                  onToggleFollow: onToggleFollowOwner),
              const SizedBox(height: 16),
              InfoLine(
                  icon: Icons.verified_outlined, text: t.value(item.condition)),
              InfoLine(
                  icon: Icons.child_care_outlined,
                  text: t.value(item.ageRange)),
              InfoLine(
                  icon: Icons.place_outlined,
                  text: item.handoverText(language)),
              InfoLine(
                  icon: Icons.category_outlined, text: t.value(item.category)),
              if (item.cleanliness.isNotEmpty)
                InfoLine(
                    icon: Icons.cleaning_services_outlined,
                    text: t.value(item.cleanliness)),
              if (item.acceptsSwap && item.swapWish?.trim().isNotEmpty == true)
                InfoLine(
                    icon: Icons.swap_horiz,
                    text: t('想換取：${item.swapWish}', 'Wanted: ${item.swapWish}',
                        '想换取：${item.swapWish}')),
              const Divider(height: 28, color: AppColors.line),
              Text(t('物品描述', 'Description', '物品描述'),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(item.description,
                  style: const TextStyle(fontSize: 15, height: 1.6)),
              const SizedBox(height: 12),
              Text(
                  t(
                      '資料由賣家提供，交收前請確認狀況及配件。',
                      'Details are provided by the owner. Confirm condition and accessories before handover.',
                      '资料由卖家提供，交收前请确认状况及配件。'),
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.muted, height: 1.5)),
              Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                      onPressed: onReport,
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: Text(t('舉報物品', 'Report item', '举报物品')))),
            ])),
      ]),
      bottomNavigationBar: appState?.isSignedIn == true &&
              appState!.currentUserId == item.ownerUserId
          ? SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(t(
                      '這是你嘅刊登，可到「我的刊登」管理。',
                      'This is your listing. Manage it under My listings.',
                      '这是你的刊登，可到「我的刊登」管理。'))))
          : SafeArea(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (item.tradeType == TradeType.sale &&
                        item.listingStatus == ListingStatus.active &&
                        onPriceOffer != null) ...[
                      Row(children: [
                        Expanded(
                            child: OutlinedButton(
                                key: const ValueKey('listing-make-offer'),
                                onPressed: () => _openContact(context,
                                    action: PriceOfferAction.make),
                                child: Text(t('出價議價', 'Make offer', '出价议价')))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: FilledButton(
                                key: const ValueKey('listing-buy-asking'),
                                onPressed: () => _openContact(context,
                                    action: PriceOfferAction.asking),
                                child: Text(t(
                                    '按標價購買', 'Buy at listed price', '按标价购买')))),
                      ]),
                      const SizedBox(height: 8),
                    ],
                    Row(children: [
                      if (item.acceptsSwap) ...[
                        Flexible(
                            child: SecondaryButton(
                                label: t('提出交換', 'Offer swap', '提出交换'),
                                onPressed: () => Navigator.of(context)
                                    .push(MaterialPageRoute(
                                        builder: (_) => SoftBackground(
                                                child: SwapOfferPage(
                                              language: language,
                                              item: item,
                                              onSubmit: (offeredItem, message,
                                                  photos) {
                                                onCreateSwapOffer(offeredItem,
                                                    message, photos);
                                                Navigator.of(context).popUntil(
                                                    (route) => route.isFirst);
                                              },
                                            )))))),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                          flex: 2,
                          child: PrimaryButton(
                              label: item.tradeType == TradeType.sale
                                  ? t('聯絡賣家', 'Contact seller', '联系卖家')
                                  : t('聯絡物主', 'Contact owner', '联系物主'),
                              icon: Icons.chat_bubble_outline,
                              onPressed: () => _openContact(context))),
                    ])
                  ]))),
    );
  }
}

class ItemPhotoGallery extends StatefulWidget {
  const ItemPhotoGallery(
      {required this.paths,
      required this.language,
      required this.fallbackIcon,
      super.key});
  final List<String> paths;
  final String language;
  final IconData fallbackIcon;
  @override
  State<ItemPhotoGallery> createState() => _ItemPhotoGalleryState();
}

class _ItemPhotoGalleryState extends State<ItemPhotoGallery> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Container(
      height: (MediaQuery.sizeOf(context).width * .82).clamp(220.0, 380.0),
      color: AppColors.softPurple,
      child: widget.paths.isEmpty
          ? Center(
              child: Icon(widget.fallbackIcon, size: 80, color: AppColors.blue))
          : Stack(children: [
              PageView.builder(
                  key: const ValueKey('item-photo-gallery'),
                  itemCount: widget.paths.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Semantics(
                        label: t(
                            '相片 ${i + 1}，共 ${widget.paths.length} 張',
                            'Photo ${i + 1} of ${widget.paths.length}',
                            '照片 ${i + 1}，共 ${widget.paths.length} 张'),
                        button: true,
                        child: InkWell(
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => PhotoViewerPage(
                                        paths: widget.paths,
                                        initialIndex: i,
                                        language: widget.language),
                                    fullscreenDialog: true)),
                            child: CloudPhotoImage(
                                path: widget.paths[i],
                                fallbackIcon: widget.fallbackIcon,
                                retryLanguage: widget.language,
                                fit: BoxFit.contain)),
                      )),
              Positioned(
                  right: 12,
                  bottom: 12,
                  child: IgnorePointer(
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                              color: AppColors.ink.withValues(alpha: .8),
                              borderRadius: BorderRadius.circular(16)),
                          child: Text('${_index + 1} / ${widget.paths.length}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13))))),
            ]),
    );
  }
}

class PhotoViewerPage extends StatefulWidget {
  const PhotoViewerPage(
      {required this.paths,
      required this.initialIndex,
      required this.language,
      super.key});
  final List<String> paths;
  final int initialIndex;
  final String language;
  @override
  State<PhotoViewerPage> createState() => _PhotoViewerPageState();
}

class _PhotoViewerPageState extends State<PhotoViewerPage> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text('${_index + 1} / ${widget.paths.length}'),
          leading: IconButton(
              tooltip: t('關閉', 'Close', '关闭'),
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context))),
      body: SafeArea(
          child: PageView.builder(
              controller: _controller,
              itemCount: widget.paths.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                      child: CloudPhotoImage(
                          path: widget.paths[i],
                          fallbackIcon: Icons.image_not_supported_outlined,
                          retryLanguage: widget.language,
                          fit: BoxFit.contain))))),
    );
  }
}

class SwapOfferPage extends StatefulWidget {
  const SwapOfferPage(
      {required this.language,
      required this.item,
      required this.onSubmit,
      super.key});
  final String language;
  final BabyItem item;
  final void Function(String, String, List<String>) onSubmit;
  @override
  State<SwapOfferPage> createState() => _SwapOfferPageState();
}

class _SwapOfferPageState extends State<SwapOfferPage> {
  final _name = TextEditingController(), _message = TextEditingController();
  final List<String> _photos = [];
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    try {
      final files =
          await ImagePicker().pickMultiImage(imageQuality: 82, maxWidth: 1600);
      final dir = Directory(
          '${(await getApplicationDocumentsDirectory()).path}/swap_photos');
      await dir.create(recursive: true);
      for (final file in files.take(5 - _photos.length)) {
        final path = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await File(file.path).copy(path);
        if (!mounted) return;
        setState(() => _photos.add(path));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppText(widget.language)(
            '未能加入相片，請檢查相簿權限。',
            'Could not add photos. Check photo permissions.',
            '未能加入相片，请检查相册权限。'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: ListView(padding: const EdgeInsets.all(20), children: [
        PageHeader(
            title: t('提出交換', 'Offer a swap', '提出交换'),
            subtitle: t(
                '填寫你嘅物品，等物主決定；接受後再安排交收。',
                'Describe your item. Arrange the handover after the owner accepts.',
                '填写你的物品，等物主决定；接受后再安排交收。')),
        MiniItemCard(item: widget.item, language: widget.language),
        const SizedBox(height: 16),
        TextField(
            controller: _name,
            maxLength: 80,
            decoration: InputDecoration(
                labelText: t('交換物品 *', 'Swap item *', '交换物品 *'))),
        const SizedBox(height: 12),
        TextField(
            controller: _message,
            maxLength: 2000,
            maxLines: 3,
            decoration: InputDecoration(
                labelText:
                    t('物品狀況／訊息 *', 'Condition / message *', '物品状况／消息 *'))),
        const SizedBox(height: 12),
        Text(t('相片（最多 5 張）', 'Photos (up to 5)', '相片（最多 5 张）')),
        PhotoSlots(
            photos: _photos.map(XFile.new).toList(),
            firstPhotoIndex: 0,
            language: widget.language,
            onAddPhoto: _photos.length < 5 ? _addPhotos : null,
            onRemovePhoto: (i) => setState(() => _photos.removeAt(i))),
        Text(
            t(
                '相片要完成雲端上傳，對方先睇到；失敗會保留並可重試。',
                'Photos must upload before the other person can see the offer. Failed uploads are kept for retry.',
                '相片要完成云端上传，对方才看到；失败会保留并可重试。'),
            style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: AppColors.red)),
      ]),
      bottomNavigationBar: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(t('送出交換提議', 'Send swap offer', '送出交换提议')),
                  onPressed: () {
                    if (_name.text.trim().isEmpty ||
                        _message.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(t(
                              '請填寫交換物品及訊息。',
                              'Enter your item and a message.',
                              '请填写交换物品及消息。'))));
                      return;
                    }
                    widget.onSubmit(_name.text.trim(), _message.text.trim(),
                        List.of(_photos));
                  }))),
    );
  }
}

class PriceOfferDialog extends StatefulWidget {
  const PriceOfferDialog(
      {required this.language,
      required this.askingCents,
      this.counter = false,
      super.key});
  final String language;
  final int askingCents;
  final bool counter;
  @override
  State<PriceOfferDialog> createState() => _PriceOfferDialogState();
}

class _PriceOfferDialogState extends State<PriceOfferDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return AlertDialog(
      title: Text(widget.counter
          ? t('提出還價', 'Counteroffer', '提出还价')
          : t('出價議價', 'Make offer', '出价议价')),
      content: Form(
          key: _form,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(
                    '標價 ${offerMoney(widget.askingCents)}',
                    'Listed at ${offerMoney(widget.askingCents)}',
                    '标价 ${offerMoney(widget.askingCents)}')),
                const SizedBox(height: 12),
                TextFormField(
                    key: const ValueKey('offer-amount'),
                    controller: _controller,
                    autofocus: true,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText:
                            t('你嘅出價（HK\$）', 'Your price (HK\$)', '你的出价（HK\$）')),
                    validator: (value) {
                      final cents = parseOfferCents(value ?? '');
                      if (cents == null || cents > widget.askingCents) {
                        return t(
                            '請輸入大於 0 且不高於標價嘅金額，最多兩位小數。',
                            'Enter a price above 0 and no higher than the listing, with up to 2 decimal places.',
                            '请输入大于 0 且不高于标价的金额，最多两位小数。');
                      }
                      return null;
                    }),
                const SizedBox(height: 8),
                Text(t(
                    '等候對方接受後再安排交收。',
                    'Arrange handover once the other person accepts.',
                    '等候对方接受后再安排交收。')),
              ])),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t('取消', 'Cancel', '取消'))),
        FilledButton(
            key: const ValueKey('submit-offer'),
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, parseOfferCents(_controller.text));
              }
            },
            child: Text(t('傳送出價', 'Send offer', '发送出价')))
      ],
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage(
      {required this.language,
      this.backend,
      this.conversation,
      this.appState,
      this.onRetryMessages,
      this.onDecideSwap,
      this.onPriceOffer,
      this.initialPriceAction,
      this.onSendMessage,
      this.onComplete,
      this.isCompleted = false,
      super.key});
  final FirebaseBackend? backend;
  final Future<bool> Function(Conversation, PriceOfferAction, int?)?
      onPriceOffer;
  final PriceOfferAction? initialPriceAction;
  final String language;
  final Conversation? conversation;
  final AppState? appState;
  final Future<void> Function()? onRetryMessages;
  final Future<bool> Function(String, SwapStatus)? onDecideSwap;
  final ValueChanged<String>? onSendMessage;
  final Future<bool> Function()? onComplete;
  final bool isCompleted;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final List<ChatMessage> _localMessages = [];
  final ScrollController _scroll = ScrollController();
  final List<String> _photos = [];
  StreamSubscription<PeerBlockState>? _blockSubscription;
  PeerBlockState _peerBlock = const PeerBlockState();
  bool _checkingBlock = false,
      _blockError = false,
      _picking = false,
      _newMessages = false;
  String? _lastMessageId;
  bool get _canSend => !_checkingBlock && !_blockError && !_peerBlock.blocked;
  bool get _nearBottom =>
      !_scroll.hasClients ||
      _scroll.position.maxScrollExtent - _scroll.offset < 100;
  void _latest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
      if (_newMessages) setState(() => _newMessages = false);
    });
  }

  void _listenBlock() {
    _blockSubscription?.cancel();
    final c = _conversation, backend = widget.backend;
    if (c == null || backend?.enabled != true) return;
    _checkingBlock = true;
    _blockError = false;
    final peer =
        c.buyerUserId == _currentUserId ? c.sellerUserId : c.buyerUserId;
    _blockSubscription = backend!.watchPeerBlock(peer).listen((value) {
      if (mounted) {
        setState(() {
          _peerBlock = value;
          _checkingBlock = false;
          _blockError = false;
        });
      }
    }, onError: (_) {
      if (mounted) {
        setState(() {
          _checkingBlock = false;
          _blockError = true;
        });
      }
    });
  }

  Future<void> _pickPhotos() async {
    if (!_canSend ||
        _picking ||
        _photos.length >= 5 ||
        widget.appState == null) {
      return;
    }
    final t = AppText(widget.language), uid = _currentUserId;
    final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(t('相簿', 'Photo library', '相册')),
                  onTap: () => Navigator.pop(c, ImageSource.gallery)),
              ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(t('影相', 'Camera', '拍照')),
                  onTap: () => Navigator.pop(c, ImageSource.camera)),
            ])));
    if (source == null || !mounted || !_canSend) return;
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      final selected = source == ImageSource.gallery
          ? await picker.pickMultiImage(
              imageQuality: 85, maxWidth: 1600, maxHeight: 1600)
          : [
              await picker.pickImage(
                  source: source,
                  imageQuality: 85,
                  maxWidth: 1600,
                  maxHeight: 1600)
            ].whereType<XFile>().toList();
      final directory = Directory(
          '${(await getApplicationDocumentsDirectory()).path}/chat_photos_local/$uid');
      await directory.create(recursive: true);
      for (final file in selected.take(5 - _photos.length)) {
        if (!mounted || uid != _currentUserId || !_canSend) break;
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty || bytes.length >= 10 * 1024 * 1024) {
          throw StateError('Photo too large');
        }
        final saved = File(
            '${directory.path}/${DateTime.now().microsecondsSinceEpoch}-${sha256.convert(bytes)}.jpg');
        await saved.writeAsBytes(bytes, flush: true);
        if (mounted && uid == _currentUserId) {
          setState(() => _photos.add(saved.path));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(
                '未能加入相片，請檢查相片權限或檔案大小。',
                'Could not add photo. Check photo permission or file size.',
                '未能添加照片，请检查照片权限或文件大小。'))));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _sendPhotos() {
    final c = _conversation;
    if (!_canSend || c == null || _photos.isEmpty || widget.appState == null) {
      return;
    }
    widget.appState!.addChatPhotos(c.id, List.of(_photos));
    setState(() => _photos.clear());
    _latest();
    widget.onRetryMessages?.call();
  }

  bool _deciding = false;
  bool _completing = false;
  bool _offering = false;
  late bool _isCompleted;

  Conversation? get _conversation {
    final id = widget.conversation?.id;
    if (id == null) return null;
    for (final conversation in widget.appState?.conversations ?? const []) {
      if (conversation.id == id) return conversation;
    }
    return widget.conversation;
  }

  String get _currentUserId =>
      widget.appState?.currentUserId ?? 'local-guest-user';

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.isCompleted;
    widget.appState?.addListener(_onAppStateChanged);
    _lastMessageId = _conversation?.messages.lastOrNull?.id;
    _listenBlock();
    _latest();
    _readVisibleConversation();
    if (widget.initialPriceAction != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _priceAction(widget.initialPriceAction!);
      });
    }
  }

  void _onAppStateChanged() {
    if (mounted) {
      final message = _conversation?.messages.lastOrNull;
      final changed = message?.id != _lastMessageId;
      final follow = _nearBottom || message?.senderUserId == _currentUserId;
      _lastMessageId = message?.id;
      setState(() {
        if (changed && !follow) _newMessages = true;
      });
      if (changed && follow) _latest();
      _readVisibleConversation();
    }
  }

  void _readVisibleConversation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
        return;
      }
      final id = _conversation?.id;
      if (id != null) widget.appState?.readConversationNotices(id);
    });
  }

  @override
  void didUpdateWidget(covariant ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState != widget.appState) {
      oldWidget.appState?.removeListener(_onAppStateChanged);
      widget.appState?.addListener(_onAppStateChanged);
    }
  }

  @override
  void dispose() {
    widget.appState?.removeListener(_onAppStateChanged);
    _blockSubscription?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _sendMessage(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !_canSend) return;
    if (widget.appState == null) {
      setState(() => _localMessages.add(ChatMessage(
            senderUserId: _currentUserId,
            text: trimmed,
            sentAt: DateTime.now(),
          )));
    }
    widget.onSendMessage?.call(trimmed);
    _latest();
  }

  Future<void> _priceAction(PriceOfferAction action) async {
    final c = _conversation;
    if (c == null || _offering || widget.onPriceOffer == null || !_canSend) {
      return;
    }
    final t = AppText(widget.language);
    final listing = widget.appState?.findItem(c.item.id) ?? c.item;
    int? cents;
    if ([PriceOfferAction.make, PriceOfferAction.counter].contains(action)) {
      cents = await showDialog<int>(
          context: context,
          builder: (_) => PriceOfferDialog(
              language: widget.language,
              askingCents: (listing.price ?? 0) * 100,
              counter: action == PriceOfferAction.counter));
      if (cents == null || !mounted) return;
    } else if (action == PriceOfferAction.asking) {
      cents = (listing.price ?? 0) * 100;
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: Text(t('按標價購買？', 'Buy at listed price?', '按标价购买？')),
                  content: Text(t(
                      '會向賣家提出 ${offerMoney((listing.price ?? 0) * 100)} 購買要求，等候確認及安排交收。',
                      'Send a ${offerMoney((listing.price ?? 0) * 100)} purchase request. The seller must confirm and arrange handover.',
                      '会向卖家提出 ${offerMoney((listing.price ?? 0) * 100)} 购买请求，等候确认及安排交收。')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(t('取消', 'Cancel', '取消'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(t('確認購買要求', 'Send request', '确认购买请求')))
                  ]));
      if (confirmed != true || !mounted) return;
    }
    setState(() => _offering = true);
    try {
      await widget.onPriceOffer!(c, action, cents);
    } finally {
      if (mounted) setState(() => _offering = false);
    }
  }

  Widget _tradeActions(Conversation c) {
    final t = AppText(widget.language), offer = c.priceOffer;
    final completed = _isCompleted || c.isCompleted;
    final me = _currentUserId;
    final buyer = me == c.buyerUserId;
    final canSell = !completed &&
        !_completing &&
        (!c.isSwapOffer || c.swapStatus == SwapStatus.accepted) &&
        (offer == null || offer.status == PriceOfferStatus.accepted);
    final listing = widget.appState?.findItem(c.item.id) ?? c.item;
    final available = listing.listingStatus == ListingStatus.active;
    Widget priceButton(String text, PriceOfferAction action) => OutlinedButton(
        key: ValueKey('offer-${action.name}'),
        onPressed: _offering ? null : () => _priceAction(action),
        child: Text(text));
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (c.item.tradeType == TradeType.sale && !c.isSwapOffer) ...[
            if (offer != null)
              Container(
                  key: const ValueKey('price-offer-card'),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: AppColors.softBlue,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${t('出價', 'Offer', '出价')} ${offerMoney(offer.amountCents)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 20)),
                        Text(switch (offer.status) {
                          PriceOfferStatus.pending => offer.proposerUserId == me
                              ? t('等候對方回覆', 'Waiting for a reply', '等候对方回复')
                              : t('對方向你出價', 'You received an offer', '对方向你出价'),
                          PriceOfferStatus.accepted => t(
                              '雙方已同意價錢，交收後請確認售出。',
                              'Price agreed. Confirm the sale after handover.',
                              '双方已同意价钱，交收后请确认售出。'),
                          PriceOfferStatus.declined => t(
                              '已婉拒，可再商議新出價。',
                              'Declined. You can discuss a new offer.',
                              '已婉拒，可再商议新出价。'),
                          PriceOfferStatus.cancelled => t('已取消議價安排',
                              'Offer agreement cancelled', '已取消议价安排'),
                        }),
                        if (!completed && widget.onPriceOffer != null)
                          Wrap(spacing: 8, runSpacing: 4, children: [
                            if (offer.status == PriceOfferStatus.pending &&
                                offer.proposerUserId != me) ...[
                              if (available)
                                priceButton(t('接受', 'Accept', '接受'),
                                    PriceOfferAction.accept),
                              priceButton(t('婉拒', 'Decline', '婉拒'),
                                  PriceOfferAction.decline),
                              if (available)
                                priceButton(t('還價', 'Counteroffer', '还价'),
                                    PriceOfferAction.counter),
                            ],
                            if ((offer.status == PriceOfferStatus.pending &&
                                    offer.proposerUserId == me) ||
                                offer.status == PriceOfferStatus.accepted)
                              priceButton(t('取消議價安排', 'Cancel offer', '取消议价安排'),
                                  PriceOfferAction.cancel),
                          ]),
                      ])),
            if (!completed &&
                available &&
                buyer &&
                widget.onPriceOffer != null &&
                (offer == null ||
                    [PriceOfferStatus.declined, PriceOfferStatus.cancelled]
                        .contains(offer.status)))
              Wrap(spacing: 8, runSpacing: 4, children: [
                priceButton(
                    t('出價議價', 'Make offer', '出价议价'), PriceOfferAction.make),
                priceButton(t('按標價購買', 'Buy at listed price', '按标价购买'),
                    PriceOfferAction.asking),
              ]),
          ],
          if (widget.onComplete != null && !completed && c.isMember(me)) ...[
            if (canSell && !(buyer && c.completionRequestedByBuyer))
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.icon(
                      key: const ValueKey('chat-mark-sold'),
                      onPressed: _offering ? null : () => _confirmComplete(c),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(buyer
                          ? t('已交收，請物主確認', 'Request handover confirmation',
                              '已交收，请物主确认')
                          : c.isSwapOffer
                              ? t('確認已交換', 'Mark swapped', '确认已交换')
                              : c.item.tradeType == TradeType.free
                                  ? t('確認已送出', 'Mark given', '确认已送出')
                                  : t('確認已售出', 'Mark sold', '确认已售出')))),
          ],
          if (completed && c.isMember(me))
            c.hasReviewFrom(me)
                ? Text(
                    t('你已評價呢宗交易', 'You have reviewed this trade', '你已评价这宗交易'))
                : FilledButton.icon(
                    key: const ValueKey('chat-review'),
                    onPressed: _completing || widget.onComplete == null
                        ? null
                        : () async {
                            setState(() => _completing = true);
                            try {
                              await widget.onComplete!();
                            } finally {
                              if (mounted) setState(() => _completing = false);
                            }
                          },
                    icon: const Icon(Icons.star_outline),
                    label: Text(buyer
                        ? t('評價賣家', 'Rate seller', '评价卖家')
                        : t('評價買家', 'Rate buyer', '评价买家'))),
          if (_offering) const LinearProgressIndicator(),
        ]));
  }

  Future<void> _confirmComplete(Conversation conversation) async {
    final t = AppText(widget.language);
    final requesting = _currentUserId == conversation.buyerUserId;
    final action = conversation.isSwapOffer
        ? '交換'
        : conversation.item.tradeType == TradeType.free
            ? '送出'
            : '售出';
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(requesting
                ? t('請物主確認交收？', 'Ask the owner to confirm?', '请物主确认交收？')
                : t('確認已$action？', 'Confirm this trade is complete?',
                    '确认已$action？')),
            content: Text(requesting
                ? t(
                    '會傳送完成交收要求，物主確認後先會標記完成。',
                    'This sends a completion request. The trade stays open until the owner confirms.',
                    '会发送完成交收请求，物主确认后才会标记完成。')
                : t(
                    '確認後會將「${conversation.item.title}」標記為已完成。',
                    'This will mark “${conversation.item.title}” as complete.',
                    '确认后会将「${conversation.item.title}」标记为已完成。')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(t('取消', 'Cancel', '取消')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(t('確認', 'Confirm', '确认')),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;
    if (_completing || widget.onComplete == null) return;
    setState(() => _completing = true);
    try {
      final completed = await widget.onComplete!();
      if (mounted && completed) setState(() => _isCompleted = true);
    } finally {
      if (mounted) setState(() => _completing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    final conversation = _conversation;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: PageHeader(
                title: conversation?.counterpartyName(
                        _currentUserId, widget.language) ??
                    t('聊天室', 'Chat', '聊天室'),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (conversation != null && widget.backend?.enabled == true)
                    ChatSafetyMenu(
                        backend: widget.backend!,
                        language: widget.language,
                        peer: conversation.buyerUserId == _currentUserId
                            ? conversation.sellerUserId
                            : conversation.buyerUserId,
                        name: conversation.counterpartyName(
                            _currentUserId, widget.language)),
                  if (!(conversation == null ||
                      conversation.isDirectChat ||
                      _isCompleted ||
                      _completing ||
                      conversation.isCompleted ||
                      (conversation.priceOffer != null &&
                          conversation.priceOffer!.status !=
                              PriceOfferStatus.accepted) ||
                      (conversation.completionRequestedByBuyer &&
                          _currentUserId == conversation.buyerUserId) ||
                      (conversation.isSwapOffer &&
                          conversation.swapStatus != SwapStatus.accepted)))
                    PopupMenuButton<String>(
                      tooltip: t('更多選項', 'More options', '更多选项'),
                      onSelected: (_) => _confirmComplete(conversation),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                            value: 'complete',
                            child: Text(
                                _currentUserId == conversation.buyerUserId
                                    ? t(
                                        '請物主確認完成',
                                        'Ask owner to confirm completion',
                                        '请物主确认完成')
                                    : conversation.isSwapOffer
                                        ? t('確認已交換', 'Mark swapped', '确认已交换')
                                        : conversation.item.tradeType ==
                                                TradeType.free
                                            ? t('確認已送出', 'Mark given', '确认已送出')
                                            : t('確認已售出', 'Mark sold', '确认已售出')))
                      ],
                    ),
                ]),
                subtitle: conversation?.isSwapOffer == true
                    ? swapStatusLabel(conversation!.swapStatus, widget.language)
                    : null),
          ),
          if (_completing)
            Padding(
                padding: const EdgeInsets.all(12),
                child: Text(t('確認中…', 'Confirming…', '确认中…'))),
          if (conversation?.completionRequestedByBuyer == true &&
              conversation?.isCompleted != true)
            Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Text(_currentUserId == conversation?.sellerUserId
                    ? t(
                        '對方已提出完成交收，請確認已售出／交收。',
                        'The other person requested completion. Confirm the handover below.',
                        '对方已提出完成交收，请确认已售出／交收。')
                    : t(
                        '等候物主確認交收完成',
                        'Waiting for the owner to confirm completion',
                        '等候物主确认交收完成'))),
          if (_isCompleted || conversation?.isCompleted == true)
            Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(t('交易已完成', 'Trade completed', '交易已完成'),
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.muted))),
          Expanded(
            child: ListView(
              key: const ValueKey('private-message-list'),
              controller: _scroll,
              padding: const EdgeInsets.all(20),
              children: [
                if (conversation?.isDirectChat != true)
                  MiniItemCard(
                      item: conversation?.item, language: widget.language),
                if (conversation != null && !conversation.isDirectChat)
                  _tradeActions(conversation),
                if (conversation?.isSwapOffer == true)
                  SwapOfferSummary(
                      language: widget.language, conversation: conversation!),
                if (conversation?.isSwapOffer == true &&
                    conversation!.offeredPhotoPaths.isNotEmpty)
                  SizedBox(
                      height: 150,
                      child: ItemPhotoGallery(
                          paths: conversation.offeredPhotoPaths,
                          language: widget.language,
                          fallbackIcon: Icons.image_outlined)),
                if (conversation?.isSwapOffer == true &&
                    conversation!.swapStatus == SwapStatus.pending &&
                    widget.onDecideSwap != null)
                  Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final status
                            in _currentUserId == conversation.sellerUserId
                                ? [SwapStatus.accepted, SwapStatus.declined]
                                : [SwapStatus.cancelled])
                          OutlinedButton(
                              onPressed: _deciding
                                  ? null
                                  : () async {
                                      setState(() => _deciding = true);
                                      await widget.onDecideSwap!(
                                          conversation.id, status);
                                      if (mounted) {
                                        setState(() => _deciding = false);
                                      }
                                    },
                              child: Text(
                                  swapActionLabel(status, widget.language)))
                      ])),
                ...[...?conversation?.messages, ..._localMessages].map(
                  (message) => Column(
                      crossAxisAlignment: message.senderUserId == _currentUserId
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                            onLongPress: message.senderUserId ==
                                        _currentUserId ||
                                    widget.backend?.enabled != true ||
                                    conversation == null
                                ? null
                                : () => showSafetyReport(
                                    context, widget.backend!, widget.language,
                                    target: message.senderUserId,
                                    scope:
                                        conversationCollection(conversation.id),
                                    sourceId: conversation.id,
                                    messageId: message.id ?? '',
                                    messageIndex:
                                        conversation.messages.indexOf(message)),
                            child: Column(
                                crossAxisAlignment:
                                    message.senderUserId == _currentUserId
                                        ? CrossAxisAlignment.end
                                        : CrossAxisAlignment.start,
                                children: [
                                  if (message.text.isNotEmpty)
                                    ChatBubble(
                                        text: message.photoPaths.isNotEmpty &&
                                                const ['相片', '照片', 'Photo']
                                                    .contains(message.text)
                                            ? t('相片', 'Photo', '照片')
                                            : message.text,
                                        mine: message.senderUserId ==
                                            _currentUserId),
                                  for (final path in message.photoPaths)
                                    if (conversation != null &&
                                        validPrivatePhotoPath(
                                            path,
                                            conversation.id,
                                            message.senderUserId,
                                            message.id ?? ''))
                                      CirclePhotoImage(
                                          key: ValueKey(path),
                                          path: path,
                                          language: widget.language)
                                    else if (message.senderUserId ==
                                            _currentUserId &&
                                        !path.startsWith('chat_photos/'))
                                      SizedBox(
                                          width: 220,
                                          height: 180,
                                          child: CloudPhotoImage(
                                              path: path,
                                              fallbackIcon:
                                                  Icons.photo_outlined)),
                                ])),
                        if (message.sentAt != null)
                          Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              child: Text(
                                  messageTimeLabel(
                                      message.sentAt!, widget.language),
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.muted))),
                        if (message.senderUserId == _currentUserId &&
                            message.delivery != null)
                          MessageDeliveryLabel(
                              delivery: message.delivery!,
                              language: widget.language,
                              onRetry: widget.onRetryMessages),
                      ]),
                ),
              ],
            ),
          ),
          if (_newMessages)
            TextButton.icon(
                key: const ValueKey('new-private-messages'),
                onPressed: _latest,
                icon: const Icon(Icons.arrow_downward),
                label: Text(t('新訊息', 'New messages', '新消息'))),
          if (_checkingBlock) const LinearProgressIndicator(),
          if (_blockError)
            TextButton(
                onPressed: () {
                  setState(() => _listenBlock());
                },
                child: Text(t(
                    '未能確認聊天權限，點按重試',
                    'Could not check messaging access. Tap to retry.',
                    '未能确认聊天权限，点击重试'))),
          if (_peerBlock.blocked)
            Padding(
                padding: const EdgeInsets.all(12),
                child: Text(t(
                    '私人訊息已被封鎖。舊訊息及交易紀錄保留。',
                    'Private messages are blocked. Existing messages and trade records remain.',
                    '私人消息已被封锁，旧消息及交易记录保留。'))),
          if (_photos.isNotEmpty)
            SizedBox(
                height: 110,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (final path in _photos)
                    SizedBox(
                        width: 100,
                        child: Stack(children: [
                          Positioned.fill(
                              child: CloudPhotoImage(
                                  path: path,
                                  fallbackIcon: Icons.photo_outlined)),
                          Positioned(
                              right: 0,
                              top: 0,
                              child: IconButton(
                                  tooltip: t('移除相片', 'Remove photo', '移除照片'),
                                  onPressed: () =>
                                      setState(() => _photos.remove(path)),
                                  icon: const Icon(Icons.cancel)))
                        ])),
                  IconButton(
                      key: const ValueKey('send-private-photos'),
                      tooltip: t('傳送相片', 'Send photos', '发送照片'),
                      onPressed: _canSend ? _sendPhotos : null,
                      icon: const Icon(Icons.send)),
                ])),
          ChatInputBar(
              language: widget.language,
              onSend: _sendMessage,
              enabled: _canSend,
              onAddPhoto: widget.appState == null ||
                      !_canSend ||
                      _picking ||
                      _photos.length >= 5
                  ? null
                  : _pickPhotos),
        ],
      ),
    );
  }
}

String messageTimeLabel(DateTime time, String language) {
  final local = time.toLocal(), now = DateTime.now();
  final clock =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  if (DateUtils.isSameDay(local, now)) return clock;
  if (DateUtils.isSameDay(local, now.subtract(const Duration(days: 1)))) {
    return '${AppText(language)('昨日', 'Yesterday', '昨天')} $clock';
  }
  return '${local.month}/${local.day} $clock';
}

class MessageDeliveryLabel extends StatelessWidget {
  const MessageDeliveryLabel(
      {required this.delivery,
      required this.language,
      this.onRetry,
      super.key});
  final MessageDelivery delivery;
  final String language;
  final Future<void> Function()? onRetry;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    if (delivery == MessageDelivery.failed && onRetry != null) {
      return TextButton.icon(
        onPressed: () => onRetry!(),
        icon: const Icon(Icons.refresh, size: 16),
        label: Text(t('等待同步・重試', 'Sync pending · Retry', '等待同步・重试'),
            style: const TextStyle(fontSize: 13)),
      );
    }
    final text = switch (delivery) {
      MessageDelivery.local => t('已保存在此裝置', 'Saved on this device', '已保存在此设备'),
      MessageDelivery.pending => t('正在同步…', 'Syncing…', '正在同步…'),
      MessageDelivery.synced => t('已同步', 'Synced', '已同步'),
      MessageDelivery.failed => t('同步未確認', 'Sync not confirmed', '同步未确认'),
    };
    return Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: Text(text,
            style: const TextStyle(fontSize: 12, color: AppColors.muted)));
  }
}

class MessagesPage extends StatefulWidget {
  const MessagesPage(
      {this.currentUserId = 'local-guest-user',
      required this.language,
      required this.backend,
      required this.conversations,
      this.items = const [],
      this.onOpenItem,
      this.onReadCircle,
      this.onOpenMember,
      required this.onOpenChat,
      required this.onRequireSignIn,
      super.key});
  final String currentUserId;
  final List<BabyItem> items;
  final ValueChanged<BabyItem>? onOpenItem;
  final void Function(String, String)? onOpenMember;
  final ValueChanged<String>? onReadCircle;
  final String language;
  final FirebaseBackend? backend;
  final List<Conversation> conversations;
  final ValueChanged<Conversation> onOpenChat;
  final bool Function() onRequireSignIn;

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  String _filter = 'all';
  String _section = 'private';

  List<Conversation> get _filteredConversations {
    final shown = widget.conversations.where((conversation) {
      return switch (_filter) {
        'buy' => !conversation.isDirectChat &&
            conversation.buyerUserId == widget.currentUserId,
        'sell' => !conversation.isDirectChat &&
            conversation.sellerUserId == widget.currentUserId,
        _ => true,
      };
    }).toList();
    shown.sort((a, b) {
      final at = a.messages.where((m) => m.sentAt != null).lastOrNull?.sentAt;
      final bt = b.messages.where((m) => m.sentAt != null).lastOrNull?.sentAt;
      if (at == null) return bt == null ? 0 : 1;
      if (bt == null) return -1;
      return bt.compareTo(at);
    });
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SectionTitle(t('訊息', 'Messages', '消息')),
        const SizedBox(height: 12),
        Row(children: [
          for (final section in ['private', 'circles'])
            Expanded(
                child: InkWell(
              onTap: () {
                if (section == 'circles' && !widget.onRequireSignIn()) return;
                setState(() => _section = section);
              },
              child: Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: _section == section
                                  ? AppColors.action
                                  : AppColors.line,
                              width: _section == section ? 2 : 1))),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                            section == 'private'
                                ? Icons.chat_bubble_outline
                                : Icons.groups_2_outlined,
                            size: 20,
                            color: _section == section
                                ? AppColors.action
                                : AppColors.muted),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Text(
                                section == 'private'
                                    ? t('私人訊息', 'Private chats', '私人消息')
                                    : t('爸媽 Group', 'Parent groups', '爸妈群组'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: _section == section
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: _section == section
                                        ? AppColors.action
                                        : AppColors.muted))),
                      ])),
            )),
        ]),
        const SizedBox(height: 16),
        if (_section == 'circles')
          ParentCirclesPage(
              key: ValueKey('groups-${widget.currentUserId}'),
              language: widget.language,
              backend: widget.backend,
              items: widget.items,
              onOpenItem: widget.onOpenItem,
              onReadCircle: widget.onReadCircle,
              onOpenMember: widget.onOpenMember)
        else ...[
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final filter in ['all', 'buy', 'sell'])
              ChoiceChip(
                label: Text(filter == 'all'
                    ? t('全部', 'All', '全部')
                    : filter == 'buy'
                        ? t('購買', 'Buying', '购买')
                        : t('售賣', 'Selling', '售卖')),
                selected: _filter == filter,
                showCheckmark: false,
                selectedColor: AppColors.softPink,
                labelStyle: TextStyle(
                    color:
                        _filter == filter ? AppColors.action : AppColors.muted),
                onSelected: (_) => setState(() => _filter = filter),
              ),
          ]),
          const SizedBox(height: 16),
          if (_filteredConversations.isEmpty)
            CardBlock(
              child: Text(t('暫時未有相關訊息', 'No related messages yet', '暂时没有相关消息'),
                  style: const TextStyle(color: AppColors.muted)),
            )
          else
            ..._filteredConversations.map(
              (conversation) => MessageTile(
                language: widget.language,
                name: conversation.counterpartyName(
                    widget.currentUserId, widget.language),
                text: conversation.messages.lastOrNull?.photoPaths.isNotEmpty ==
                        true
                    ? t('相片', 'Photo', '照片')
                    : conversation.lastMessage,
                tag: conversation.tradeRole(widget.currentUserId),
                timestamp: conversation.messages
                    .where((m) => m.sentAt != null)
                    .lastOrNull
                    ?.sentAt,
                onTap: () => widget.onOpenChat(conversation),
              ),
            ),
        ],
      ],
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage(
      {this.backend,
      this.ratingCount = 0,
      this.unreadNoticeCount = 0,
      this.onViewReviews,
      this.onDeleteAccount,
      this.onReviewReports,
      required this.onFavorites,
      required this.onListings,
      required this.onNotifications,
      required this.onPurchases,
      required this.onSales,
      required this.onChildProfile,
      required this.onLanguage,
      required this.onAdminReports,
      required this.onTerms,
      required this.onPrivacy,
      required this.onSafety,
      required this.onCloudHealth,
      required this.language,
      required this.isSignedIn,
      required this.isAdmin,
      required this.currentUserId,
      required this.profileName,
      required this.reviewCount,
      required this.averageRating,
      required this.completedCount,
      required this.achievementAssetPath,
      required this.achievementBadgeCount,
      required this.achievementLabel,
      required this.achievementRemainingToNext,
      required this.avatarPath,
      required this.avatarUrl,
      required this.followingCount,
      required this.followerCount,
      this.onFollowing,
      required this.onEditName,
      required this.largePhotos,
      required this.onLayoutChanged,
      required this.onSignIn,
      required this.onChangeProfilePhoto,
      required this.onSignOut,
      super.key});
  final FirebaseBackend? backend;
  final VoidCallback? onFollowing;
  final int ratingCount, unreadNoticeCount;
  final VoidCallback? onViewReviews;
  final VoidCallback? onDeleteAccount;
  final VoidCallback? onReviewReports;
  final VoidCallback onFavorites;
  final VoidCallback onListings;
  final VoidCallback onNotifications;
  final VoidCallback onPurchases;
  final VoidCallback onSales;
  final VoidCallback onChildProfile;
  final VoidCallback onLanguage;
  final VoidCallback onAdminReports;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onSafety;
  final VoidCallback onCloudHealth;
  final String language;
  final bool isSignedIn;
  final bool isAdmin;
  final String currentUserId;
  final String profileName;
  final int reviewCount;
  final double? averageRating;
  final int completedCount;
  final String achievementAssetPath;
  final int achievementBadgeCount;
  final String achievementLabel;
  final int achievementRemainingToNext;
  final String? avatarPath;
  final String? avatarUrl;
  final int followingCount;
  final int? followerCount;
  final VoidCallback onEditName;
  final bool largePhotos;
  final ValueChanged<bool> onLayoutChanged;
  final ValueChanged<String> onSignIn;
  final Future<void> Function() onChangeProfilePhoto;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    ImageProvider<Object>? avatarImage;
    if (avatarPath != null && File(avatarPath!).existsSync()) {
      avatarImage = FileImage(File(avatarPath!));
    } else if (avatarUrl != null) {
      avatarImage = NetworkImage(avatarUrl!);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        BrandedHeader(
            child: Column(children: [
          GestureDetector(
              onTap: isSignedIn ? onChangeProfilePhoto : null,
              child: Stack(children: [
                CircleAvatar(
                    radius: 58,
                    backgroundColor: Colors.white,
                    backgroundImage: avatarImage,
                    child: avatarImage == null
                        ? const Icon(Icons.person, size: 56)
                        : null),
                if (isSignedIn)
                  const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.camera_alt,
                              size: 19, color: AppColors.action))),
              ])),
          const SizedBox(height: 12),
          if (isSignedIn) ...[
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(
                  child: Text(profileName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w700))),
              IconButton(
                  tooltip: t('編輯名稱', 'Edit name', '编辑名称'),
                  onPressed: onEditName,
                  icon: const Icon(Icons.edit_outlined,
                      size: 18, color: AppColors.action)),
            ]),
            TextButton(
                onPressed: onViewReviews,
                child: Text(
                    '★ ${averageRating?.toStringAsFixed(1) ?? '—'} / 5 · $ratingCount ${t('個評價', 'reviews', '条评价')}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600))),
            const SizedBox(height: 12),
            ProfileSocialStats(
                onFollowing: onFollowing,
                following: followingCount,
                followers: followerCount,
                language: language),
          ] else ...[
            Text(t('訪客爸媽', 'Guest parent', '访客爸妈'),
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
                t(
                    '登入後可同步收藏、刊登同訊息',
                    'Sign in to sync favorites, listings and messages',
                    '登录后可同步收藏、刊登和消息'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppColors.muted)),
          ],
        ])),
        if (isSignedIn)
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TradeGrowthCard(
                  language: language, reviewCount: reviewCount)),
        Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileOption(
                    key: const ValueKey('large-photo-setting'),
                    icon: Icons.tune,
                    label: t('顯示設定', 'Display settings', '显示设置'),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      builder: (c) => SafeArea(
                          child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(t('首頁顯示方式', 'Home layout', '首页显示方式'),
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 12),
                              for (final option in [true, false])
                                ListTile(
                                  leading: Icon(option
                                      ? Icons.grid_view
                                      : Icons.view_list_outlined),
                                  title: Text(option
                                      ? t('雙欄大圖', 'Photo grid', '双栏大图')
                                      : t('精簡列表', 'Compact list', '简洁列表')),
                                  trailing: largePhotos == option
                                      ? const Icon(Icons.check,
                                          color: AppColors.action)
                                      : null,
                                  onTap: () {
                                    onLayoutChanged(option);
                                    Navigator.pop(c);
                                  },
                                ),
                            ]),
                      )),
                    ),
                  ),
                  if (!isSignedIn) ...[
                    LoginCard(language: language, onSignIn: onSignIn),
                    const SizedBox(height: 10),
                  ],
                  ProfileOption(
                      icon: Icons.favorite_outline,
                      label: t('我的收藏', 'My favorites', '我的收藏'),
                      onTap: onFavorites),
                  ProfileOption(
                      icon: Icons.inventory_2_outlined,
                      label: t('我的刊登', 'My listings', '我的刊登'),
                      onTap: onListings),
                  ProfileOption(
                      icon: Icons.shopping_bag_outlined,
                      label: t('購買紀錄', 'Purchase records', '购买记录'),
                      onTap: onPurchases),
                  ProfileOption(
                      icon: Icons.sell_outlined,
                      label: t('售賣紀錄', 'Sales records', '售卖记录'),
                      onTap: onSales),
                  ProfileOption(
                      icon: Icons.notifications_outlined,
                      label:
                          '${t('通知中心', 'Notifications', '通知中心')}${unreadNoticeCount > 0 ? ' ($unreadNoticeCount)' : ''}',
                      onTap: onNotifications),
                  if (isSignedIn && backend?.enabled == true)
                    ProfileOption(
                        icon: Icons.block,
                        label: t('封鎖名單', 'Blocked users', '封锁名单'),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => SoftBackground(
                                    child: BlockedPeoplePage(
                                        backend: backend!,
                                        language: language))))),
                  ProfileOption(
                      icon: Icons.child_care_outlined,
                      label: t('小朋友年齡設定', 'Child age settings', '小朋友年龄设置'),
                      onTap: onChildProfile),
                  ProfileOption(
                      icon: Icons.language,
                      label: '${t('語言', 'Language', '语言')}：$language',
                      onTap: onLanguage),
                  ProfileOption(
                      icon: Icons.description_outlined,
                      label: t('使用條款', 'Terms of use', '使用条款'),
                      onTap: onTerms),
                  ProfileOption(
                      icon: Icons.privacy_tip_outlined,
                      label: t('私隱政策', 'Privacy policy', '隐私政策'),
                      onTap: onPrivacy),
                  ProfileOption(
                      icon: Icons.health_and_safety_outlined,
                      label: t('安全指引', 'Safety guide', '安全指引'),
                      onTap: onSafety),
                  ProfileOption(
                      icon: Icons.support_agent_outlined,
                      label: t('聯絡客服', 'Contact support', '联系客服'),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => SoftBackground(
                              child: SupportContactPage(language: language))))),
                  if (isAdmin)
                    Padding(
                        padding: const EdgeInsets.only(top: 20, bottom: 8),
                        child: Text(t('管理員專區', 'Administration', '管理员专区'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.action))),
                  if (isAdmin && backend?.enabled == true)
                    ProfileOption(
                        backgroundColor: AppColors.headerBlue,
                        icon: Icons.shield_outlined,
                        label: t('聊天及用戶舉報', 'Chat and user reports', '聊天及用户举报'),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => SoftBackground(
                                    child: ChatReportsPage(
                                        backend: backend!,
                                        language: language))))),
                  if (isAdmin && onReviewReports != null)
                    ProfileOption(
                        backgroundColor: AppColors.headerBlue,
                        icon: Icons.rate_review_outlined,
                        label: t('評語舉報管理', 'Review reports', '评语举报管理'),
                        onTap: onReviewReports!),
                  if (isAdmin)
                    ProfileOption(
                        backgroundColor: AppColors.headerBlue,
                        icon: Icons.admin_panel_settings_outlined,
                        label: t('管理員後台', 'Admin dashboard', '管理员后台'),
                        onTap: onAdminReports),
                  if (isAdmin) ...[
                    ProfileOption(
                        backgroundColor: AppColors.headerBlue,
                        icon: Icons.cloud_done_outlined,
                        label: t('雲端健康檢查', 'Cloud health check', '云端健康检查'),
                        onTap: onCloudHealth),
                  ],
                  if (isSignedIn) ...[
                    if (onDeleteAccount != null)
                      ProfileOption(
                          icon: Icons.person_remove_outlined,
                          label: t('刪除帳戶', 'Delete account', '删除账户'),
                          onTap: onDeleteAccount ?? () {}),
                    const SizedBox(height: 14),
                    ProfileOption(
                        icon: Icons.logout,
                        label: t('登出', 'Sign out', '登出'),
                        onTap: onSignOut),
                  ],
                ])),
      ],
    );
  }
}

class CloudHealthPage extends StatefulWidget {
  const CloudHealthPage(
      {required this.language, required this.backend, super.key});

  final String language;
  final FirebaseBackend? backend;

  @override
  State<CloudHealthPage> createState() => _CloudHealthPageState();
}

class _CloudHealthPageState extends State<CloudHealthPage> {
  bool _checking = false;
  List<String> _results = const [];

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _results = const [];
    });
    final backend = widget.backend;
    final results =
        backend == null ? ['Firebase 初始化：連線中'] : await backend.healthCheck();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _results = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: t('雲端健康檢查', 'Cloud health check', '云端健康检查')),
        const SizedBox(height: 12),
        CardBlock(
          child: Text(
            t(
                '用嚟確認 Firebase Auth、Firestore 同 Storage 基本狀態。朋友多人測試前可以先跑一次。',
                'Use this to check Firebase Auth, Firestore and Storage before multi-user testing.',
                '用来确认 Firebase Auth、Firestore 和 Storage 基本状态。朋友多人测试前可以先跑一次。'),
            style: const TextStyle(color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _checking ? null : _runCheck,
          icon: const Icon(Icons.cloud_sync_outlined),
          label: Text(_checking
              ? t('檢查中...', 'Checking...', '检查中...')
              : t('開始檢查', 'Run check', '开始检查')),
        ),
        const SizedBox(height: 12),
        ..._results.map(
          (result) => CardBlock(
            child: Row(
              children: [
                Icon(result.contains('OK') ? Icons.check_circle : Icons.info,
                    color: result.contains('OK')
                        ? AppColors.green
                        : AppColors.red),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(t.value(result),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class AdminReportsPage extends StatelessWidget {
  const AdminReportsPage({
    required this.language,
    required this.reports,
    required this.items,
    required this.conversations,
    required this.blockedUserIds,
    required this.onBlockItem,
    required this.onRestoreItem,
    required this.onBlockUser,
    required this.onUnblockUser,
    this.backend,
    this.isOwner = false,
    this.appState,
    this.accounts = const [],
    super.key,
  });

  final FirebaseBackend? backend;
  final bool isOwner;
  final String language;
  final List<ItemReport> reports;
  final List<BabyItem> items;
  final List<Conversation> conversations;
  final Set<String> blockedUserIds;
  final ValueChanged<BabyItem> onBlockItem;
  final ValueChanged<BabyItem> onRestoreItem;
  final ValueChanged<String> onBlockUser;
  final ValueChanged<String> onUnblockUser;
  final AppState? appState;
  final List<AccountProfile> accounts;

  BabyItem? _itemFor(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  int get _knownUserCount {
    final ids = <String>{};
    ids.addAll(accounts.map((account) => account.userId));
    for (final item in items) {
      ids.add(item.ownerUserId);
    }
    for (final conversation in conversations) {
      ids
        ..add(conversation.buyerUserId)
        ..add(conversation.sellerUserId);
    }
    return ids.length;
  }

  List<String> get _knownUserIds {
    final ids = <String>{};
    ids.addAll(accounts.map((account) => account.userId));
    for (final item in items) {
      ids.add(item.ownerUserId);
    }
    for (final conversation in conversations) {
      ids
        ..add(conversation.buyerUserId)
        ..add(conversation.sellerUserId);
    }
    return ids.toList()..sort();
  }

  void _openItemDetail(BuildContext context, BabyItem item) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SoftBackground(
        child: _liveDetail(() => AdminItemDetailPage(
              language: language,
              item: appState?.findItem(item.id) ?? item,
              reports:
                  reports.where((report) => report.itemId == item.id).toList(),
              onBlockItem: onBlockItem,
              onRestoreItem: onRestoreItem,
            )),
      ),
    ));
  }

  void _openUserDetail(BuildContext context, String userId) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SoftBackground(
        child: _liveDetail(() => AdminUserDetailPage(
              language: language,
              userId: userId,
              backend: backend,
              account: accounts.where((v) => v.userId == userId).firstOrNull,
              items: items.where((item) => item.ownerUserId == userId).toList(),
              conversations: conversations
                  .where((conversation) =>
                      conversation.buyerUserId == userId ||
                      conversation.sellerUserId == userId)
                  .toList(),
              reports: reports
                  .where((report) => report.reporterUserId == userId)
                  .toList(),
              isBlocked:
                  (appState?.blockedUserIds ?? blockedUserIds).contains(userId),
              onBlockUser: onBlockUser,
              onUnblockUser: onUnblockUser,
            )),
      ),
    ));
  }

  Widget _liveDetail(Widget Function() build) => appState == null
      ? build()
      : ListenableBuilder(
          listenable: appState!,
          builder: (_, __) => appState!.isAdmin
              ? build()
              : Text(AppText(language)(
                  '管理權限已移除', 'Administrator access removed', '管理权限已移除')));

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    if (appState != null && !appState!.isAdmin) {
      return Text(t('管理權限已移除', 'Administrator access removed', '管理权限已移除'));
    }
    final activeItems =
        items.where((item) => item.listingStatus != ListingStatus.deleted);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: t('管理員後台', 'Admin dashboard', '管理员后台')),
        if (isOwner && backend != null)
          CardBlock(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => SoftBackground(
                      child: AdminMembersPage(
                          language: language,
                          backend: backend!,
                          accounts: accounts)))),
              child: Row(children: [
                const Icon(Icons.manage_accounts_outlined,
                    color: AppColors.action),
                const SizedBox(width: 12),
                Expanded(
                    child:
                        Text(t('管理其他管理員', 'Manage administrators', '管理其他管理员'))),
                const Icon(Icons.chevron_right)
              ])),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _AdminStat(
                label: AppText(language).value('用戶'),
                value: '$_knownUserCount',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SoftBackground(
                            child: ListView(
                                padding: const EdgeInsets.all(20),
                                children: [
                              PageHeader(title: t('用戶管理', 'Users', '用户管理')),
                              for (final uid in _knownUserIds)
                                ListTile(
                                    title: Text(accounts
                                            .where((v) => v.userId == uid)
                                            .firstOrNull
                                            ?.name ??
                                        uid),
                                    subtitle: Text(accounts
                                            .where((v) => v.userId == uid)
                                            .firstOrNull
                                            ?.email ??
                                        t('查看用戶詳情', 'View user details',
                                            '查看用户详情')),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => _openUserDetail(context, uid))
                            ]))))),
            _AdminStat(
                label: AppText(language).value('刊登'), value: '${items.length}'),
            _AdminStat(
                label: AppText(language).value('對話'),
                value: '${conversations.length}'),
            _AdminStat(
                label: AppText(language).value('舉報'),
                value: '${reports.length}'),
            _AdminStat(
                label: AppText(language).value('已下架'),
                value:
                    '${items.where((item) => item.listingStatus == ListingStatus.blocked).length}'),
            _AdminStat(
                label: AppText(language).value('已限制'),
                value: '${blockedUserIds.length}'),
          ],
        ),
        const SizedBox(height: 12),
        PageHeader(title: t('刊登管理', 'Listings', '刊登管理')),
        const SizedBox(height: 12),
        ...activeItems.map(
          (item) => CardBlock(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(
                          '${t.value(item.statusLabel)} · ${item.meta.split(' · ').map(t.value).join(' · ')}',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(
                          AppText(language)(
                              '狀態：${AppText(language).value(item.listingStatusLabel)}',
                              'Status: ${AppText(language).value(item.listingStatusLabel)}',
                              '状态：${AppText(language).value(item.listingStatusLabel)}'),
                          style: TextStyle(
                              color: item.listingStatusColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                if (item.listingStatus == ListingStatus.blocked)
                  TextButton.icon(
                    onPressed: () => onRestoreItem(item),
                    icon: const Icon(Icons.restore_outlined, size: 18),
                    label: Text(AppText(language).value('恢復')),
                  )
                else
                  TextButton.icon(
                    onPressed: () => onBlockItem(item),
                    icon: const Icon(Icons.block, size: 18),
                    label: Text(AppText(language).value('下架')),
                  ),
                TextButton(
                    onPressed: () => _openItemDetail(context, item),
                    child: Text(AppText(language).value('查看'))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        PageHeader(title: t('用戶管理', 'Users', '用户管理')),
        const SizedBox(height: 12),
        ..._knownUserIds.map(
          (userId) => CardBlock(
            onTap: () => _openUserDetail(context, userId),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${accounts.where((v) => v.userId == userId).firstOrNull?.name ?? userId}${blockedUserIds.contains(userId) ? ' · ${t('已限制', 'Restricted', '已限制')}' : ''}',
                    style: TextStyle(
                      color: blockedUserIds.contains(userId)
                          ? AppColors.red
                          : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (blockedUserIds.contains(userId))
                  OutlinedButton.icon(
                    onPressed: () => onUnblockUser(userId),
                    icon: const Icon(Icons.lock_open_outlined, size: 18),
                    label: Text(AppText(language).value('解除')),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => onBlockUser(userId),
                    icon: const Icon(Icons.person_off_outlined, size: 18),
                    label: Text(AppText(language).value('限制')),
                  ),
                TextButton(
                    onPressed: () => _openUserDetail(context, userId),
                    child: Text(AppText(language).value('查看'))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        PageHeader(title: t('舉報紀錄', 'Reports', '举报记录')),
        const SizedBox(height: 12),
        if (reports.isEmpty)
          CardBlock(
            child: Text(t('暫時未有舉報', 'No reports yet', '暂时未有举报'),
                style: const TextStyle(color: AppColors.muted)),
          )
        else
          ...reports.map((report) {
            final item = _itemFor(report.itemId);
            return CardBlock(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item?.title ?? report.itemId,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text(
                      AppText(language)(
                          '原因：${AppText(language).value(report.reason)}',
                          'Reason: ${AppText(language).value(report.reason)}',
                          '原因：${AppText(language).value(report.reason)}'),
                      style: const TextStyle(color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text(
                      AppText(language)(
                          '舉報者：${report.reporterUserId}',
                          'Reporter: ${report.reporterUserId}',
                          '举报者：${report.reporterUserId}'),
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (item != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openItemDetail(context, item),
                            icon: const Icon(Icons.visibility_outlined),
                            label: Text(AppText(language).value('睇物品')),
                          ),
                        ),
                      if (item != null) const SizedBox(width: 8),
                      if (item != null &&
                          item.listingStatus == ListingStatus.blocked)
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => onRestoreItem(item),
                            icon: const Icon(Icons.restore_outlined),
                            label: Text(AppText(language).value('恢復物品')),
                          ),
                        )
                      else if (item != null)
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => onBlockItem(item),
                            icon: const Icon(Icons.block),
                            label: Text(AppText(language).value('下架物品')),
                          ),
                        ),
                      if (item != null) const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: item == null
                              ? null
                              : blockedUserIds.contains(item.ownerUserId)
                                  ? () => onUnblockUser(item.ownerUserId)
                                  : () => onBlockUser(item.ownerUserId),
                          icon: Icon(
                            blockedUserIds.contains(item?.ownerUserId)
                                ? Icons.lock_open_outlined
                                : Icons.person_off_outlined,
                          ),
                          label: Text(
                            blockedUserIds.contains(item?.ownerUserId)
                                ? t('解除刊登者停權', 'Unrestrict owner', '解除发布者停权')
                                : t('停權刊登者', 'Restrict owner', '限制发布者'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class AdminItemDetailPage extends StatelessWidget {
  const AdminItemDetailPage({
    required this.item,
    required this.reports,
    required this.onBlockItem,
    required this.onRestoreItem,
    this.language = '繁體中文',
    super.key,
  });

  final BabyItem item;
  final List<ItemReport> reports;
  final ValueChanged<BabyItem> onBlockItem;
  final ValueChanged<BabyItem> onRestoreItem;

  final String language;
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: AppText(language)('刊登詳情', 'Listing details', '刊登详情')),
        const SizedBox(height: 12),
        CardBlock(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            InfoLine(
                icon: Icons.sell_outlined,
                text: AppText(language).value(item.statusLabel)),
            InfoLine(
                icon: Icons.info_outline,
                text:
                    '${AppText(language).value(item.listingStatusLabel)} · ${item.meta.split(' · ').map(AppText(language).value).join(' · ')}'),
            InfoLine(
                icon: Icons.category_outlined,
                text: AppText(language).value(item.category)),
            InfoLine(
                icon: Icons.cleaning_services_outlined,
                text: AppText(language).value(item.cleanliness)),
            InfoLine(
                icon: Icons.person_outline,
                text: AppText(language)('刊登用戶：${item.ownerUserId}',
                    'Owner: ${item.ownerUserId}', '刊登用户：${item.ownerUserId}')),
            if (item.swapWish != null)
              InfoLine(
                  icon: Icons.swap_horiz_outlined,
                  text: AppText(language)('想換：${item.swapWish}',
                      'Looking for: ${item.swapWish}', '想换：${item.swapWish}')),
            const SizedBox(height: 8),
            Text(item.description,
                style: const TextStyle(color: AppColors.ink, height: 1.35)),
          ]),
        ),
        CardBlock(
          child: Row(
            children: [
              Expanded(
                child: Text(
                    AppText(language)('舉報：${reports.length}',
                        'Reports: ${reports.length}', '举报：${reports.length}'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (item.listingStatus == ListingStatus.blocked)
                FilledButton.tonalIcon(
                  onPressed: () => onRestoreItem(item),
                  icon: const Icon(Icons.restore_outlined),
                  label: Text(AppText(language).value('恢復刊登')),
                )
              else
                FilledButton.tonalIcon(
                  onPressed: () => onBlockItem(item),
                  icon: const Icon(Icons.block),
                  label: Text(AppText(language).value('下架刊登')),
                ),
            ],
          ),
        ),
        if (reports.isNotEmpty) ...[
          const SizedBox(height: 8),
          PageHeader(
              title: AppText(language)('相關舉報', 'Related reports', '相关举报')),
          const SizedBox(height: 8),
          ...reports.map((report) => CardBlock(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        AppText(language)(
                            '原因：${AppText(language).value(report.reason)}',
                            'Reason: ${AppText(language).value(report.reason)}',
                            '原因：${AppText(language).value(report.reason)}'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        AppText(language)(
                            '舉報用戶：${report.reporterUserId}',
                            'Reporter: ${report.reporterUserId}',
                            '举报用户：${report.reporterUserId}'),
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 13)),
                  ],
                ),
              )),
        ],
      ],
    );
  }
}

class AdminUserDetailPage extends StatelessWidget {
  const AdminUserDetailPage({
    this.account,
    this.backend,
    required this.userId,
    required this.items,
    required this.conversations,
    required this.reports,
    required this.isBlocked,
    required this.onBlockUser,
    required this.onUnblockUser,
    this.language = '繁體中文',
    super.key,
  });

  final AccountProfile? account;
  final FirebaseBackend? backend;
  final String userId;
  final List<BabyItem> items;
  final List<Conversation> conversations;
  final List<ItemReport> reports;
  final bool isBlocked;
  final ValueChanged<String> onBlockUser;
  final ValueChanged<String> onUnblockUser;

  final String language;
  @override
  Widget build(BuildContext context) {
    if (backend?.enabled == true) {
      return StreamBuilder<Map<String, dynamic>?>(
          stream: backend!.watchPrivateProfile(userId),
          builder: (context, snapshot) => _content(
              context,
              snapshot.hasData
                  ? AccountProfile.fromJson(
                      {...snapshot.data!, 'userId': userId})
                  : account));
    }
    return _content(context, account);
  }

  Widget _content(BuildContext context, AccountProfile? profile) {
    final t = AppText(language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: AppText(language)('用戶詳情', 'User details', '用户详情')),
        const SizedBox(height: 12),
        CardBlock(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile?.name ?? userId,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(
                  '${t('電郵', 'Email', '邮箱')}：${profile?.email ?? t('未提供／尚未同步', 'Not provided / not synced', '未提供／尚未同步')}'),
              if (profile?.phoneNumber != null)
                Text('${t('電話', 'Phone', '电话')}：${profile!.phoneNumber}'),
              Text(profile?.lastSeenAt != null
                  ? '${t('最後活動', 'Last active', '最后活动')}：${formatActivityTime(profile!.lastSeenAt!)}'
                  : '${t('最後登入', 'Last sign-in', '最后登录')}：${profile != null && profile.lastActiveAt.year > 1970 ? formatActivityTime(profile.lastActiveAt) : t('尚未有紀錄', 'Not recorded yet', '尚未有记录')}'),
              const SizedBox(height: 12),
              if (backend?.enabled == true) ...[
                ReputationPanel(
                    language: language,
                    userId: userId,
                    currentUserId: '',
                    reputationStream: backend!.watchReputation(userId),
                    onRetry: () => backend!.watchReputation(userId),
                    onReply: (_, __) async {}),
                const SizedBox(height: 12),
                AdminBoostGrantButton(
                    language: language, backend: backend!, userId: userId),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _AdminStat(
                      label: AppText(language)('刊登', 'Listings', '刊登'),
                      value: '${items.length}'),
                  _AdminStat(
                      label: AppText(language)('對話', 'Chats', '对话'),
                      value: '${conversations.length}'),
                  _AdminStat(
                      label: AppText(language)('舉報', 'Reports', '举报'),
                      value: '${reports.length}'),
                ],
              ),
              const SizedBox(height: 12),
              if (isBlocked)
                FilledButton.tonalIcon(
                  onPressed: () => onUnblockUser(userId),
                  icon: const Icon(Icons.lock_open_outlined),
                  label: Text(AppText(language).value('解除限制')),
                )
              else
                FilledButton.tonalIcon(
                  onPressed: () => onBlockUser(userId),
                  icon: const Icon(Icons.person_off_outlined),
                  label: Text(AppText(language).value('限制用戶')),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        PageHeader(
            title: AppText(language)('此用戶刊登', 'This user’s listings', '此用户刊登')),
        const SizedBox(height: 8),
        if (items.isEmpty)
          CardBlock(
              child: Text(AppText(language).value('暫時冇刊登'),
                  style: const TextStyle(color: AppColors.muted)))
        else
          ...items.map((item) => CardBlock(
                child: Text(
                    '${item.title} · ${AppText(language).value(item.listingStatusLabel)}',
                    style: TextStyle(
                        color: item.listingStatusColor,
                        fontWeight: FontWeight.w700)),
              )),
      ],
    );
  }
}

String formatActivityTime(DateTime date) {
  final local = date.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${pad(local.month)}-${pad(local.day)} ${pad(local.hour)}:${pad(local.minute)}';
}

class AdminBoostGrantButton extends StatefulWidget {
  const AdminBoostGrantButton(
      {required this.language,
      required this.backend,
      required this.userId,
      super.key});
  final String language, userId;
  final FirebaseBackend backend;
  @override
  State<AdminBoostGrantButton> createState() => _AdminBoostGrantButtonState();
}

class _AdminBoostGrantButtonState extends State<AdminBoostGrantButton> {
  bool _busy = false;
  String? _pendingGrantId;
  Future<void> _grant() async {
    final t = AppText(widget.language);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(t('贈送一次置頂？', 'Give one boost?', '赠送一次置顶？')),
                content: Text(t(
                    '用戶將可額外置頂一件刊登，原有免費置頂紀錄會保留。',
                    'The user can boost one extra listing. Their original free boost history is retained.',
                    '用户可额外置顶一件刊登，原有免费置顶记录将保留。')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('贈送', 'Give boost', '赠送')))
                ]));
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      _pendingGrantId ??=
          FirebaseFirestore.instance.collection('boostGrants').doc().id;
      await widget.backend
          .grantBoost(widget.userId, _pendingGrantId!)
          .timeout(const Duration(seconds: 20));
      _pendingGrantId = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('已贈送一次置頂', 'One boost granted', '已赠送一次置顶'))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(
                '未能確認贈送，請查看名額後再重試。',
                'Grant not confirmed. Check the balance before retrying.',
                '未能确认赠送，请查看名额后再重试。'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return StreamBuilder<Map<String, dynamic>?>(
        stream: widget.backend.watchPrivateProfile(widget.userId),
        builder: (c, s) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${t('可用贈送置頂', 'Gift boost credits', '可用赠送置顶')}：${s.hasData ? (s.data?['boostCredits'] ?? 0) : '—'}'),
              FilledButton.tonalIcon(
                  onPressed: _busy ? null : _grant,
                  icon: const Icon(Icons.rocket_launch_outlined),
                  label: Text(_busy
                      ? t('處理中…', 'Processing…', '处理中…')
                      : t('贈送一次置頂', 'Give one boost', '赠送一次置顶'))),
            ]));
  }
}

class AdminMembersPage extends StatefulWidget {
  const AdminMembersPage(
      {required this.language,
      required this.backend,
      required this.accounts,
      super.key});
  final String language;
  final FirebaseBackend backend;
  final List<AccountProfile> accounts;
  @override
  State<AdminMembersPage> createState() => _AdminMembersPageState();
}

class _AdminMembersPageState extends State<AdminMembersPage> {
  late final _stream = widget.backend.watchAdminMembers();
  String? _busyUid;
  Future<void> _set(AccountProfile account, bool grant) async {
    if (_busyUid != null) return;
    final t = AppText(widget.language);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(grant
                    ? t('加入管理員？', 'Add administrator?', '加入管理员？')
                    : t('移除管理員？', 'Remove administrator?', '移除管理员？')),
                content: Text(
                    '${account.name}\n${account.email ?? account.phoneNumber ?? ''}'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(t('確認', 'Confirm', '确认')))
                ]));
    if (confirmed != true || !mounted) return;
    setState(() => _busyUid = account.userId);
    try {
      await widget.backend
          .setAdminMember(account.userId, grant)
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(
                '未能更改權限，請確認擁有人登入及連線。',
                'Could not change access. Check your owner sign-in and connection.',
                '未能更改权限，请确认拥有人登录和连接。'))));
      }
    } finally {
      if (mounted) setState(() => _busyUid = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return StreamBuilder<Map<String, bool>>(
        stream: _stream,
        builder: (c, s) =>
            ListView(padding: const EdgeInsets.all(20), children: [
              PageHeader(
                  title: t('管理其他管理員', 'Manage administrators', '管理其他管理员')),
              Text(t(
                  '只有指定擁有人可更改管理權限。一般管理員可處理用戶、刊登及贈送置頂。',
                  'Only the designated owners can change admin access. Administrators can manage users, listings and gift boosts.',
                  '只有指定拥有人可更改管理权限，一般管理员可处理用户、刊登和赠送置顶。')),
              const SizedBox(height: 16),
              if (s.hasError)
                Text(t(
                    '無法讀取管理員名單', 'Could not load administrators', '无法读取管理员名单'))
              else if (!s.hasData)
                const Center(child: CircularProgressIndicator())
              else ...[
                for (final account in widget.accounts)
                  ListTile(
                      title: Text(account.name),
                      subtitle: Text(account.email ??
                          account.phoneNumber ??
                          t('未提供聯絡資料', 'No contact details recorded',
                              '未提供联系资料')),
                      trailing: account.email == 'jtccheung5@gmail.com' ||
                              account.phoneNumber == '+85269274083'
                          ? Text(t('擁有人', 'Owner', '拥有人'))
                          : TextButton(
                              onPressed: _busyUid != null
                                  ? null
                                  : () => _set(
                                      account, s.data![account.userId] != true),
                              child: Text(s.data![account.userId] == true
                                  ? t('移除', 'Remove', '移除')
                                  : t('加入', 'Add', '加入')))),
              ]
            ]));
  }
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({required this.label, required this.value, this.onTap});

  final VoidCallback? onTap;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 74,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white),
          ),
          child: Column(
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(label,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ],
          ),
        ));
  }
}

class LegalPage extends StatelessWidget {
  const LegalPage(
      {required this.language,
      required this.documentId,
      required this.title,
      required this.sections,
      super.key});

  final String language;
  final String documentId;
  final String title;
  final List<String> sections;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: title),
        const SizedBox(height: 12),
        CardBlock(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...sections.map(
                (section) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(
                              color: AppColors.action,
                              fontWeight: FontWeight.w900)),
                      Expanded(
                        child: Text(section,
                            style: const TextStyle(
                                color: AppColors.ink, height: 1.45)),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => SoftBackground(
                          child: SupportContactPage(language: language)))),
                  icon: const Icon(Icons.support_agent_outlined),
                  label: Text(AppText(language)(
                      '聯絡客服／資料申請', 'Support / privacy request', '联系客服／资料申请'))),
              Text(
                AppText(language)(
                  '文件版本：$legalRevision',
                  'Document version: $legalRevision',
                  '文件版本：$legalRevision',
                ),
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 8),
              SelectableText(legalDocumentUrl(documentId, language),
                  style:
                      const TextStyle(fontSize: 14, color: AppColors.action)),
              TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                        text: legalDocumentUrl(documentId, language)));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(AppText(language)(
                              '公開連結已複製', 'Public link copied', '公开链接已复制'))));
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: Text(AppText(language)(
                      '複製公開連結', 'Copy public link', '复制公开链接'))),
            ],
          ),
        ),
      ],
    );
  }
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage(
      {this.appState,
      required this.language,
      required this.items,
      required this.onToggleFavorite,
      super.key});
  final AppState? appState;
  final String language;
  final List<BabyItem> items;
  final ValueChanged<BabyItem> onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    if (appState != null) {
      return ListenableBuilder(
          listenable: appState!, builder: (context, _) => _build(context));
    }
    return _build(context);
  }

  Widget _build(BuildContext context) {
    final items = appState?.favorites ?? this.items;
    final t = AppText(language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: t('我的收藏', 'My favorites', '我的收藏')),
        const SizedBox(height: 16),
        if (items.isEmpty)
          CardBlock(
            child: Text(t('暫時未有收藏物品', 'No favorites yet', '暂时没有收藏物品'),
                style: const TextStyle(color: AppColors.muted)),
          )
        else
          ...items.map(
            (item) => ItemTile(
              language: language,
              title: item.title,
              meta: item.meta,
              status: item.statusLabel,
              trust: item.trustLine,
              sampleColor: item.sampleColor,
              sampleIcon: item.sampleIcon,
              photoPath: item.primaryPhotoPath,
              dense: true,
              trailing: IconButton(
                tooltip: t('取消收藏', 'Remove from favorites', '取消收藏'),
                icon: const Icon(Icons.favorite, color: AppColors.action),
                onPressed: () => onToggleFavorite(item),
              ),
            ),
          ),
      ],
    );
  }
}

class LoginCard extends StatelessWidget {
  const LoginCard({required this.language, required this.onSignIn, super.key});
  final String language;
  final ValueChanged<String> onSignIn;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('登入 1212', 'Sign in to 1212', '登录 1212'),
              style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
              t(
                  '登入後，開始刊登同聯絡其他家長。',
                  'Sign in to post items and connect with other parents.',
                  '登录后，开始刊登和联系其他家长。'),
              style: const TextStyle(color: AppColors.muted, fontSize: 14)),
          const SizedBox(height: 12),
          PrimaryButton(
              label: t('使用 Apple 登入', 'Continue with Apple', '使用 Apple 登录'),
              icon: Icons.apple,
              onPressed: () => onSignIn('Apple')),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => onSignIn('Google'),
            icon: const Icon(Icons.g_mobiledata),
            label:
                Text(t('使用 Google 登入', 'Continue with Google', '使用 Google 登录')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => onSignIn('Phone'),
            icon: const Icon(Icons.phone_iphone),
            label: Text(t('使用手機號碼登入', 'Continue with phone', '使用手机号登录')),
          ),
        ],
      ),
    );
  }
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage(
      {required this.language,
      required this.appState,
      required this.onOpenConversation,
      required this.onOpenListings,
      required this.onChanged,
      this.onOpenItem,
      this.onOpenCircle,
      this.onPreferenceChanged,
      this.onOpenConversationNotice,
      this.onOpenNotificationSettings,
      this.onMarkAllRead,
      this.onLoadMore,
      this.hasMore,
      super.key});
  final String language;
  final AppState appState;
  final ValueChanged<Conversation> onOpenConversation;
  final ValueChanged<String>? onOpenItem, onOpenCircle;
  final void Function(String, bool)? onPreferenceChanged;
  final Future<void> Function(BuildContext, AppNotice)?
      onOpenConversationNotice;
  final VoidCallback? onOpenNotificationSettings;
  final VoidCallback onOpenListings, onChanged;
  final VoidCallback? onMarkAllRead, onLoadMore;
  final bool Function()? hasMore;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final t = AppText(language),
            events = appState.notices.values.toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final permission = appState.pushPermission;
        final pushBlocked = permission == AuthorizationStatus.denied ||
            permission == AuthorizationStatus.notDetermined;
        final labels = {
          'messages': t('私人訊息', 'Private messages', '私人消息'),
          'group_messages': t('群組訊息', 'Group messages', '群组消息'),
          'activity': t('交易及刊登動態', 'Trade and listing activity', '交易及刊登动态'),
          'saved_items': t('收藏物品已成交', 'Saved items completed', '收藏物品已成交'),
          'search_matches': t('搜尋配對新物品', 'New search matches', '搜索匹配新物品'),
          'push': t('手機推送通知', 'Phone push notifications', '手机推送通知')
        };
        return ListView(padding: const EdgeInsets.all(20), children: [
          PageHeader(title: t('通知中心', 'Notifications', '通知中心')),
          if (onPreferenceChanged != null)
            ExpansionTile(
                tilePadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune),
                title: Text(t('通知設定', 'Notification settings', '通知设置')),
                children: [
                  for (final entry in labels.entries)
                    SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.value),
                        value: appState.accountProfile
                                ?.notificationPreferences[entry.key] ??
                            notificationPreferenceDefaults[entry.key]!,
                        subtitle: entry.key == 'search_matches'
                            ? Text(t(
                                '開啟後，提醒你最近或已儲存搜尋嘅新物品。',
                                'Alerts for new items matching your recent or saved searches.',
                                '开启后，提醒最近或已保存搜索的新物品。'))
                            : entry.key == 'push'
                                ? Text(pushBlocked
                                    ? t(
                                        '手機通知權限未開。App 內通知仍然可用。',
                                        'Phone notifications are disabled in system settings. In-app notifications still work.',
                                        '手机通知权限未开启。应用内通知仍可使用。')
                                    : t(
                                        '需允許手機通知。App 內通知會保留。',
                                        'Requires notification permission. In-app notifications are kept.',
                                        '需允许手机通知。应用内通知会保留。'))
                                : null,
                        onChanged: (v) => onPreferenceChanged!(entry.key, v)),
                  if (pushBlocked && onOpenNotificationSettings != null)
                    TextButton.icon(
                        onPressed: onOpenNotificationSettings,
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(t('開啟手機通知設定',
                            'Open phone notification settings', '打开手机通知设置'))),
                ]),
          Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                  onPressed: events.isEmpty
                      ? null
                      : () {
                          if (onMarkAllRead != null) {
                            onMarkAllRead!();
                          } else {
                            appState.readAllNotices();
                            onChanged();
                          }
                        },
                  child: Text(t('全部標示已讀', 'Mark all read', '全部标示已读')))),
          if (events.isEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(t('暫時未有通知', 'No notifications yet', '暂时没有通知'))),
          for (final event in events)
            ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                leading: Icon(
                    switch (event.kind) {
                      'message' => Icons.chat_bubble_outline,
                      'circle' => Icons.groups_outlined,
                      'search_match' => Icons.saved_search,
                      'favorite_sold' => Icons.favorite_outline,
                      _ => Icons.notifications_outlined
                    },
                    color: AppColors.action),
                title: Text(
                    switch (event.kind) {
                      'message' => t('新訊息', 'New message', '新消息'),
                      'circle' => t('群組有新訊息', 'New group message', '群组有新消息'),
                      'search_match' => t('有符合搜尋嘅新物品',
                          'New item matching your search', '有符合搜索的新物品'),
                      'favorite_sold' => event.source['tradeType'] == 'free'
                          ? t('收藏物品已送出', 'Saved item given away', '收藏物品已送出')
                          : event.source['tradeType'] == 'swap'
                              ? t('收藏物品已交換', 'Saved item swapped', '收藏物品已交换')
                              : t('收藏物品已售出', 'Saved item sold', '收藏物品已售出'),
                      'review' => t('交易完成，可以評價',
                          'Trade complete — leave a review', '交易完成，可以评价'),
                      'swap' => t('交換提議更新', 'Swap offer updated', '交换提议更新'),
                      _ => t('刊登狀態更新', 'Listing status updated', '刊登状态更新')
                    },
                    style: TextStyle(
                        fontWeight: appState.readNoticeIds.contains(event.id)
                            ? FontWeight.normal
                            : FontWeight.bold)),
                subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          event.text.isEmpty
                              ? t('相片訊息', 'Photo message', '照片消息')
                              : event.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (!event.persisted)
                        Text(t('等待同步', 'Waiting to sync', '等待同步'),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted))
                    ]),
                trailing: appState.readNoticeIds.contains(event.id)
                    ? null
                    : const Icon(Icons.circle,
                        size: 8, color: AppColors.action),
                onTap: () {
                  final openConversation = onOpenConversationNotice;
                  if (openConversation != null &&
                      !const [
                        'listing',
                        'favorite_sold',
                        'search_match',
                        'circle'
                      ].contains(event.kind)) {
                    unawaited(openConversation(context, event));
                    return;
                  }
                  appState.readNotice(event.id);
                  onChanged();
                  if (event.kind == 'listing') {
                    onOpenListings();
                    return;
                  }
                  if (const ['favorite_sold', 'search_match']
                      .contains(event.kind)) {
                    onOpenItem?.call(event.targetId);
                    return;
                  }
                  if (event.kind == 'circle') {
                    onOpenCircle?.call(event.targetId);
                    return;
                  }
                  final c = appState.conversations
                      .where((c) => c.id == event.targetId)
                      .firstOrNull;
                  if (c != null) onOpenConversation(c);
                }),
          if (onLoadMore != null && hasMore?.call() == true)
            TextButton.icon(
                onPressed: onLoadMore,
                icon: const Icon(Icons.expand_more),
                label: Text(t('載入更早通知', 'Load older notifications', '加载更早通知'))),
        ]);
      });
}

class ListingManagementPage extends StatefulWidget {
  const ListingManagementPage(
      {this.pendingIds = const {},
      this.syncErrors = const {},
      this.onRetrySync,
      required this.language,
      required this.reviewedItemIds,
      required this.items,
      required this.onStatusChanged,
      required this.onReview,
      required this.onEdit,
      required this.onDelete,
      super.key});
  final Set<String> pendingIds;
  final Map<String, String> syncErrors;
  final VoidCallback? onRetrySync;
  final String language;
  final Set<String> reviewedItemIds;
  final List<BabyItem> items;
  final Future<bool> Function(BabyItem item, ListingStatus status)
      onStatusChanged;
  final ValueChanged<BabyItem> onReview;
  final ValueChanged<BabyItem> onEdit;
  final Future<bool> Function(BabyItem item) onDelete;

  @override
  State<ListingManagementPage> createState() => _ListingManagementPageState();
}

class _ListingManagementPageState extends State<ListingManagementPage> {
  late List<BabyItem> _items;

  @override
  void initState() {
    super.initState();
    _items = _visibleItems(widget.items);
  }

  @override
  void didUpdateWidget(ListingManagementPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _items = _visibleItems(widget.items);
  }

  List<BabyItem> _visibleItems(List<BabyItem> items) => items
      .where((item) => item.listingStatus != ListingStatus.deleted)
      .toList();

  final Set<String> _busy = {};

  Future<void> _changeStatus(BabyItem item, ListingStatus status) async {
    if (!_busy.add(item.id)) return;
    setState(() {});
    try {
      final changed = await widget.onStatusChanged(item, status);
      if (!changed || !mounted) return;
      setState(() {
        final index = _items.indexWhere((shown) => shown.id == item.id);
        if (index != -1) {
          _items[index] = _items[index].copyWith(listingStatus: status);
        }
      });
    } finally {
      _busy.remove(item.id);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: t('我的刊登', 'My listings', '我的刊登')),
        const SizedBox(height: 12),
        if (_items.isEmpty)
          CardBlock(
            child: Text(t('暫時未有刊登', 'No listings yet', '暂时没有刊登'),
                style: const TextStyle(color: AppColors.muted)),
          )
        else
          ..._items.map(
            (item) => ListingTile(
              pendingSync: widget.pendingIds.contains(item.id),
              syncError: widget.syncErrors[item.id],
              onRetrySync: widget.onRetrySync,
              language: widget.language,
              item: item,
              isBusy: _busy.contains(item.id),
              hasReviewed:
                  item.isReviewed || widget.reviewedItemIds.contains(item.id),
              onStatusChanged: (status) => _changeStatus(item, status),
              onReview: () => widget.onReview(item),
              onEdit: () => widget.onEdit(item),
              onDelete: () async {
                final deleted = await widget.onDelete(item);
                if (!deleted || !mounted) return;
                setState(
                    () => _items.removeWhere((shown) => shown.id == item.id));
              },
            ),
          ),
      ],
    );
  }
}

class RecordPage extends StatelessWidget {
  const RecordPage(
      {required this.language,
      required this.type,
      required this.conversations,
      required this.items,
      this.onOpenConversation,
      this.onOpenItem,
      super.key});
  final String language;
  final String type;
  final List<Conversation> conversations;
  final List<BabyItem> items;
  final ValueChanged<Conversation>? onOpenConversation;
  final ValueChanged<BabyItem>? onOpenItem;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    final isPurchase = type == '購買';
    final title = isPurchase
        ? t('購買紀錄', 'Purchase records', '购买记录')
        : t('售賣紀錄', 'Sales records', '售卖记录');
    final recordConversations = _uniqueConversations(conversations);
    final agreedPrices = {
      for (final c in recordConversations)
        if (c.priceOffer?.status == PriceOfferStatus.accepted)
          c.item.id: offerMoney(c.priceOffer!.amountCents)
    };
    final recordItems = items
        .where((item) => item.listingStatus == ListingStatus.completed)
        .toList(growable: false);
    final hasRecords =
        isPurchase ? recordConversations.isNotEmpty : recordItems.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: title),
        const SizedBox(height: 12),
        if (!hasRecords)
          CardBlock(
            child: Text(t('暫時未有$type紀錄', 'No records yet', '暂时没有记录'),
                style: const TextStyle(color: AppColors.muted)),
          )
        else if (isPurchase)
          ...recordConversations.map(
            (conversation) => ItemTile(
              language: language,
              title: conversation.item.title,
              meta: '${conversation.item.station} · 已完成',
              status: agreedPrices[conversation.item.id] ??
                  conversation.item.statusLabel,
              trust: conversation.isSwapOffer ? '交換完成' : '交易完成',
              sampleColor: conversation.item.sampleColor,
              sampleIcon: conversation.item.sampleIcon,
              photoPath: conversation.item.primaryPhotoPath,
              dense: true,
              onTap: () => onOpenConversation?.call(conversation),
            ),
          )
        else
          ...recordItems.map(
            (item) => ItemTile(
              language: language,
              title: item.title,
              meta: '${item.station} · 已完成',
              status: agreedPrices[item.id] ?? item.statusLabel,
              trust: _reviewSummary(item),
              sampleColor: item.sampleColor,
              sampleIcon: item.sampleIcon,
              photoPath: item.primaryPhotoPath,
              dense: true,
              onTap: () {
                final trade = recordConversations
                    .where((c) => c.item.id == item.id)
                    .firstOrNull;
                if (trade != null && onOpenConversation != null) {
                  onOpenConversation!(trade);
                } else {
                  onOpenItem?.call(item);
                }
              },
            ),
          ),
      ],
    );
  }

  List<Conversation> _uniqueConversations(List<Conversation> source) {
    final seen = <String>{};
    return source.where((conversation) {
      if (conversation.tag != '購買' && conversation.tag != '交換') return false;
      if (!_isCompletedConversation(conversation)) return false;
      return seen.add(conversation.item.id);
    }).toList(growable: false);
  }

  bool _isCompletedConversation(Conversation conversation) {
    return conversation.isCompleted;
  }

  String _reviewSummary(BabyItem item) {
    final t = AppText(language);
    if (item.receivedReviewRating == null) return t.value('等待對方評價');
    final note = item.receivedReviewNote?.trim();
    return note == null || note.isEmpty
        ? t(
            '收到評價 · ${item.receivedReviewRating} 星',
            'Review received · ${item.receivedReviewRating} stars',
            '收到评价 · ${item.receivedReviewRating} 星')
        : t(
            '收到評價 · ${item.receivedReviewRating} 星 · $note',
            'Review received · ${item.receivedReviewRating} stars · $note',
            '收到评价 · ${item.receivedReviewRating} 星 · $note');
  }
}

const kCircleMemberLimits = [100, 1000];

String newCircleInviteCode() =>
    base64UrlEncode(List<int>.generate(16, (_) => Random.secure().nextInt(256)))
        .replaceAll('=', '');

class ParentCircle {
  const ParentCircle(
      {required this.id,
      required this.name,
      this.description = '',
      this.isPublic = true,
      this.maxMembers = 1000,
      this.memberCount = 0,
      this.ownerUserId = '',
      this.isClosed = false,
      this.inviteCode});
  final String id;
  final String name;
  final String description;
  final bool isPublic;
  final bool isClosed;
  final int maxMembers;
  final int memberCount;
  final String ownerUserId;
  final String? inviteCode;
  bool get isFull => memberCount >= maxMembers;
  factory ParentCircle.fromJson(String id, Map<String, dynamic> data) =>
      ParentCircle(
          id: id,
          name: data['name'] as String? ?? '',
          description: data['description'] as String? ?? '',
          isPublic: data['isPublic'] as bool? ?? true,
          isClosed: data['isClosed'] == true,
          maxMembers: data['maxMembers'] as int? ?? 1000,
          memberCount: data['memberCount'] as int? ?? 0,
          ownerUserId: data['ownerUserId'] as String? ?? '',
          inviteCode: data['inviteCode'] as String?);
}

Future<(String, String, bool, int)?> showCreateParentGroupDialog(
    BuildContext context, String language) {
  final t = AppText(language);
  var name = '', description = '';
  var isPublic = true;
  var maxMembers = 100;
  return showDialog<(String, String, bool, int)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
                  title: Text(t('建立爸媽 Group', 'Create parent group', '建立爸妈群组')),
                  content: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(
                        maxLength: 40,
                        onChanged: (v) => update(() => name = v),
                        decoration: InputDecoration(
                            labelText: t('群組名稱 *', 'Group name *', '群组名称 *'))),
                    TextField(
                        maxLength: 160,
                        maxLines: 2,
                        onChanged: (v) => description = v,
                        decoration: InputDecoration(
                            labelText: t('簡介', 'About this group', '简介'))),
                    const SizedBox(height: 12),
                    SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                              value: true,
                              icon: const Icon(Icons.public),
                              label: Text(t('公開', 'Public', '公开'))),
                          ButtonSegment(
                              value: false,
                              icon: const Icon(Icons.lock_outline),
                              label: Text(t('私人', 'Private', '私人'))),
                        ],
                        selected: {
                          isPublic
                        },
                        onSelectionChanged: (v) =>
                            update(() => isPublic = v.single)),
                    const SizedBox(height: 8),
                    Text(isPublic
                        ? t(
                            '登入家長可在公開列表搵到並加入。',
                            'Signed-in parents can discover and join.',
                            '登录家长可在公开列表找到并加入。')
                        : t(
                            '唔會顯示喺公開列表；持有邀請碼先可以加入。邀請碼等同入群權限，請只私下分享。',
                            'Hidden from public listings. Anyone with the invite code can join, so share it privately.',
                            '不显示于公开列表；持有邀请码才可加入，请私下分享。')),
                    if (!isPublic)
                      Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                              t(
                                  '私人設定只適用於群組聊天；已公開刊登嘅物品仍然公開。',
                                  'Private settings protect group chat. Already-public listings stay public.',
                                  '私人设置仅适用于群聊，已公开刊登的物品仍然公开。'),
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.muted))),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                        initialValue: maxMembers,
                        decoration: InputDecoration(
                            labelText: t('人數上限（包括建立者）',
                                'Member limit (including you)', '人数上限（包括建立者）')),
                        items: [
                          for (final limit in kCircleMemberLimits)
                            DropdownMenuItem(
                                value: limit,
                                child: Text('$limit ${t('人', 'members', '人')}'))
                        ],
                        onChanged: (v) {
                          if (v != null) update(() => maxMembers = v);
                        }),
                  ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(t('取消', 'Cancel', '取消'))),
                    FilledButton(
                        onPressed: name.trim().length < 2
                            ? null
                            : () => Navigator.pop(dialogContext, (
                                  name.trim(),
                                  description.trim(),
                                  isPublic,
                                  maxMembers
                                )),
                        child: Text(t('建立並加入', 'Create and join', '建立并加入')))
                  ])));
}

class CirclePhotoImage extends StatefulWidget {
  const CirclePhotoImage(
      {required this.path, required this.language, super.key});
  final String path, language;
  @override
  State<CirclePhotoImage> createState() => _CirclePhotoImageState();
}

class _CirclePhotoImageState extends State<CirclePhotoImage> {
  late Future<Uint8List?> _bytes = _load();
  Future<Uint8List?> _load() => FirebaseStorage.instance
      .ref(widget.path)
      .getData(10 * 1024 * 1024)
      .timeout(const Duration(seconds: 20));
  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: FutureBuilder<Uint8List?>(
            future: _bytes,
            builder: (c, s) {
              if (s.hasError) {
                return TextButton.icon(
                    onPressed: () => setState(() => _bytes = _load()),
                    icon: const Icon(Icons.refresh),
                    label: Text(t('相片未能載入，點按重試',
                        'Photo unavailable. Tap to retry', '照片未能加载，点击重试')));
              }
              if (!s.hasData) {
                return const SizedBox(
                    width: 180,
                    height: 100,
                    child: Center(child: CircularProgressIndicator()));
              }
              return GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (c) => Scaffold(
                          backgroundColor: Colors.black,
                          appBar: AppBar(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white),
                          body: Center(
                              child: InteractiveViewer(
                                  child: Image.memory(s.data!)))))),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(s.data!,
                          width: 220, height: 180, fit: BoxFit.cover)));
            }));
  }
}

class ParentCirclesPage extends StatefulWidget {
  const ParentCirclesPage(
      {required this.language,
      required this.backend,
      this.initialCircleId,
      this.items = const [],
      this.onOpenItem,
      this.onReadCircle,
      this.onOpenMember,
      super.key});
  final void Function(String userId, String circleId)? onOpenMember;
  final ValueChanged<String>? onReadCircle;
  final String language;
  final FirebaseBackend? backend;
  final String? initialCircleId;
  final List<BabyItem> items;
  final ValueChanged<BabyItem>? onOpenItem;
  @override
  State<ParentCirclesPage> createState() => _ParentCirclesPageState();
}

class _RetryableGroupStream<T> extends StatefulWidget {
  const _RetryableGroupStream(
      {required this.sourceKey,
      required this.subscribe,
      required this.builder});

  final Object sourceKey;
  final Stream<T> Function() subscribe;
  final Widget Function(BuildContext, AsyncSnapshot<T>, VoidCallback) builder;

  @override
  State<_RetryableGroupStream<T>> createState() =>
      _RetryableGroupStreamState<T>();
}

class _RetryableGroupStreamState<T> extends State<_RetryableGroupStream<T>> {
  late Stream<T> _stream = widget.subscribe();

  @override
  void didUpdateWidget(covariant _RetryableGroupStream<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceKey != widget.sourceKey) _stream = widget.subscribe();
  }

  void _retry() => setState(() => _stream = widget.subscribe());

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
      key: ObjectKey(_stream),
      stream: _stream,
      builder: (context, snapshot) =>
          widget.builder(context, snapshot, _retry));
}

class _ParentCirclesPageState extends State<ParentCirclesPage> {
  int _circleLimit = 50, _messageLimit = 100;
  final List<String> _draftPhotos = [];
  final List<PendingCirclePhotos> _photoOutbox = [];
  final Set<String> _photoErrors = {};
  bool _sendingPhotos = false;
  Future<void> _photoPersistTail = Future.value();
  String? _photoOwnerUid;
  Timer? _photoRetry;

  Future<void> _restorePhotos() async {
    final uid = _user?.uid;
    if (uid == null) return;
    _photoRetry?.cancel();
    _photoOwnerUid = uid;
    _photoOutbox.clear();
    _draftPhotos.clear();
    _photoErrors.clear();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('1212_circle_photo_outbox_$uid');
    if (!mounted || _user?.uid != uid) return;
    if (raw != null) {
      try {
        final restored = (jsonDecode(raw) as List)
            .map((v) =>
                PendingCirclePhotos.fromJson(Map<String, dynamic>.from(v)))
            .where((v) => v.senderUid == uid)
            .toList();
        setState(() => _photoOutbox.addAll(restored));
      } catch (_) {
        return;
      }
    }
    _photoRetry =
        Timer.periodic(const Duration(seconds: 60), (_) => _flushPhotos());
    await _flushPhotos();
  }

  Future<void> _persistPhotos() async {
    final uid = _photoOwnerUid;
    if (uid == null) return;
    final value = jsonEncode(_photoOutbox.map((v) => v.toJson()).toList());
    _photoPersistTail = _photoPersistTail.catchError((_) {}).then((_) async {
      await (await SharedPreferences.getInstance())
          .setString('1212_circle_photo_outbox_$uid', value);
    });
    await _photoPersistTail;
  }

  Future<void> _flushPhotos() async {
    if (_sendingPhotos ||
        !_online ||
        _user?.uid != _photoOwnerUid ||
        !mounted) {
      return;
    }
    setState(() => _sendingPhotos = true);
    try {
      for (final pending in _photoOutbox.toList()) {
        if (!mounted || _user?.uid != pending.senderUid) break;
        try {
          await widget.backend!
              .sendCirclePhotos(pending)
              .timeout(const Duration(seconds: 50));
          // Retain local files until Firestore acknowledges the stable message ID.
          _photoOutbox.removeWhere((v) => v.id == pending.id);
          _photoErrors.remove(pending.id);
          await _persistPhotos();
          for (final path in pending.paths) {
            try {
              await File(path).delete();
            } catch (_) {}
          }
        } catch (_) {
          _photoErrors.add(pending.id);
        }
        if (mounted) setState(() {});
      }
    } finally {
      if (mounted) setState(() => _sendingPhotos = false);
    }
  }

  Future<void> _pickGroupPhotos() async {
    if (!_online || _draftPhotos.length >= 5) return;
    if (_photoOwnerUid != _user?.uid) await _restorePhotos();
    if (!mounted) return;
    final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(t('相簿', 'Photo library', '相册')),
                  onTap: () => Navigator.pop(c, ImageSource.gallery)),
              ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(t('影相', 'Take a photo', '拍照')),
                  onTap: () => Navigator.pop(c, ImageSource.camera)),
            ])));
    if (source == null || !mounted) return;
    final uid = _user!.uid, circleId = _selectedCircle;
    try {
      final picker = ImagePicker();
      final photos = source == ImageSource.gallery
          ? await picker.pickMultiImage(imageQuality: 82, maxWidth: 1600)
          : [
              if (await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 82,
                      maxWidth: 1600)
                  case final XFile photo)
                photo
            ];
      final dir = Directory(
          '${(await getApplicationDocumentsDirectory()).path}/circle_photos_local/$uid');
      await dir.create(recursive: true);
      for (final photo in photos.take(5 - _draftPhotos.length)) {
        if (!mounted || _user?.uid != uid || _selectedCircle != circleId) {
          return;
        }
        final path = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await File(photo.path).copy(path);
        setState(() => _draftPhotos.add(path));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t(
                '未能加入相片，請檢查相片權限。',
                'Could not add photos. Check photo permissions.',
                '未能加入照片，请检查照片权限。'))));
      }
    }
  }

  Future<void> _queueGroupPhotos(String circleId, String text) async {
    final uid = _user?.uid;
    if (uid == null || uid != _photoOwnerUid || _draftPhotos.isEmpty) return;
    final pending = PendingCirclePhotos(
        id: 'photo-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}',
        circleId: circleId,
        senderUid: uid,
        text: text,
        paths: List.of(_draftPhotos));
    _photoOutbox.add(pending);
    try {
      await _persistPhotos();
    } catch (_) {
      _photoOutbox.remove(pending);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('未能保存相片，請重試。',
                'Photos could not be saved. Please retry.', '未能保存照片，请重试。'))));
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _draftPhotos.clear();
      _messageController.clear();
    });
    await _flushPhotos();
  }

  Widget _photoComposer(String circleId) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_draftPhotos.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final path in _draftPhotos)
              Stack(children: [
                SizedBox(
                    width: 82,
                    height: 82,
                    child: Image.file(File(path), fit: BoxFit.cover)),
                Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton.filledTonal(
                        tooltip: t('移除相片', 'Remove photo', '移除照片'),
                        onPressed: () =>
                            setState(() => _draftPhotos.remove(path)),
                        icon: const Icon(Icons.close, size: 16)))
              ])
          ]),
        for (final pending in _photoOutbox.where((v) => v.circleId == circleId))
          CardBlock(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Wrap(spacing: 6, children: [
                  for (final path in pending.paths)
                    SizedBox(
                        width: 60,
                        height: 60,
                        child: Image.file(File(path),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.broken_image_outlined)))
                ]),
                if (pending.text.isNotEmpty) Text(pending.text),
                Text(_photoErrors.contains(pending.id)
                    ? t(
                        '相片未送出；保留喺此手機。',
                        'Photos not sent; saved on this phone.',
                        '照片未发送，保存在此手机。')
                    : t('相片等待上傳確認', 'Waiting for photo upload confirmation',
                        '照片等待上传确认')),
                TextButton.icon(
                    onPressed: _sendingPhotos ? null : _flushPhotos,
                    icon: const Icon(Icons.refresh),
                    label: Text(t('重試上傳', 'Retry upload', '重试上传')))
              ])),
      ]);
  final _messageController = TextEditingController();
  String? _selectedCircle;
  bool _busy = false;
  User? get _user {
    try {
      return Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  bool get _online => _user != null && widget.backend?.enabled == true;
  AppText get t => AppText(widget.language);
  @override
  void initState() {
    super.initState();
    _selectedCircle = widget.initialCircleId;
    _restorePhotos();
  }

  @override
  void dispose() {
    _photoRetry?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() work) async {
    if (_busy || !_online) return;
    setState(() => _busy = true);
    try {
      await work();
    } catch (error) {
      if (mounted) {
        final denied = error is FormatException ||
            (error is FirebaseException && error.code == 'permission-denied');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(denied
                ? t(
                    '未能加入：群組可能已滿、邀請碼無效或你未獲准加入。請向群主確認。',
                    'Could not join: the group may be full, the code may be invalid, or joining is restricted. Check with the owner.',
                    '未能加入：群组可能已满、邀请码无效或你未获准加入，请向群主确认。')
                : t(
                    '未能完成，請檢查連線或稍後再試。',
                    'Could not complete this. Check your connection and try again.',
                    '未能完成，请检查连接或稍后重试。'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final details = await showCreateParentGroupDialog(context, widget.language);
    if (details == null || !mounted) return;
    await _perform(() async {
      final id = await widget.backend!.createCircle(details.$1, details.$2,
          isPublic: details.$3, maxMembers: details.$4);
      if (mounted) {
        setState(() {
          _selectedCircle = id;
          _draftPhotos.clear();
          _messageController.clear();
        });
      }
    });
  }

  Future<void> _joinByCode() async {
    var code = '';
    final value = await showDialog<String>(
        context: context,
        builder: (c) => StatefulBuilder(
            builder: (context, update) => AlertDialog(
                    title:
                        Text(t('用邀請碼加入', 'Join with invite code', '使用邀请码加入')),
                    content: TextField(
                        autocorrect: false,
                        enableSuggestions: false,
                        onChanged: (v) => update(() => code = v.trim()),
                        decoration: InputDecoration(
                            labelText: t('邀請碼', 'Invite code', '邀请码'))),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: Text(t('取消', 'Cancel', '取消'))),
                      FilledButton(
                          onPressed: code.isEmpty
                              ? null
                              : () => Navigator.pop(c, code),
                          child: Text(t('加入', 'Join', '加入')))
                    ])));
    if (value == null || !mounted) return;
    await _perform(() async {
      final id = await widget.backend!.joinCircleByCode(value);
      if (mounted) {
        setState(() {
          _selectedCircle = id;
          _draftPhotos.clear();
          _messageController.clear();
        });
      }
    });
  }

  Future<void> _send({BabyItem? item}) async {
    final circleId = _selectedCircle;
    final text = item == null
        ? _messageController.text.trim()
        : t('分享刊登：${item.title}', 'Listing: ${item.title}',
            '分享刊登：${item.title}');
    if (circleId != null && item == null && _draftPhotos.isNotEmpty) {
      await _queueGroupPhotos(circleId, text);
      return;
    }
    if (text.isEmpty || circleId == null) return;
    await _perform(() async {
      await widget.backend!
          .sendCircleMessage(circleId, text, listingId: item?.id);
      if (mounted &&
          item == null &&
          _selectedCircle == circleId &&
          _messageController.text.trim() == text) {
        _messageController.clear();
      }
    });
  }

  Future<void> _shareListing() async {
    final own = widget.items
        .where((item) =>
            item.ownerUserId == _user?.uid &&
            item.listingStatus == ListingStatus.active)
        .toList();
    final item = await showModalBottomSheet<BabyItem>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
            child: SizedBox(
                height: 420,
                child: ListView(padding: const EdgeInsets.all(20), children: [
                  SectionTitle(t('分享我的刊登', 'Share my listing', '分享我的刊登')),
                  Text(
                      t(
                          '以下係已公開刊登；分享到私人群組唔會改變刊登可見性。',
                          'These listings are public. Sharing them in a private group does not change listing visibility.',
                          '以下为公开刊登，分享到私人群组不会改变刊登可见性。'),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted)),
                  if (own.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(t(
                            '暫時未有刊登。先發布物品，再喺圈子分享。',
                            'Post an item first, then share it with your circle.',
                            '先发布物品，再在圈子分享。'))),
                  for (final item in own)
                    ListTile(
                        title: Text(item.title),
                        subtitle: Text(t.value(item.statusLabel)),
                        leading: const Icon(Icons.inventory_2_outlined),
                        onTap: () => Navigator.pop(context, item)),
                ]))));
    if (item != null && mounted) await _send(item: item);
  }

  Future<void> _notifications(bool enabled) => _perform(() async {
        await widget.backend!.circleSubscription(_selectedCircle!).set(
            {'enabled': enabled, 'updatedAt': FieldValue.serverTimestamp()});
      });

  String _name(ParentCircle circle) => switch (circle.id) {
        'tai_koo' => t(circle.name, 'Tai Koo Parents', '太古爸妈圈'),
        'playgroup' => t(circle.name, 'Playgroup Swap Circle', 'Playgroup 交换圈'),
        'estate' => t(circle.name, 'Neighbourhood Handover Circle', '屋苑交收圈'),
        _ => circle.name,
      };

  Widget _room(ParentCircle circle, bool joined) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextButton.icon(
            onPressed: () => setState(() {
                  _selectedCircle = null;
                  _messageController.clear();
                  _draftPhotos.clear();
                }),
            icon: const Icon(Icons.arrow_back),
            label: Text(t('返回群組', 'Back to groups', '返回群组'))),
        Row(children: [
          Expanded(child: SectionTitle(_name(circle))),
          if (joined && circle.ownerUserId == _user?.uid)
            IconButton(
                key: const ValueKey('manage-circle'),
                tooltip: t('群組管理', 'Group management', '群组管理'),
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SoftBackground(
                        child: GroupManagementPage(
                            groupId: circle.id,
                            language: widget.language,
                            backend: widget.backend!,
                            currentUserId: _user!.uid,
                            onOpenMember: widget.onOpenMember)))))
        ]),
        Text(
            '${circle.isPublic ? t('公開群組', 'Public group', '公开群组') : t('私人群組', 'Private group', '私人群组')} · ${circle.memberCount}/${circle.maxMembers} ${t('人', 'members', '人')}',
            style: const TextStyle(color: AppColors.muted)),
        if (!circle.isPublic &&
            joined &&
            circle.ownerUserId == _user?.uid &&
            circle.inviteCode != null)
          TextButton.icon(
              icon: const Icon(Icons.copy),
              label: Text(t('複製邀請碼', 'Copy invite code', '复制邀请码')),
              onPressed: () async {
                await Clipboard.setData(
                    ClipboardData(text: circle.inviteCode!));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(t(
                          '已複製邀請碼，請只私下分享。',
                          'Invite code copied. Share it privately.',
                          '已复制邀请码，请私下分享。'))));
                }
              }),
        if (circle.description.isNotEmpty) Text(t.value(circle.description)),
        const SizedBox(height: 8),
        if (!joined) ...[
          Text(t(
              '加入後就可以聊天、分享刊登。訊息只供已加入家長閱讀。',
              'Join to chat and share listings. Messages are visible to members.',
              '加入后可以聊天、分享刊登。消息仅供成员阅读。')),
          FilledButton.icon(
              key: const ValueKey('join-circle'),
              onPressed: _busy || !_online || circle.isFull
                  ? null
                  : () => _perform(() => widget.backend!.joinCircle(circle.id)),
              icon: const Icon(Icons.group_add),
              label: Text(circle.isFull
                  ? t('群組已滿', 'Group full', '群组已满')
                  : t('加入群組', 'Join group', '加入群组'))),
        ] else ...[
          Row(children: [
            Expanded(
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: widget.backend!
                        .circleSubscription(circle.id)
                        .snapshots(),
                    builder: (context, snapshot) => SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(t('新訊息通知', 'Notifications', '新消息通知')),
                        value: snapshot.data?.data()?['enabled'] == true,
                        onChanged: _busy || snapshot.hasError
                            ? null
                            : _notifications))),
            TextButton(
                onPressed: _busy || circle.ownerUserId == _user?.uid
                    ? null
                    : () async {
                        final yes = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                                    title: Text(
                                        t('離開圈子？', 'Leave circle?', '离开圈子？')),
                                    content: Text(t(
                                        '之前嘅訊息會保留。你可以稍後重新加入。',
                                        'Existing messages stay in the circle. You can rejoin later.',
                                        '之前的消息会保留，可以稍后重新加入。')),
                                    actions: [
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: Text(t('取消', 'Cancel', '取消'))),
                                      TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: Text(t('離開', 'Leave', '离开')))
                                    ]));
                        if (yes == true && mounted) {
                          await _perform(
                              () => widget.backend!.leaveCircle(circle.id));
                        }
                      },
                child: Text(circle.ownerUserId == _user?.uid
                    ? t('建立者', 'Creator', '建立者')
                    : t('離開', 'Leave', '离开'))),
          ]),
          _RetryableGroupStream<List<CircleMessage>>(
              sourceKey: (widget.backend, _user?.uid, circle.id, _messageLimit),
              subscribe: () => widget.backend!
                  .watchCircleMessages(circle.id, limit: _messageLimit),
              builder: (context, snapshot, retry) {
                if (snapshot.hasError) {
                  return _loadError(
                      t('未能載入訊息。', 'Could not load messages.', '无法加载消息。'),
                      retry);
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data!;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final lifecycle = WidgetsBinding.instance.lifecycleState;
                  if (mounted &&
                      context.mounted &&
                      ModalRoute.of(context)?.isCurrent == true &&
                      (lifecycle == null ||
                          lifecycle == AppLifecycleState.resumed)) {
                    widget.onReadCircle?.call(circle.id);
                  }
                });
                if (messages.isEmpty) {
                  return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(t('第一個留言由你開始。', 'Start the conversation.',
                          '第一个留言由你开始。')));
                }
                return Column(children: [
                  if (messages.length >= _messageLimit)
                    TextButton.icon(
                        key: const ValueKey('older-group-messages'),
                        onPressed: () => setState(() => _messageLimit += 100),
                        icon: const Icon(Icons.history),
                        label:
                            Text(t('載入更早訊息', 'Load older messages', '加载更早消息'))),
                  SizedBox(
                      height: 340,
                      child: ListView.builder(
                          reverse: true,
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final message =
                                messages[messages.length - 1 - index];
                            BabyItem? shared;
                            for (final item in widget.items) {
                              if (item.id == message.listingId) {
                                shared = item;
                                break;
                              }
                            }
                            final listing = shared;
                            final mine = message.senderUserId == _user?.uid;
                            return Column(
                                crossAxisAlignment: mine
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                      key: ValueKey(
                                          'member-${message.senderUserId}'),
                                      onLongPress: mine
                                          ? null
                                          : () => showSafetyReport(
                                              context, widget.backend!, widget.language,
                                              target: message.senderUserId,
                                              scope: 'parentCircles',
                                              sourceId: circle.id,
                                              messageId: message.id),
                                      onTap: mine || widget.onOpenMember == null
                                          ? null
                                          : () => widget.onOpenMember!(
                                              message.senderUserId, circle.id),
                                      child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 8),
                                          child: Text(
                                              mine
                                                  ? t('你', 'You', '你')
                                                  : message.senderName,
                                              style: TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                  color: mine
                                                      ? AppColors.muted
                                                      : AppColors.action)))),
                                  if (message.text.isNotEmpty)
                                    ChatBubble(text: message.text, mine: mine),
                                  for (final path in message.photoPaths)
                                    CirclePhotoImage(
                                        key: ValueKey(path),
                                        path: path,
                                        language: widget.language),
                                  if (message.listingId != null)
                                    CardBlock(
                                        onTap: listing == null ||
                                                widget.onOpenItem == null
                                            ? null
                                            : () => widget.onOpenItem!(listing),
                                        child: listing == null
                                            ? Text(t(
                                                '刊登已暫停或無法查看',
                                                'Listing is no longer available',
                                                '刊登已暂停或无法查看'))
                                            : Row(children: [
                                                SizedBox(
                                                    width: 58,
                                                    height: 58,
                                                    child: listing
                                                                .primaryPhotoPath ==
                                                            null
                                                        ? Icon(
                                                            listing.sampleIcon)
                                                        : CloudPhotoImage(
                                                            path: listing
                                                                .primaryPhotoPath!,
                                                            fallbackIcon:
                                                                listing
                                                                    .sampleIcon,
                                                            fit: BoxFit.cover)),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                    child: Text(listing.title)),
                                                PriceBadge(
                                                    label: t.value(
                                                        listing.statusLabel)),
                                              ])),
                                ]);
                          }))
                ]);
              }),
          _photoComposer(circle.id),
          Row(children: [
            IconButton(
                onPressed:
                    _busy || _draftPhotos.length >= 5 ? null : _pickGroupPhotos,
                tooltip: t('傳送相片', 'Send photos', '发送照片'),
                icon: const Icon(Icons.photo_library_outlined)),
            IconButton(
                onPressed: _busy ? null : _shareListing,
                icon: const Icon(Icons.add_box_outlined),
                tooltip: t('分享刊登', 'Share listing', '分享刊登')),
            Expanded(
                child: TextField(
                    controller: _messageController,
                    maxLength: 1000,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                        hintText: t('寫句訊息…', 'Write a message…', '写句消息…')))),
            IconButton(
                onPressed: _busy ? null : () => _send(),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send, color: AppColors.action)),
          ]),
        ],
      ]);

  Widget _loadError(String message, VoidCallback retry) => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(message),
            TextButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh),
                label: Text(t('重試', 'Retry', '重试'))),
          ]);

  @override
  Widget build(BuildContext context) {
    if (!_online) {
      return CardBlock(
          child: Text(t(
              '請先登入，先可以建立、加入同使用群組。',
              'Sign in to create, join and chat in parent groups.',
              '请先登录，再建立、加入和使用群组。')));
    }
    final selectedId = _selectedCircle;
    if (selectedId != null) {
      return _RetryableGroupStream<ParentCircle?>(
          sourceKey: (widget.backend, _user?.uid, selectedId),
          subscribe: () => widget.backend!.watchCircle(selectedId),
          builder: (context, group, retry) {
            if (group.hasError) {
              final denied = group.error is FirebaseException &&
                  (group.error as FirebaseException).code ==
                      'permission-denied';
              return Column(children: [
                if (denied)
                  Text(t('你而家冇權限查看呢個群組。',
                      'You do not have access to this group.', '你现在无权查看这个群组。'))
                else
                  _loadError(
                      t('未能載入群組。', 'Could not load group.', '无法加载群组。'), retry),
                TextButton(
                    onPressed: () => setState(() => _selectedCircle = null),
                    child: Text(t('返回群組列表', 'Back to groups', '返回群组列表')))
              ]);
            }
            if (group.connectionState != ConnectionState.waiting &&
                group.data == null) {
              return Column(children: [
                Text(t(
                    '群組已無法查看，請確認邀請或成員資格。',
                    'This group is not available. Check your invitation or membership.',
                    '无法查看群组，请确认邀请或成员资格。')),
                TextButton(
                    onPressed: () => setState(() => _selectedCircle = null),
                    child: Text(t('返回', 'Back', '返回')))
              ]);
            }
            if (!group.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (group.data!.isClosed) {
              return Column(children: [
                Text(t(
                    '群組已解散，訊息及相片已停止存取。',
                    'This group is closed. Messages and photos are no longer accessible.',
                    '群组已解散，消息及照片已停止存取。')),
                TextButton(
                    onPressed: () => setState(() => _selectedCircle = null),
                    child: Text(t('返回群組列表', 'Back to groups', '返回群组列表')))
              ]);
            }
            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: widget.backend!.circleMember(selectedId).snapshots(),
                builder: (context, member) =>
                    _room(group.data!, member.data?.exists == true));
          });
    }
    return _RetryableGroupStream<List<ParentCircle>>(
        sourceKey: (widget.backend, _user?.uid),
        subscribe: () => widget.backend!.watchMyCircles(),
        builder: (context, mine, retryMine) => _RetryableGroupStream<
                List<ParentCircle>>(
            sourceKey: (widget.backend, _user?.uid, _circleLimit),
            subscribe: () => widget.backend!.watchCircles(limit: _circleLimit),
            builder: (context, public, retryPublic) {
              final own = mine.data ?? <ParentCircle>[];
              final ownIds = own.map((group) => group.id).toSet();
              final others = (public.data ?? <ParentCircle>[])
                  .where((group) => !ownIds.contains(group.id))
                  .toList();
              Widget cards(List<ParentCircle> groups) => Column(children: [
                    for (final original in groups)
                      StreamBuilder<ParentCircle?>(
                          stream: widget.backend!.watchCircle(original.id),
                          builder: (context, live) {
                            final circle = live.data ?? original;
                            if (circle.isClosed) return const SizedBox.shrink();
                            return CardBlock(
                                margin: const EdgeInsets.only(bottom: 10),
                                onTap: () => setState(() {
                                      _selectedCircle = circle.id;
                                      _draftPhotos.clear();
                                      _messageController.clear();
                                    }),
                                child: Row(children: [
                                  const CircleAvatar(
                                      backgroundColor: AppColors.softPink,
                                      child: Icon(Icons.groups_2,
                                          color: AppColors.action)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        Text(
                                            '${circle.isPublic ? '' : '🔒 '}${_name(circle)}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        Text(
                                            '${circle.memberCount}/${circle.maxMembers} ${t('人', 'members', '人')}',
                                            style: const TextStyle(
                                                color: AppColors.muted,
                                                fontSize: 14)),
                                      ])),
                                  StreamBuilder<
                                          DocumentSnapshot<
                                              Map<String, dynamic>>>(
                                      stream: widget.backend!
                                          .circleMember(circle.id)
                                          .snapshots(),
                                      builder: (context, member) => Text(
                                          member.data?.exists == true
                                              ? t('已加入', 'Joined', '已加入')
                                              : t('查看／加入', 'View / join',
                                                  '查看／加入'),
                                          style: const TextStyle(
                                              color: AppColors.action,
                                              fontWeight: FontWeight.w600))),
                                  const Icon(Icons.chevron_right,
                                      color: AppColors.action),
                                ]));
                          }),
                  ]);
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: SectionTitle(
                              t('爸媽 Group', 'Parent groups', '爸妈群组'))),
                      FilledButton.icon(
                          key: const ValueKey('create-circle'),
                          onPressed: _busy ? null : _create,
                          icon: const Icon(Icons.add),
                          label: Text(t('建立群組', 'Create group', '建立群组')))
                    ]),
                    TextButton.icon(
                        onPressed: _busy ? null : _joinByCode,
                        icon: const Icon(Icons.vpn_key_outlined),
                        label: Text(t('用邀請碼加入私人群組',
                            'Join a private group with a code', '用邀请码加入私人群组'))),
                    if (mine.hasError)
                      _loadError(
                          t('未能載入我嘅群組。', 'Could not load your groups.',
                              '无法加载我的群组。'),
                          retryMine),
                    if (own.isNotEmpty) ...[
                      SectionTitle(t('我的群組', 'My groups', '我的群组')),
                      cards(own)
                    ],
                    const SizedBox(height: 12),
                    SectionTitle(t('公開群組', 'Public groups', '公开群组')),
                    if (public.hasError)
                      _loadError(
                          t('未能載入公開群組。', 'Could not load public groups.',
                              '无法加载公开群组。'),
                          retryPublic)
                    else if (!public.hasData ||
                        (!mine.hasData && !mine.hasError))
                      const Center(child: CircularProgressIndicator())
                    else if (others.isNotEmpty)
                      cards(others)
                    else if (mine.hasData)
                      Text(t('暫時未有其他公開群組。', 'No other public groups yet.',
                          '暂时没有其他公开群组。')),
                    if ((public.data?.length ?? 0) >= _circleLimit)
                      TextButton.icon(
                          key: const ValueKey('more-public-groups'),
                          onPressed: () => setState(() => _circleLimit += 50),
                          icon: const Icon(Icons.expand_more),
                          label:
                              Text(t('載入更多群組', 'Load more groups', '加载更多群组'))),
                  ]);
            }));
  }
}

class ChildProfilePage extends StatefulWidget {
  const ChildProfilePage(
      {required this.language,
      required this.ageRange,
      required this.onAgeRangeChanged,
      super.key});
  final String language;
  final String ageRange;
  final ValueChanged<String> onAgeRangeChanged;

  @override
  State<ChildProfilePage> createState() => _ChildProfilePageState();
}

class _ChildProfilePageState extends State<ChildProfilePage> {
  late String _ageRange;

  @override
  void initState() {
    super.initState();
    _ageRange = widget.ageRange;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(
            title: t('小朋友年齡設定', 'Child age settings', '小朋友年龄设置'),
            subtitle: t(
                '會用嚟優先推薦啱年齡嘅用品。',
                'Used to recommend age-matched items first.',
                '会用来优先推荐合适年龄的用品。')),
        const SizedBox(height: 12),
        CardBlock(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('優先顯示嘅年齡', 'Preferred age range', '优先显示的年龄'),
                  style: const TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 15)),
              const SizedBox(height: 8),
              Text(
                  _ageRange.isEmpty
                      ? t(
                          '未設定年齡偏好。揀選後，首頁會優先顯示相符物品。',
                          'No age preference set. Choose one to prioritize matching items on Home.',
                          '尚未设置年龄偏好。选择后，首页会优先显示相符物品。')
                      : t(
                          '目前推薦：${t.value(_ageRange)} 玩具、繪本、出行用品',
                          'Currently recommending: ${t.value(_ageRange)} toys, books and travel items',
                          '目前推荐：${t.value(_ageRange)} 玩具、绘本、出行用品'),
                  style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final label in kAgeRanges)
                    ChoiceChip(
                      label: Text(t.value(label)),
                      selected: _ageRange == label,
                      onSelected: (_) {
                        setState(() => _ageRange = label);
                        widget.onAgeRangeChanged(label);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LanguagePage extends StatelessWidget {
  const LanguagePage(
      {required this.language, required this.onLanguageChanged, super.key});
  final String language;
  final ValueChanged<String> onLanguageChanged;

  @override
  Widget build(BuildContext context) =>
      LanguagePicker(language: language, onLanguageChanged: onLanguageChanged);
}

class LanguagePicker extends StatefulWidget {
  const LanguagePicker(
      {required this.language, required this.onLanguageChanged, super.key});
  final String language;
  final ValueChanged<String> onLanguageChanged;

  @override
  State<LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends State<LanguagePicker> {
  late String _language;

  @override
  void initState() {
    super.initState();
    _language = widget.language;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(_language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        PageHeader(title: t('語言', 'Language', '语言')),
        const SizedBox(height: 12),
        for (final label in kLanguages)
          LanguageTile(
            label: label,
            selected: _language == label,
            onTap: () {
              setState(() => _language = label);
              widget.onLanguageChanged(label);
            },
          ),
      ],
    );
  }
}

class CircleTile extends StatelessWidget {
  const CircleTile({required this.title, required this.subtitle, super.key});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const CircleAvatar(
          backgroundColor: AppColors.softBlue,
          child: Icon(Icons.groups_2_outlined, color: AppColors.blue),
        ),
        title: Text(title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class LanguageTile extends StatelessWidget {
  const LanguageTile(
      {required this.label, this.selected = false, this.onTap, super.key});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 10),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.ink))),
          if (selected) const Icon(Icons.check_circle, color: AppColors.green),
        ],
      ),
    );
  }
}

class PublishPreviewPage extends StatefulWidget {
  const PublishPreviewPage(
      {required this.language,
      required this.draft,
      required this.onPublish,
      super.key});
  final String language;
  final DraftListing draft;
  final Future<void> Function() onPublish;
  @override
  State<PublishPreviewPage> createState() => _PublishPreviewPageState();
}

class _PublishPreviewPageState extends State<PublishPreviewPage> {
  bool _publishing = false;
  String get language => widget.language;
  DraftListing get draft => widget.draft;
  Future<void> _publish() async {
    if (_publishing) return;
    setState(() => _publishing = true);
    try {
      await widget.onPublish();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(AppText(language)(
                '未能發布，資料仍保留，請重試。',
                'Could not publish. Your draft is kept; please retry.',
                '未能发布，草稿已保留，请重试。'))));
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  String _tradeText(AppText t) {
    switch (draft.tradeType) {
      case TradeType.free:
        return t('免費送贈', 'Free giveaway', '免费送赠');
      case TradeType.sale:
        return t(
            '出售 · HK\$${draft.price ?? 0}',
            'Selling · HK\$${draft.price ?? 0}',
            '出售 · HK\$${draft.price ?? 0}');
      case TradeType.swap:
        return t('以物易物', 'Swap items', '以物易物');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          PageHeader(
              title: t('預覽發布', 'Preview post', '预览发布'),
              subtitle: t('最後檢查資料，確認後就會刊登出去。', 'Final check before publishing.',
                  '最后检查资料，确认后就会刊登出去。')),
          const SizedBox(height: 12),
          CardBlock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (draft.photoPaths.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CloudPhotoImage(
                      path: draft.photoPaths.first,
                      fallbackIcon: Icons.photo_outlined,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                    draft.title.isEmpty
                        ? t('未命名 BB 物品', 'Unnamed baby item', '未命名 BB 物品')
                        : draft.title,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const SizedBox(height: 8),
                Text('${_tradeText(t)} · ${t.value(draft.condition)}',
                    style: const TextStyle(
                        color: AppColors.action, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                InfoLine(
                    icon: Icons.handshake_outlined,
                    text: draft.handover == '面交'
                        ? '${t.value(draft.handover)} · ${(draft.meetingStations.isNotEmpty ? draft.meetingStations : [
                            draft.station
                          ]).map((v) => t.value('$v站')).join(' / ')}'
                        : t.value(draft.handover)),
                if (draft.tradeType == TradeType.swap)
                  InfoLine(
                      icon: Icons.swap_horiz_outlined,
                      text: t(
                          '想換取：${draft.swapWish?.isEmpty == true ? '可再補充' : draft.swapWish}',
                          'Want to swap for: ${draft.swapWish?.isEmpty == true ? 'Can add later' : draft.swapWish}',
                          '想换取：${draft.swapWish?.isEmpty == true ? '可再补充' : draft.swapWish}')),
                InfoLine(
                    icon: Icons.notes_outlined,
                    text: draft.description.isEmpty
                        ? t('功能正常，可以繼續使用。', 'Works normally.', '功能正常，可以继续使用。')
                        : draft.description),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
                child: SecondaryButton(
                    label: t('返回修改', 'Back to edit', '返回修改'),
                    onPressed: () => Navigator.of(context).pop())),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('confirm-publish'),
                label: Text(_publishing
                    ? t('發布中…', 'Publishing…', '发布中…')
                    : t('確認發布', 'Publish', '确认发布')),
                icon: _publishing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline),
                onPressed: _publishing ? null : _publish,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PublishSuccessPage extends StatelessWidget {
  const PublishSuccessPage(
      {this.appState,
      this.onRetry,
      required this.language,
      required this.item,
      super.key});
  final AppState? appState;
  final VoidCallback? onRetry;
  final String language;
  final BabyItem item;

  @override
  Widget build(BuildContext context) {
    if (appState != null) {
      return ListenableBuilder(
          listenable: appState!, builder: (c, _) => _build(c));
    }
    return _build(context);
  }

  Widget _build(BuildContext context) {
    final pending = appState?.pendingListings.containsKey(item.id) ?? false;
    final shown = appState?.findItem(item.id) ?? item;
    final t = AppText(language);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 40),
        Icon(pending ? Icons.cloud_upload_outlined : Icons.check_circle,
            size: 78, color: pending ? AppColors.action : AppColors.green),
        const SizedBox(height: 16),
        Center(
            child: Text(
                pending
                    ? t('已保存，等待同步', 'Saved — sync pending', '已保存，等待同步')
                    : t('刊登成功', 'Posted successfully', '刊登成功'),
                style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink))),
        const SizedBox(height: 18),
        if (pending) ...[
          Text(t(
              '刊登已保存在此手機，未確認完整雲端同步。相片需已啟用雲端儲存先可以上傳。',
              'Saved on this phone. Full cloud sync is not confirmed. Photo uploads require enabled cloud storage.',
              '刊登已保存在此手机，尚未确认完整云端同步。相片需已启用云端存储才可以上传。')),
          if (onRetry != null)
            TextButton(
                onPressed: onRetry,
                child: Text(t('重試同步', 'Retry sync', '重试同步'))),
        ],
        ItemTile(
            language: language,
            title: item.title,
            meta: item.meta,
            status: item.statusLabel,
            trust: item.tradeType == TradeType.swap
                ? t('可接收交換提議', 'Open to swap offers', '可接收交换提议')
                : t.value(item.cleanliness),
            sampleColor: item.sampleColor,
            sampleIcon: item.sampleIcon,
            photoPath: shown.primaryPhotoPath,
            dense: true),
        const SizedBox(height: 16),
        PrimaryButton(
            label: t('返回首頁', 'Back home', '返回首页'),
            icon: Icons.home_outlined,
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst)),
      ],
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader(
      {required this.title, this.subtitle, this.trailing, super.key});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (Navigator.of(context).canPop())
          IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back_ios_new)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink));
  }
}

class CloudPhotoImage extends StatefulWidget {
  const CloudPhotoImage(
      {required this.path,
      required this.fallbackIcon,
      this.height,
      this.width,
      this.fit = BoxFit.cover,
      this.retryLanguage,
      super.key});
  final String path;
  final IconData fallbackIcon;
  final double? height;
  final double? width;
  final BoxFit fit;
  final String? retryLanguage;

  @override
  State<CloudPhotoImage> createState() => _CloudPhotoImageState();
}

class _CloudPhotoImageState extends State<CloudPhotoImage> {
  int _attempt = 0;

  Future<void> _retry(ImageProvider<Object> provider, String path) async {
    await provider.evict();
    if (!mounted || widget.path != path) return;
    setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final ImageProvider<Object> provider =
        isCloudPhotoPath(path) ? NetworkImage(path) : FileImage(File(path));
    final fallback = Icon(widget.fallbackIcon, color: AppColors.blue);
    final language = widget.retryLanguage;
    return Image(
        key: ValueKey((path, _attempt)),
        image: provider,
        height: widget.height,
        width: widget.width,
        fit: widget.fit,
        frameBuilder: language == null
            ? null
            : (context, child, frame, synchronous) {
                if (synchronous || frame != null) return child;
                final t = AppText(language);
                return Center(
                    child: Icon(Icons.image_outlined,
                        color: AppColors.action,
                        semanticLabel: t('載入相片中', 'Loading photo', '正在加载照片')));
              },
        errorBuilder: (context, error, stackTrace) {
          if (language == null) return fallback;
          final t = AppText(language);
          return Center(
              child: Card(
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        fallback,
                        Text(t('未能載入相片', 'Could not load photo', '无法加载照片'),
                            textAlign: TextAlign.center),
                        TextButton.icon(
                            onPressed: () => _retry(provider, path),
                            icon: const Icon(Icons.refresh),
                            label: Text(
                                t('重試載入相片', 'Retry loading photo', '重试加载照片'))),
                      ]))));
        });
  }
}

class ActionCard extends StatelessWidget {
  const ActionCard(
      {required this.title,
      required this.subtitle,
      required this.color,
      this.onTap,
      super.key});
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink)),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
    if (onTap == null) {
      return card;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }
}

class ItemPhotoCard extends StatelessWidget {
  const ItemPhotoCard(
      {required this.item,
      required this.language,
      required this.onTap,
      required this.onFavorite,
      super.key});
  final BabyItem item;
  final String language;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('photo-card-${item.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(fit: StackFit.expand, children: [
                      Container(
                          color: item.sampleColor,
                          child: item.primaryPhotoPath == null
                              ? Icon(item.sampleIcon,
                                  size: 60, color: AppColors.blue)
                              : CloudPhotoImage(
                                  path: item.primaryPhotoPath!,
                                  fit: BoxFit.cover,
                                  fallbackIcon: item.sampleIcon)),
                      Positioned(
                          top: 4,
                          right: 4,
                          child: IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: .95),
                                  minimumSize: const Size(44, 44)),
                              tooltip: item.isFavorite
                                  ? t('取消收藏', 'Remove favorite', '取消收藏')
                                  : t('收藏', 'Favorite', '收藏'),
                              onPressed: onFavorite,
                              icon: Icon(
                                  item.isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: AppColors.action,
                                  size: 22))),
                    ]))),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 44 * scale),
                          child: Text(item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink))),
                      const SizedBox(height: 4),
                      PriceBadge(label: t.value(item.statusLabel)),
                      const SizedBox(height: 6),
                      Text(
                          '${t.value(item.ageRange)} · ${t.value(item.condition)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.muted,
                              height: 1.45)),
                      Text(
                          item.effectiveMeetingStations.isEmpty
                              ? t.value(item.station)
                              : item.effectiveMeetingStations
                                  .map((v) => t.value('$v站'))
                                  .join(' / '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.muted)),
                    ])),
            const SizedBox(height: 8),
          ]),
        ));
  }
}

class ItemTile extends StatelessWidget {
  const ItemTile({
    this.language = '繁體中文',
    required this.title,
    required this.meta,
    required this.status,
    this.trust,
    this.sampleColor = AppColors.softBlue,
    this.sampleIcon = Icons.toys,
    this.photoPath,
    this.isFavorite,
    this.onToggleFavorite,
    this.onTap,
    this.trailing,
    this.dense = false,
    super.key,
  });
  final String language;
  final String title;
  final String meta;
  final String status;
  final String? trust;
  final Color sampleColor;
  final IconData sampleIcon;
  final String? photoPath;
  final bool? isFavorite;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    final displayMeta = meta.split(' · ').map(t.value).join(' · ');
    final displayTrust =
        const ['4.8 分 · 皇冠家庭', '4.8 分 · 交收準時 · 物品乾淨'].contains(trust)
            ? ''
            : (trust ?? '')
                .split(' · ')
                .where((v) => v != '剛剛刊登')
                .map(t.value)
                .join(' · ');
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
            width: dense ? 76 : 100,
            height: dense ? 76 : 100,
            decoration: BoxDecoration(
                color: sampleColor, borderRadius: BorderRadius.circular(10)),
            clipBehavior: Clip.antiAlias,
            child: photoPath == null
                ? Icon(sampleIcon, color: AppColors.blue, size: 32)
                : CloudPhotoImage(
                    path: photoPath!,
                    fallbackIcon: sampleIcon,
                    fit: BoxFit.cover)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink)),
          const SizedBox(height: 6),
          PriceBadge(label: t.value(status)),
          const SizedBox(height: 6),
          Text(displayMeta,
              maxLines: dense ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.muted, height: 1.45)),
          if (displayTrust.isNotEmpty)
            Text(displayTrust,
                style:
                    const TextStyle(fontSize: 13, color: AppColors.purpleInk)),
        ])),
        if (trailing != null)
          trailing!
        else if (isFavorite != null && onToggleFavorite != null)
          IconButton(
              tooltip: isFavorite!
                  ? t('取消收藏', 'Remove from favorites', '取消收藏')
                  : t('收藏', 'Add to favorites', '收藏'),
              onPressed: onToggleFavorite,
              icon: Icon(isFavorite! ? Icons.favorite : Icons.favorite_border,
                  color: AppColors.action, size: 22)),
      ]),
    );
  }
}

class PriceBadge extends StatelessWidget {
  const PriceBadge({required this.label, super.key});
  final String label;

  bool get isFree => label == '免費' || label == 'Free';
  bool get isSwap => label == '可交換' || label == 'Swap';

  @override
  Widget build(BuildContext context) {
    return Text(label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: isFree ? AppColors.action : AppColors.ink));
  }
}

class AppTextField extends StatelessWidget {
  const AppTextField(
      {required this.label, required this.hint, this.controller, super.key});
  final String label;
  final String hint;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }
}

class HygieneNotice extends StatelessWidget {
  const HygieneNotice({this.language = '繁體中文', super.key});
  final String language;

  @override
  Widget build(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(AppText(language).value('餵食用品及日常護理只接受全新未使用物品'),
            style: const TextStyle(color: AppColors.muted)));
  }
}

class PhotoFirstCard extends StatelessWidget {
  const PhotoFirstCard(
      {required this.language,
      required this.photoCount,
      required this.previewPath,
      required this.onTap,
      required this.onCamera,
      required this.onGallery,
      this.onRemove,
      super.key});
  final String language;
  final int photoCount;
  final String? previewPath;
  final VoidCallback onTap;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback? onRemove;

  bool get hasPhoto => photoCount > 0;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
      onTap: onTap,
      child: Row(
        children: [
          Stack(children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                color: hasPhoto ? AppColors.softBlue : AppColors.softPink,
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: hasPhoto && previewPath != null
                  ? CloudPhotoImage(
                      path: previewPath!,
                      fallbackIcon: Icons.camera_alt_outlined,
                      fit: BoxFit.cover,
                    )
                  : const Icon(Icons.camera_alt_outlined,
                      size: 36, color: AppColors.action),
            ),
            if (hasPhoto && onRemove != null)
              Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    tooltip: t('移除主相', 'Remove cover photo', '移除主图'),
                    onPressed: onRemove,
                    icon: const Icon(Icons.close, size: 18),
                    style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: .9),
                        minimumSize: const Size(44, 44)),
                  )),
          ]),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    hasPhoto
                        ? t('已加入 $photoCount 張相片', '$photoCount photo(s) added',
                            '已加入 $photoCount 张相片')
                        : t('影相上架', 'Photo-first posting', '拍照发布'),
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const SizedBox(height: 6),
                Text(
                    hasPhoto
                        ? t(
                            '第一張係主相；下方可管理其他相片。',
                            'The first photo is your cover. Manage other photos below.',
                            '第一张为主图，下方可管理其他照片。')
                        : t(
                            '先加相片，協助分類同辨識包裝文字。',
                            'Add photos to help classify the item and read packaging text.',
                            '先添加照片，协助分类和识别包装文字。'),
                    style:
                        const TextStyle(color: AppColors.muted, height: 1.35)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: Text(t('影相', 'Camera', '拍照')),
                      onPressed: onCamera,
                    ),
                    ActionChip(
                      avatar:
                          const Icon(Icons.photo_library_outlined, size: 16),
                      label: Text(t('相簿', 'Gallery', '相簿')),
                      onPressed: onGallery,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SmartSuggestionCard extends StatelessWidget {
  const SmartSuggestionCard(
      {required this.language,
      required this.category,
      required this.recognizedText,
      required this.applied,
      required this.onRefresh,
      super.key});
  final String language, recognizedText;
  final String? category;
  final bool applied;
  final VoidCallback? onRefresh;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Icon(Icons.document_scanner_outlined,
                color: AppColors.action),
            Text(t('相片分類及文字', 'Photo category & text', '照片分类及文字'),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.ink)),
            IconButton(
                tooltip: t('重新辨識', 'Scan again', '重新识别'),
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh, size: 20)),
          ]),
      if (category != null) ...[
        const SizedBox(height: 8),
        Align(
            alignment: Alignment.centerLeft,
            child: MiniTrustChip(
                icon: Icons.category_outlined, label: t.value(category!))),
        Text(
            applied
                ? t('分類已填入，可自行修改。', 'Category filled in; you can change it.',
                    '分类已填入，可自行修改。')
                : t(
                    '以上係建議分類，請自行確認及選擇。',
                    'Suggested category. Confirm and choose it yourself.',
                    '以上为建议分类，请自行确认及选择。'),
            style: const TextStyle(fontSize: 14, color: AppColors.muted)),
      ],
      const SizedBox(height: 12),
      Text(t('辨識到嘅文字', 'Extracted text', '识别到的文字'),
          style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      if (recognizedText.isEmpty)
        Text(t('未有辨識到清晰文字。', 'No clear text was detected.', '尚未识别到清晰文字。'))
      else
        SelectableText(recognizedText, style: const TextStyle(fontSize: 15)),
      const SizedBox(height: 10),
      Text(
          t(
              '文字只在此顯示，不會自動加入刊登。請核對文字，並自行填寫標題、年齡、價錢、狀況及描述。',
              'Text is shown here and is not automatically added to your listing. Check it and enter the title, age, price, condition and description yourself.',
              '文字仅在此显示，不会自动加入刊登。请核对文字，并自行填写标题、年龄、价格、状况及描述。'),
          style: const TextStyle(fontSize: 13, color: AppColors.muted)),
    ]));
  }
}

class QuickStepLabel extends StatelessWidget {
  const QuickStepLabel({required this.step, required this.label, super.key});
  final String step;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.action,
              child: Text(step,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w800))),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.ink, fontWeight: FontWeight.w800))),
        ],
      ),
    );
  }
}

class GiveawayHint extends StatelessWidget {
  const GiveawayHint({required this.language, super.key});
  final String language;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
          t(
              '價值較低或想快啲清位，可以保持免費送贈。',
              'For lower-value items or quick clear-out, keep it free.',
              '价值较低或想快点清位，可以保持免费送赠。'),
          style: const TextStyle(
              color: AppColors.green, fontWeight: FontWeight.w700)),
    );
  }
}

class SwapWishField extends StatelessWidget {
  const SwapWishField({
    required this.language,
    required this.category,
    required this.onCategoryChanged,
    required this.controller,
    super.key,
  });
  final String language;
  final String category;
  final ValueChanged<String> onCategoryChanged;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OptionDropdown(
          language: language,
          label: t('想換類別 *', 'Wanted category *', '想换类别 *'),
          value: category,
          values: const ['玩具', '繪本', '積木', '出行用品', '傢俬', '書本教材', '其他'],
          onChanged: onCategoryChanged,
        ),
        AppTextField(
            label: t('補充想換取 *', 'Wanted item details *', '补充想换取 *'),
            hint: t(
                '例如：18-24 個月、木製、無聲光',
                'e.g. 18-24 months, wooden, no light/sound',
                '例如：18-24 个月、木制、无声光'),
            controller: controller),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
              t(
                  '其他爸媽可以上載佢哋想交換嘅物品相片，再由你決定接唔接受。',
                  'Other parents can add swap photos; you decide whether to accept.',
                  '其他爸妈可以上传想交换的物品相片，再由你决定是否接受。'),
              style: const TextStyle(
                  color: AppColors.green, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

class SwapFlowNote extends StatelessWidget {
  const SwapFlowNote({required this.language, super.key});
  final String language;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                t(
                    '送出後會建立一個交換對話，對方可以接受、婉拒，或者同你再傾細節。',
                    'After sending, a swap chat will be created for accepting, declining or discussing details.',
                    '送出后会建立一个交换对话，对方可以接受、婉拒，或者再谈细节。'),
                style: const TextStyle(color: AppColors.muted, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class AgeRangeSelector extends StatelessWidget {
  const AgeRangeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return const StaticChoiceRow(
      label: '適合年齡',
      values: kAgeRanges,
      selectedIndex: 2,
    );
  }
}

class CleanlinessSelector extends StatelessWidget {
  const CleanlinessSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return const StaticChoiceRow(
      label: '清潔狀態',
      values: ['已清潔', '需自行清潔', '全新未拆'],
      selectedIndex: 0,
    );
  }
}

class SelectableChoiceRow extends StatelessWidget {
  const SelectableChoiceRow({
    required this.language,
    required this.label,
    required this.values,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String language;
  final String label;
  final List<String> values;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceSelectionField(
      language: language,
      label: label,
      values: values,
      value: value,
      onChanged: onChanged);
}

class ChoiceSelectionField extends StatelessWidget {
  const ChoiceSelectionField(
      {required this.language,
      required this.label,
      required this.values,
      required this.value,
      required this.onChanged,
      super.key});
  final String language, label, value;
  final List<String> values;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.line)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              title: Text(label,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              subtitle: Text(
                  value.isEmpty
                      ? t('請選擇', 'Please select', '请选择')
                      : t.value(value),
                  style: const TextStyle(
                      fontSize: 16, color: AppColors.ink, height: 1.5)),
              trailing: const Icon(Icons.keyboard_arrow_down),
              onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (sheetContext) => SafeArea(
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  Expanded(
                                      child: Text(label,
                                          style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700))),
                                  IconButton(
                                      tooltip: t('關閉', 'Close', '关闭'),
                                      onPressed: () =>
                                          Navigator.pop(sheetContext),
                                      icon: const Icon(Icons.close))
                                ]),
                                Flexible(
                                    child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                            maxHeight:
                                                MediaQuery.sizeOf(context)
                                                        .height *
                                                    .65),
                                        child: ListView(
                                            shrinkWrap: true,
                                            children: [
                                              for (final option in values)
                                                ListTile(
                                                    title:
                                                        Text(t.value(option)),
                                                    trailing: value == option
                                                        ? const Icon(
                                                            Icons.check,
                                                            color: AppColors
                                                                .action)
                                                        : null,
                                                    onTap: () {
                                                      onChanged(option);
                                                      Navigator.pop(
                                                          sheetContext);
                                                    }),
                                            ]))),
                              ])))),
            )));
  }
}

class StaticChoiceRow extends StatelessWidget {
  const StaticChoiceRow(
      {required this.label,
      required this.values,
      required this.selectedIndex,
      super.key});
  final String label;
  final List<String> values;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.muted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(values.length, (index) {
                final selected = index == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Chip(
                    label: Text(values[index]),
                    backgroundColor:
                        selected ? AppColors.softPink : Colors.white,
                    labelStyle: TextStyle(
                        color: selected ? AppColors.action : AppColors.ink,
                        fontWeight: FontWeight.w700),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class PhotoSlots extends StatelessWidget {
  const PhotoSlots(
      {this.photos = const [],
      this.firstPhotoIndex = 1,
      this.onAddPhoto,
      this.onRemovePhoto,
      this.language = '繁體中文',
      super.key});
  final List<XFile> photos;
  final int firstPhotoIndex;
  final VoidCallback? onAddPhoto;
  final ValueChanged<int>? onRemovePhoto;
  final String language;
  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty && onAddPhoto == null) return const SizedBox.shrink();
    final t = AppText(language);
    final addSize = 80.0 * MediaQuery.textScalerOf(context).scale(12) / 12;
    return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = firstPhotoIndex; i < photos.length; i++)
            SizedBox(
                width: 80,
                height: 80,
                child: Stack(fit: StackFit.expand, children: [
                  ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CloudPhotoImage(
                          path: photos[i].path,
                          fallbackIcon: Icons.photo_outlined,
                          fit: BoxFit.cover)),
                  Positioned(
                      top: 0,
                      right: 0,
                      child: IconButton(
                          tooltip: t('移除相片 ${i + 1}', 'Remove photo ${i + 1}',
                              '移除照片 ${i + 1}'),
                          onPressed: () => onRemovePhoto?.call(i),
                          icon: const Icon(Icons.close, size: 18),
                          style: IconButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: .92),
                              minimumSize: const Size(44, 44)))),
                ])),
          if (photos.length < 5 && onAddPhoto != null)
            SizedBox(
                width: addSize,
                height: addSize,
                child: OutlinedButton(
                    onPressed: onAddPhoto,
                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_a_photo_outlined),
                          const SizedBox(height: 4),
                          Text(t('加相', 'Add photo', '加照片'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12))
                        ]))),
        ]));
  }
}

class OptionDropdown extends StatelessWidget {
  const OptionDropdown(
      {required this.language,
      required this.label,
      required this.value,
      required this.values,
      required this.onChanged,
      super.key});
  final String label;
  final String language;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceSelectionField(
      language: language,
      label: label,
      values: values,
      value: value,
      onChanged: onChanged);
}

class SegmentedField extends StatelessWidget {
  const SegmentedField(
      {required this.language,
      required this.label,
      required this.value,
      required this.values,
      required this.onChanged,
      super.key});
  final String label;
  final String language;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.muted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: values
                .map((item) => ChoiceChip(
                      label: Text(AppText(language).value(item)),
                      selected: item == value,
                      onSelected: (_) => onChanged(item),
                      selectedColor: AppColors.softPink,
                      labelStyle: TextStyle(
                          color:
                              item == value ? AppColors.action : AppColors.ink),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class ConditionSelector extends StatelessWidget {
  const ConditionSelector(
      {required this.language,
      required this.value,
      required this.lockedToNew,
      required this.onChanged,
      super.key});
  final String value;
  final String language;
  final bool lockedToNew;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceSelectionField(
        language: language,
        label: AppText(language)('物品狀況 *', 'Condition *', '物品状况 *'),
        value: value,
        values: lockedToNew
            ? const ['全新未拆']
            : const ['全新未拆', '全新未用（無包裝）', '九成新', '七成新或以下'],
        onChanged: onChanged,
      );
}

class MessageTile extends StatelessWidget {
  const MessageTile(
      {required this.language,
      required this.name,
      required this.text,
      required this.tag,
      this.onTap,
      this.timestamp,
      super.key});
  final String name;
  final String language;
  final String text;
  final String tag;
  final VoidCallback? onTap;
  final DateTime? timestamp;

  @override
  Widget build(BuildContext context) {
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap,
      child: Row(
        children: [
          const CircleAvatar(
              backgroundColor: AppColors.softBlue, child: Icon(Icons.person)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (timestamp != null)
              Text(messageTimeLabel(timestamp!, language),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            Text(AppText(language).value(tag),
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ],
      ),
    );
  }
}

class ProfileOption extends StatelessWidget {
  const ProfileOption(
      {this.backgroundColor = Colors.white,
      required this.icon,
      required this.label,
      this.onTap,
      super.key});
  final Color backgroundColor;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
        color: backgroundColor,
        child: Column(children: [
          ListTile(
              onTap: onTap,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              minTileHeight: 54,
              leading: Icon(icon, color: AppColors.action, size: 22),
              title: Text(label,
                  style: const TextStyle(fontSize: 17, color: AppColors.ink)),
              trailing: const Icon(Icons.chevron_right, size: 20)),
          const Divider(height: 1, thickness: 0.5, indent: 50, endIndent: 14),
        ]));
  }
}

class ProfileSocialStats extends StatelessWidget {
  const ProfileSocialStats({
    this.onFollowing,
    required this.following,
    required this.followers,
    required this.language,
    super.key,
  });
  final int following;
  final int? followers;
  final VoidCallback? onFollowing;
  final String language;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return Wrap(
        alignment: WrapAlignment.center,
        spacing: 20,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton(
              onPressed: onFollowing,
              child: Text('$following ${t('關注', 'Following', '关注')}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600))),
          Text('${followers ?? '—'} ${t('粉絲', 'Followers', '粉丝')}',
              key: const ValueKey('profile-follower-count'),
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ]);
  }
}

class PublicFollowerCount extends StatelessWidget {
  const PublicFollowerCount(
      {required this.language,
      this.countsStream,
      this.initialFollowers,
      super.key});
  final String language;
  final Stream<SocialCounts>? countsStream;
  final int? initialFollowers;
  @override
  Widget build(BuildContext context) => StreamBuilder<SocialCounts>(
      stream: countsStream,
      builder: (context, snapshot) {
        final followers = snapshot.hasError
            ? null
            : snapshot.data?.followers ?? initialFollowers;
        final t = AppText(language);
        return Center(
            child: Text('${followers ?? '—'} ${t('粉絲', 'Followers', '粉丝')}',
                key: const ValueKey('public-follower-count'),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.action)));
      });
}

class TradeLevel {
  const TradeLevel._(
      this.count, this.tier, this.base, this.step, this.badgeCount);
  factory TradeLevel.fromCount(int count) {
    final safeCount = max(0, count);
    final (tier, base, step) = switch (safeCount) {
      < 25 => (0, 0, 5),
      < 150 => (1, 25, 25),
      < 650 => (2, 150, 100),
      _ => (3, 650, 200),
    };
    return TradeLevel._(
        safeCount, tier, base, step, min(5, (safeCount - base) ~/ step + 1));
  }
  final int count, tier, base, step, badgeCount;
  int get currentThreshold => base + (badgeCount - 1) * step;
  int? get nextCount => count >= 1450 ? null : currentThreshold + step;
  TradeLevel? get next =>
      nextCount == null ? null : TradeLevel.fromCount(nextCount!);
  int get remaining => nextCount == null ? 0 : nextCount! - count;
  int get stageCount => nextCount == null ? step : count - currentThreshold;
  double get progress => nextCount == null ? 1 : stageCount / step;
  String get assetPath => switch (tier) {
        0 => 'assets/images/moon_levels.jpeg',
        1 => 'assets/images/star_levels.jpeg',
        2 => 'assets/images/diamond_levels.jpeg',
        _ => 'assets/images/crown_single.jpeg',
      };
  String tierName(String language) => AppText(language)(
        ['月亮', '星星', '鑽石', '皇冠'][tier],
        ['Moon', 'Star', 'Diamond', 'Crown'][tier],
        ['月亮', '星星', '钻石', '皇冠'][tier],
      );
  String name(String language) => AppText(language)(
        '${tierName(language)} $badgeCount 級',
        '${tierName(language)} · Level $badgeCount',
        '${tierName(language)} $badgeCount 级',
      );
  String get legacyLabel => switch (tier) {
        0 => '$badgeCount 個月亮',
        1 => '$badgeCount 粒星星',
        2 => '$badgeCount 粒鑽石',
        _ => '$badgeCount 個皇冠',
      };
}

class TradeGrowthCard extends StatelessWidget {
  const TradeGrowthCard(
      {required this.language, required this.reviewCount, super.key});
  final String language;
  final int reviewCount;

  void _showDetails(BuildContext context) {
    final t = AppText(language);
    final level = TradeLevel.fromCount(reviewCount);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .9),
      builder: (sheetContext) => SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
                child: Text(t('我的交易等級', 'My trading level', '我的交易等级'),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700))),
            IconButton(
                tooltip: t('關閉', 'Close', '关闭'),
                onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          Center(
              child: LevelBadgeRow(
                  assetPath: level.assetPath,
                  count: level.badgeCount,
                  size: 32)),
          const SizedBox(height: 12),
          Text(level.name(language),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
              t(
                  '已累積 ${level.count} 宗合資格好評交易',
                  '${level.count} qualifying trades with positive feedback',
                  '已累计 ${level.count} 宗合资格好评交易'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 14)),
          const SizedBox(height: 24),
          Text(
              level.next == null
                  ? t('已達最高等級', 'Highest level reached', '已达最高等级')
                  : t(
                      '下一級：${level.next!.name(language)} · 差 ${level.remaining} 宗',
                      'Next: ${level.next!.name(language)} · ${level.remaining} more trades',
                      '下一级：${level.next!.name(language)} · 差 ${level.remaining} 宗'),
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),
          _TradeProgress(level: level, language: language),
          const SizedBox(height: 8),
          Text(
              level.next == null
                  ? t(
                      '多謝你繼續令好物搵到新屋企。',
                      'Thank you for helping useful things find a new home.',
                      '谢谢你继续让好物找到新家。')
                  : t(
                      '本級已累積 ${level.stageCount} / ${level.step} 宗',
                      'This level: ${level.stageCount} / ${level.step} trades',
                      '本级已累计 ${level.stageCount} / ${level.step} 宗'),
              style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 24),
          Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: 18,
              runSpacing: 14,
              children: [
                for (final count in [0, 25, 150, 650])
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    LevelBadgeRow(
                        assetPath: TradeLevel.fromCount(count).assetPath,
                        count: 1),
                    const SizedBox(height: 6),
                    Text(TradeLevel.fromCount(count).tierName(language),
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.muted)),
                  ]),
              ]),
          const SizedBox(height: 24),
          Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('點樣累積？', 'How do I level up?', '如何累积？'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                        t(
                            '完成交易並收到對方 4 星或以上評價，每件物品計一次。取消、未完成或未獲評價嘅交易唔計入升級。',
                            'Complete a trade and receive a rating of 4 stars or higher from the other person. Each item counts once. Cancelled, incomplete or unrated trades do not count.',
                            '完成交易并收到对方 4 星或以上评价，每件物品计算一次。取消、未完成或未获评价的交易不计入升级。'),
                        style: const TextStyle(fontSize: 14, height: 1.6)),
                  ])),
          const SizedBox(height: 14),
          Text(
              t(
                  '交易等級反映平台內紀錄，並非身份或物品安全認證。',
                  'Trading levels reflect activity on 1212. They are not identity or product safety verification.',
                  '交易等级反映平台内记录，并非身份或物品安全认证。'),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.muted, height: 1.5)),
        ]),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    final level = TradeLevel.fromCount(reviewCount);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('trade-growth-card'),
        onTap: () => _showDetails(context),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(t('交易成長', 'Trading progress', '交易成长'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16))),
                    const Icon(Icons.chevron_right,
                        color: AppColors.muted, size: 20)
                  ]),
                  const SizedBox(height: 12),
                  Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        LevelBadgeRow(
                            assetPath: level.assetPath,
                            count: level.badgeCount),
                        Text(level.name(language),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                      ]),
                  const SizedBox(height: 12),
                  _TradeProgress(level: level, language: language),
                  const SizedBox(height: 8),
                  Text(
                      level.next == null
                          ? t('已達最高等級', 'Highest level reached', '已达最高等级')
                          : t(
                              '再有 ${level.remaining} 宗合資格好評交易，升至${level.next!.name(language)}',
                              '${level.remaining} more qualifying trades to ${level.next!.name(language)}',
                              '再有 ${level.remaining} 宗合资格好评交易，升至${level.next!.name(language)}'),
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.muted, height: 1.5)),
                ])),
      ),
    );
  }
}

class _TradeProgress extends StatelessWidget {
  const _TradeProgress({required this.level, required this.language});
  final TradeLevel level;
  final String language;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: level.progress,
          minHeight: 6,
          color: AppColors.action,
          backgroundColor: AppColors.line,
          semanticsLabel:
              AppText(language)('本級進度', 'Progress within this level', '本级进度'),
          semanticsValue: level.next == null
              ? '100%'
              : '${level.stageCount} / ${level.step}',
        ),
      );
}

class LevelBadgeRow extends StatelessWidget {
  const LevelBadgeRow(
      {required this.assetPath,
      required this.count,
      this.size = 24,
      super.key});
  final String assetPath;
  final int count;
  final double size;
  IconData get _icon {
    if (assetPath.contains('diamond')) return Icons.diamond_outlined;
    if (assetPath.contains('star')) return Icons.star_rounded;
    return Icons.nightlight_round;
  }

  Color get _color {
    if (assetPath.contains('crown')) return const Color(0xFF986619);
    if (assetPath.contains('diamond')) return const Color(0xFF18778F);
    if (assetPath.contains('star')) return const Color(0xFFA76D10);
    return const Color(0xFF6650A3);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: Wrap(
          spacing: 3,
          runSpacing: 3,
          children: List.generate(
              count.clamp(1, 5),
              (_) => assetPath.contains('crown')
                  ? CustomPaint(
                      size: Size.square(size), painter: _CrownPainter(_color))
                  : Icon(_icon, size: size, color: _color))));
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(3, 6)
      ..lineTo(7, 11)
      ..lineTo(12, 3)
      ..lineTo(17, 11)
      ..lineTo(21, 6)
      ..lineTo(19, 19)
      ..lineTo(5, 19)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawLine(const Offset(5, 22), const Offset(19, 22), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CrownPainter oldDelegate) =>
      oldDelegate.color != color;
}

class SellerFollowCard extends StatelessWidget {
  const SellerFollowCard({
    this.onOpenProfile,
    this.backend,
    this.sellerUserId,
    this.fallbackOwnerName = '',
    required this.sellerName,
    required this.isFollowing,
    required this.onToggleFollow,
    this.language = '繁體中文',
    super.key,
  });
  final FirebaseBackend? backend;
  final String? sellerUserId;
  final String fallbackOwnerName;
  final VoidCallback? onOpenProfile;
  final String language;
  final String sellerName;
  final bool isFollowing;
  final VoidCallback onToggleFollow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: Colors.white,
            child: Icon(Icons.face_3_outlined, color: AppColors.action),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
                onTap: onOpenProfile,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PublicSellerName(
                        profileStream:
                            backend?.enabled == true && sellerUserId != null
                                ? backend!.watchPublicProfile(sellerUserId!)
                                : null,
                        fallback: fallbackOwnerName.isNotEmpty
                            ? fallbackOwnerName
                            : sellerName,
                        language: language,
                        style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                  ],
                )),
          ),
          FilledButton.tonal(
            onPressed: onToggleFollow,
            child: Text(isFollowing
                ? AppText(language)('已關注', 'Following', '已关注')
                : AppText(language)('關注', 'Follow', '关注')),
          ),
        ],
      ),
    );
  }
}

class AgeRecommendationPill extends StatelessWidget {
  const AgeRecommendationPill(
      {required this.text, required this.onTap, super.key});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.76),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.child_care_outlined,
                  size: 16, color: AppColors.action),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(text,
                      style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      ),
    );
  }
}

class MiniTrustChip extends StatelessWidget {
  const MiniTrustChip(
      {required this.icon, required this.label, this.onTap, super.key});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
          color: AppColors.softBlue, borderRadius: BorderRadius.circular(18)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.blue),
          const SizedBox(width: 4),
          Flexible(
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (onTap == null) {
      return chip;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: chip,
    );
  }
}

class InfoLine extends StatelessWidget {
  const InfoLine({required this.icon, required this.text, super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.action),
          const SizedBox(width: 8),
          Expanded(
              child:
                  Text(text, style: const TextStyle(color: AppColors.muted))),
        ],
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({required this.text, required this.mine, super.key});
  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.softPink : Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, style: const TextStyle(color: AppColors.ink)),
      ),
    );
  }
}

class VoiceBubble extends StatelessWidget {
  const VoiceBubble({required this.mine, super.key});
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 180,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(8)),
        child: const Row(
          children: [
            Icon(Icons.play_arrow, color: AppColors.action),
            Expanded(child: Divider(color: AppColors.action)),
            Text('0:18'),
          ],
        ),
      ),
    );
  }
}

class ChatInputBar extends StatefulWidget {
  const ChatInputBar(
      {required this.language,
      required this.onSend,
      this.onAddPhoto,
      this.enabled = true,
      super.key});
  final String language;
  final ValueChanged<String> onSend;
  final VoidCallback? onAddPhoto;
  final bool enabled;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    if (!widget.enabled || _controller.text.trim().isEmpty) return;
    widget.onSend(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      color: Colors.white,
      child: Row(
        children: [
          if (widget.onAddPhoto != null)
            IconButton(
                key: const ValueKey('add-private-photo'),
                tooltip: t('加入相片', 'Add photo', '添加照片'),
                onPressed: widget.onAddPhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined)),
          Expanded(
              child: TextField(
                  controller: _controller,
                  enabled: widget.enabled,
                  maxLength: 2000,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                      hintText: t('輸入訊息', 'Type a message', '输入消息'),
                      counterText: '',
                      border: InputBorder.none))),
          IconButton(
              tooltip: t('傳送訊息', 'Send message', '发送消息'),
              onPressed: widget.enabled ? _send : null,
              icon: const Icon(Icons.send, color: AppColors.action)),
        ],
      ),
    );
  }
}

class MiniItemCard extends StatelessWidget {
  const MiniItemCard({this.item, this.language = '繁體中文', super.key});
  final BabyItem? item;
  final String language;

  @override
  Widget build(BuildContext context) {
    final shown = item;
    if (shown == null) return const SizedBox.shrink();
    return CardBlock(
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: shown.sampleColor,
                borderRadius: BorderRadius.circular(8)),
            clipBehavior: Clip.antiAlias,
            child: shown.primaryPhotoPath == null
                ? Icon(shown.sampleIcon, color: AppColors.blue, size: 20)
                : CloudPhotoImage(
                    path: shown.primaryPhotoPath!,
                    fallbackIcon: shown.sampleIcon,
                    fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Text(
                  '${shown.title} · ${AppText(language).value(shown.statusLabel)} · ${AppText(language).value(shown.station)}')),
        ],
      ),
    );
  }
}

String swapStatusLabel(SwapStatus status, String language) {
  final t = AppText(language);
  return switch (status) {
    SwapStatus.pending =>
      t('交換提議 · 等待決定', 'Swap offer · Awaiting decision', '交换提议 · 等待决定'),
    SwapStatus.accepted =>
      t('交換已接受 · 可安排交收', 'Swap accepted · Arrange handover', '交换已接受 · 可安排交收'),
    SwapStatus.declined => t('交換已婉拒', 'Swap declined', '交换已婉拒'),
    SwapStatus.cancelled => t('交換已取消', 'Swap cancelled', '交换已取消'),
  };
}

String swapActionLabel(SwapStatus status, String language) => switch (status) {
      SwapStatus.accepted => AppText(language)('接受交換', 'Accept swap', '接受交换'),
      SwapStatus.declined => AppText(language)('婉拒', 'Decline', '婉拒'),
      _ => AppText(language)('取消提議', 'Cancel offer', '取消提议'),
    };

class SwapOfferSummary extends StatelessWidget {
  const SwapOfferSummary(
      {required this.language, required this.conversation, super.key});
  final String language;
  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Icon(Icons.swap_horiz_outlined, color: AppColors.green),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t(
                  '交換提議：用「${conversation.offeredItem ?? '交換物品'}」換「${conversation.item.title}」',
                  'Swap offer: "${conversation.offeredItem ?? 'Swap item'}" for "${conversation.item.title}"',
                  '交换提议：用「${conversation.offeredItem ?? '交换物品'}」换「${conversation.item.title}」'),
              style: const TextStyle(
                  color: AppColors.ink, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class NotificationTile extends StatelessWidget {
  const NotificationTile(
      {required this.title,
      required this.text,
      required this.action,
      required this.onTap,
      super.key});
  final String title;
  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.notifications_active_outlined,
              color: AppColors.action),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(text,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
            ),
          ),
          Text(action,
              style: const TextStyle(
                  color: AppColors.action,
                  fontWeight: FontWeight.w700,
                  fontSize: 14)),
        ],
      ),
    );
  }
}

class ListingTile extends StatelessWidget {
  const ListingTile(
      {this.pendingSync = false,
      this.syncError,
      this.onRetrySync,
      this.isBusy = false,
      this.language = '繁體中文',
      required this.item,
      required this.hasReviewed,
      required this.onStatusChanged,
      required this.onReview,
      required this.onEdit,
      required this.onDelete,
      super.key});
  final bool pendingSync;
  final String? syncError;
  final VoidCallback? onRetrySync;
  final BabyItem item;
  final String language;
  final bool isBusy;
  final bool hasReviewed;
  final ValueChanged<ListingStatus> onStatusChanged;
  final VoidCallback onReview;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: item.sampleColor,
                    borderRadius: BorderRadius.circular(8)),
                clipBehavior: Clip.antiAlias,
                child: item.primaryPhotoPath == null
                    ? Icon(item.sampleIcon, color: AppColors.blue, size: 22)
                    : CloudPhotoImage(
                        path: item.primaryPhotoPath!,
                        fallbackIcon: item.sampleIcon,
                        fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(item.meta.split(' · ').map(t.value).join(' · '),
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13)),
                ],
              )),
              Column(
                children: [
                  IconButton(
                    tooltip: t.value('刪除刊登'),
                    visualDensity: VisualDensity.compact,
                    onPressed: isBusy ? null : onDelete,
                    icon: const Icon(Icons.delete_outline,
                        size: 20, color: AppColors.muted),
                  ),
                  StatusPill(
                      label: t.value(item.listingStatusLabel),
                      color: item.listingStatusColor),
                ],
              ),
            ],
          ),
          if (pendingSync)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.cloud_upload_outlined,
                    color: AppColors.muted, size: 20),
                title: Text(
                    const ['boost-slot-in-use', 'free-boost-already-used']
                            .contains(syncError)
                        ? t(
                            '你已使用免費置頂；每個帳戶只可免費使用一次。',
                            'Your one free boost has been used. Edit this listing and turn off boost to retry.',
                            '你已使用一次免费置顶，请编辑此刊登取消置顶后重试。')
                        : syncError != null
                            ? t(
                                '未完成同步，資料保留喺此手機。',
                                'Sync incomplete. Saved on this phone.',
                                '未完成同步，资料保留在此手机。')
                            : t('等待上傳確認', 'Waiting for upload confirmation',
                                '等待上传确认'),
                    style: const TextStyle(fontSize: 13)),
                trailing: TextButton(
                    onPressed: onRetrySync,
                    child: Text(t('重試', 'Retry', '重试')))),
          if (item.listingStatus == ListingStatus.active ||
              item.listingStatus == ListingStatus.paused ||
              item.listingStatus == ListingStatus.held) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isBusy ? null : onEdit,
                    child: Text(t.value('編輯'),
                        style: const TextStyle(fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: isBusy
                        ? null
                        : item.listingStatus == ListingStatus.paused
                            ? () => onStatusChanged(ListingStatus.active)
                            : () => onStatusChanged(ListingStatus.paused),
                    child: Text(
                      item.listingStatus == ListingStatus.paused
                          ? t.value('恢復刊登')
                          : t.value('暫停'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: isBusy
                        ? null
                        : () => onStatusChanged(ListingStatus.completed),
                    child: Text(
                      t.value(item.tradeType == TradeType.free
                          ? '標記已送出'
                          : item.tradeType == TradeType.swap
                              ? '已交換'
                              : '已售出'),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (item.listingStatus == ListingStatus.active ||
              item.listingStatus == ListingStatus.paused ||
              item.listingStatus == ListingStatus.held)
            Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    onPressed: isBusy
                        ? null
                        : () => onStatusChanged(
                            item.listingStatus == ListingStatus.held
                                ? ListingStatus.active
                                : ListingStatus.held),
                    icon: Icon(item.listingStatus == ListingStatus.held
                        ? Icons.play_arrow
                        : Icons.lock_clock_outlined),
                    label: Text(item.listingStatus == ListingStatus.held
                        ? t('取消保留', 'Release hold', '取消保留')
                        : t('保留', 'Hold', '保留')))),
          if (item.listingStatus == ListingStatus.completed) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: hasReviewed || isBusy ? null : onReview,
                icon: Icon(hasReviewed
                    ? Icons.check_circle_outline
                    : Icons.star_outline),
                label: Text(t.value(hasReviewed ? '已評價' : '給對方評價')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReviewSheet extends StatefulWidget {
  const ReviewSheet(
      {required this.item,
      required this.onSubmit,
      this.language = '繁體中文',
      super.key});
  final BabyItem item;
  final Future<void> Function(ReviewResult) onSubmit;
  final String language;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  int _rating = 5;
  final Set<String> _notes = {};
  bool _saving = false;
  String? _error;
  final TextEditingController _extraController = TextEditingController();

  @override
  void dispose() {
    _extraController.dispose();
    super.dispose();
  }

  String get _note {
    final parts = [..._notes, _extraController.text.trim()]
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.join('、');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('評價交易對象', 'Review your trading partner', '评价交易对象'),
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            Text(widget.item.title,
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            Text(
                t(
                    '星級、評語及你的名稱會公開顯示。請按實際交易經驗評價，勿加入電話或地址。',
                    'Your stars, comments and name will be public. Review your actual experience and leave out phone numbers and addresses.',
                    '星级、评语及你的名称会公开显示。请按实际交易经验评价，勿加入电话或地址。'),
                style: const TextStyle(fontSize: 14, color: AppColors.muted)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (index) => IconButton(
                  tooltip: t('評 ${index + 1} 星', 'Rate ${index + 1} stars',
                      '评 ${index + 1} 星'),
                  onPressed: _saving
                      ? null
                      : () => setState(() => _rating = index + 1),
                  icon: Icon(
                    index < _rating ? Icons.star : Icons.star_border,
                    color: const Color(0xFFFFC64D),
                    size: 30,
                  ),
                ),
              ),
            ),
            Align(
                alignment: Alignment.center,
                child: ChoiceChip(
                    key: const ValueKey('rate-zero'),
                    label: Text(t('0 分', '0 points', '0 分')),
                    selected: _rating == 0,
                    onSelected:
                        _saving ? null : (_) => setState(() => _rating = 0))),
            Center(
                child: Text('$_rating / 5',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700))),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final note in [
                  t('交收準時', 'On time', '交收准时'),
                  t('溝通有禮', 'Friendly communication', '沟通有礼'),
                  t('交收順利', 'Smooth handover', '交收顺利')
                ])
                  FilterChip(
                    label: Text(note),
                    selected: _notes.contains(note),
                    onSelected: _saving
                        ? null
                        : (_) => setState(() {
                              _notes.contains(note)
                                  ? _notes.remove(note)
                                  : _notes.add(note);
                            }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: _extraController,
              label: t('補充評語（可選）', 'Comments (optional)', '补充评语（可选）'),
              hint: t(
                  '例如：好快回覆，交收順利',
                  'For example: quick replies and an easy handover',
                  '例如：回复很快，交收顺利'),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: AppColors.red)),
            FilledButton.icon(
              label: Text(_saving
                  ? t('提交中…', 'Submitting…', '提交中…')
                  : t('提交評價', 'Submit review', '提交评价')),
              icon: const Icon(Icons.check_circle_outline),
              onPressed: _saving
                  ? null
                  : () async {
                      if (_note.length > 1000) {
                        setState(() => _error = t(
                            '評語請控制在 1,000 字以內。',
                            'Keep your review within 1,000 characters.',
                            '评语请控制在 1,000 字以内。'));
                        return;
                      }
                      setState(() {
                        _saving = true;
                        _error = null;
                      });
                      try {
                        await widget.onSubmit(
                            ReviewResult(rating: _rating, note: _note));
                      } catch (_) {
                        if (mounted) {
                          setState(() => _error = t(
                              '未能提交，請檢查連線後重試。',
                              'Could not submit. Check your connection and retry.',
                              '未能提交，请检查连线后重试。'));
                        }
                      } finally {
                        if (mounted) setState(() => _saving = false);
                      }
                    },
            ),
          ],
        )),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({required this.label, required this.color, super.key});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(18)),
      child: Text(label,
          style: TextStyle(
              color: color, fontWeight: FontWeight.w800, fontSize: 13)),
    );
  }
}

class FilterGroup<T> extends StatelessWidget {
  const FilterGroup({
    required this.title,
    required this.values,
    required this.selected,
    required this.language,
    required this.onToggle,
    super.key,
  });
  final String title;
  final Map<T, String> values;
  final Set<T> selected;
  final String language;
  final ValueChanged<T> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in values.entries)
                FilterChip(
                  label: Text(AppText(language).value(entry.value)),
                  selected: selected.contains(entry.key),
                  onSelected: (_) => onToggle(entry.key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class CardBlock extends StatelessWidget {
  const CardBlock({required this.child, this.margin, this.onTap, super.key});
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      margin: margin,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: child,
    );
    if (onTap == null) {
      return card;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {required this.label,
      required this.icon,
      required this.onPressed,
      super.key});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
        onPressed: onPressed, icon: Icon(icon), label: Text(label));
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(
      {required this.label, required this.onPressed, super.key});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(onPressed: onPressed, child: Text(label));
  }
}

class FollowingPage extends StatelessWidget {
  const FollowingPage(
      {required this.language,
      required this.appState,
      required this.backend,
      required this.onOpen,
      required this.onChanged,
      super.key});
  final String language;
  final AppState appState;
  final FirebaseBackend? backend;
  final ValueChanged<String> onOpen;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final t = AppText(language);
        return ListView(padding: const EdgeInsets.all(20), children: [
          PageHeader(title: t('我的關注', 'Following', '我的关注')),
          if (appState.followedUserIds.isEmpty)
            Text(t('未有關注用戶', 'No followed users yet', '尚未关注用户')),
          for (final uid in appState.followedUserIds)
            FutureBuilder<Map<String, dynamic>?>(
                future: backend?.loadPublicProfile(uid),
                builder: (context, snapshot) => ListTile(
                    leading:
                        const CircleAvatar(child: Icon(Icons.person_outline)),
                    title: Text(snapshot.data?['name'] as String? ??
                        t.value(appState.userNameFor(uid))),
                    onTap: () => onOpen(uid),
                    trailing: TextButton(
                        onPressed: () {
                          appState.toggleFollowUser(uid);
                          onChanged();
                        },
                        child: Text(t('取消關注', 'Unfollow', '取消关注')))))
        ]);
      });
}

class SellerProfilePage extends StatelessWidget {
  const SellerProfilePage(
      {required this.language,
      required this.userId,
      required this.appState,
      required this.backend,
      required this.onOpenItem,
      required this.onChanged,
      this.onReportReview,
      this.onMessage,
      super.key});
  final VoidCallback? onMessage;
  final String language, userId;
  final AppState appState;
  final FirebaseBackend? backend;
  final ValueChanged<BabyItem> onOpenItem;
  final VoidCallback onChanged;
  final ValueChanged<TransactionReview>? onReportReview;
  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
      stream:
          backend?.enabled == true ? backend!.watchPublicProfile(userId) : null,
      builder: (context, snapshot) => ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final t = AppText(language), profile = snapshot.data;
            final items = appState.availableItems
                .where((v) => v.ownerUserId == userId)
                .toList();
            final photo = profile?['avatarUrl'] as String?;
            return ListView(padding: const EdgeInsets.all(20), children: [
              PageHeader(
                  title: t('用戶主頁', 'User profile', '用户主页'),
                  trailing: userId != appState.currentUserId &&
                          appState.isSignedIn &&
                          backend?.enabled == true
                      ? ChatSafetyMenu(
                          backend: backend!,
                          language: language,
                          peer: userId,
                          name: profile?['name'] as String? ??
                              appState.userNameFor(userId))
                      : null),
              Center(
                  child: CircleAvatar(
                      radius: 42,
                      backgroundImage: photo != null && isCloudPhotoPath(photo)
                          ? NetworkImage(photo)
                          : null,
                      child: photo == null
                          ? const Icon(Icons.person_outline, size: 40)
                          : null)),
              const SizedBox(height: 12),
              Center(
                  child: Text(
                      profile?['name'] as String? ??
                          appState.userNameFor(userId),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold))),
              if (userId != appState.currentUserId)
                Center(
                    child: OutlinedButton(
                        onPressed: appState.isSignedIn
                            ? () {
                                appState.toggleFollowUser(userId);
                                onChanged();
                              }
                            : null,
                        child: Text(appState.followedUserIds.contains(userId)
                            ? t('已關注', 'Following', '已关注')
                            : t('關注', 'Follow', '关注')))),
              if (onMessage != null && userId != appState.currentUserId)
                FilledButton.icon(
                    key: const ValueKey('profile-message'),
                    onPressed: onMessage,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(t('傳送私人訊息', 'Send private message', '发送私人消息'))),
              const SizedBox(height: 8),
              PublicFollowerCount(
                  language: language,
                  countsStream: backend?.enabled == true
                      ? backend!.watchSocialCounts(userId)
                      : null,
                  initialFollowers: userId == appState.currentUserId
                      ? appState.followerCount
                      : null),
              if (backend?.enabled == true)
                ReputationPanel(
                    language: language,
                    userId: userId,
                    reputationStream: backend!.watchReputation(userId),
                    onReply: backend!.replyToReview,
                    onReport: onReportReview,
                    onRetry: () => backend!.watchReputation(userId),
                    currentUserId: appState.currentUserId),
              const SizedBox(height: 16),
              Text(t('刊登物品', 'Listings', '刊登物品'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600)),
              if (items.isEmpty)
                Text(t('暫時未有公開刊登', 'No active listings', '暂时没有公开刊登')),
              for (final item in items)
                CardBlock(
                    onTap: () => onOpenItem(item),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AspectRatio(
                              aspectRatio: 1.5,
                              child: CloudPhotoImage(
                                  path: item.primaryPhotoPath ?? '',
                                  fallbackIcon: item.sampleIcon,
                                  fit: BoxFit.cover)),
                          const SizedBox(height: 8),
                          Text(item.title,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w600)),
                          Text(t.value(item.statusLabel)),
                        ])),
            ]);
          }));
}

class PublicSellerName extends StatelessWidget {
  const PublicSellerName(
      {this.profileStream,
      required this.fallback,
      required this.language,
      this.style,
      super.key});
  final Stream<Map<String, dynamic>?>? profileStream;
  final String fallback, language;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>?>(
      stream: profileStream,
      builder: (context, snapshot) => Text(
          snapshot.data?['name'] as String? ??
              AppText(language).value(fallback),
          style: style));
}

class MultiStationSelector extends StatelessWidget {
  const MultiStationSelector(
      {required this.language,
      required this.value,
      required this.onChanged,
      super.key});
  final String language;
  final List<String> value;
  final ValueChanged<List<String>> onChanged;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return CardBlock(
        onTap: () async {
          final selected = await showModalBottomSheet<List<String>>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (context) =>
                  _StationPicker(language: language, value: value));
          if (selected != null) onChanged(selected);
        },
        child: Row(children: [
          const Icon(Icons.location_on_outlined, color: AppColors.action),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                    t('交收港鐵站（可選多個）', 'Meeting stations (choose several)',
                        '交收港铁站（可选多个）'),
                    style:
                        const TextStyle(fontSize: 14, color: AppColors.muted)),
                const SizedBox(height: 6),
                Text(
                    value.isEmpty
                        ? t('請選擇交收站', 'Choose meeting stations', '请选择交收车站')
                        : value.map((v) => t.value('$v站')).join(' / '),
                    style: const TextStyle(fontSize: 17)),
              ])),
          const Icon(Icons.expand_more)
        ]));
  }
}

class _StationPicker extends StatefulWidget {
  const _StationPicker({required this.language, required this.value});
  final String language;
  final List<String> value;
  @override
  State<_StationPicker> createState() => _StationPickerState();
}

class _StationPickerState extends State<_StationPicker> {
  late final Set<String> _selected = widget.value.toSet();
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String text) =>
      setState(() => _query = text.trim().toLowerCase());

  void _clearSearch() {
    _searchController.clear();
    _search('');
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    const english = AppText('English');
    final matchingRegions = kMtrStationsByRegion.entries
        .map((region) => MapEntry(
            region.key,
            region.value.where((station) {
              final label = '$station站';
              return '$label ${t.value(label)} ${english.value(label)}'
                  .toLowerCase()
                  .contains(_query);
            }).toList()))
        .where((region) => region.value.isNotEmpty)
        .toList(growable: false);

    return SafeArea(
        child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .85,
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(children: [
                  Text(t('喺邊度交收方便你？', 'Where can you meet?', '在哪里交收方便你？'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(t(
                      '可同時選擇住處及工作地點附近嘅車站。',
                      'Choose stations near home, work or anywhere convenient.',
                      '可同时选择住处及工作地点附近的车站。')),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _searchController,
                      onChanged: _search,
                      decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: t('清除搜尋', 'Clear search', '清除搜索'),
                                  onPressed: _clearSearch,
                                  icon: const Icon(Icons.clear)),
                          hintText:
                              t('搜尋港鐵站', 'Search MTR stations', '搜索港铁站'))),
                  Expanded(
                      child: ListView(children: [
                    if (matchingRegions.isEmpty)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child:
                              Text(t('搵唔到車站', 'No stations found', '找不到车站'))),
                    for (final region in matchingRegions) ...[
                      Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 4),
                          child: Text(t.value(region.key),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold))),
                      for (final station in region.value)
                        CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(t.value('$station站')),
                            value: _selected.contains(station),
                            onChanged: (checked) => setState(() =>
                                checked == true
                                    ? _selected.add(station)
                                    : _selected.remove(station))),
                    ]
                  ])),
                  SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: _selected.isEmpty
                              ? null
                              : () =>
                                  Navigator.pop(context, _selected.toList()),
                          child: Text(t(
                              '選好 ${_selected.length} 個車站',
                              'Use ${_selected.length} stations',
                              '选好 ${_selected.length} 个车站')))),
                  const SizedBox(height: 12),
                ]))));
  }
}

class ReputationPanel extends StatefulWidget {
  const ReputationPanel(
      {required this.language,
      required this.userId,
      required this.reputationStream,
      required this.onReply,
      required this.onRetry,
      required this.currentUserId,
      this.onReport,
      super.key});
  final String language, userId, currentUserId;
  final ValueChanged<TransactionReview>? onReport;
  final Stream<UserReputation> reputationStream;
  final Stream<UserReputation> Function() onRetry;
  final Future<void> Function(TransactionReview, String) onReply;
  @override
  State<ReputationPanel> createState() => _ReputationPanelState();
}

class _ReputationPanelState extends State<ReputationPanel> {
  late Stream<UserReputation> _stream = widget.reputationStream;
  @override
  void didUpdateWidget(covariant ReputationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _stream = widget.reputationStream;
    }
  }

  Future<void> _reply(TransactionReview review) async {
    var draft = review.reply;
    final t = AppText(widget.language);
    final reply = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text(t('公開回覆評價', 'Reply publicly', '公开回复评价')),
                content: TextFormField(
                    initialValue: draft,
                    onChanged: (value) => draft = value,
                    maxLength: 1000,
                    minLines: 2,
                    maxLines: 5,
                    decoration: InputDecoration(
                        hintText: t(
                            '禮貌回覆，勿加入私人資料',
                            'Keep it respectful and leave out private details',
                            '礼貌回复，勿加入私人资料'))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(t('取消', 'Cancel', '取消'))),
                  TextButton(
                      onPressed: () => Navigator.pop(context, draft.trim()),
                      child: Text(t('回覆', 'Reply', '回复')))
                ]));
    if (reply == null || reply.isEmpty) return;
    try {
      await widget.onReply(review, reply);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(t('未能回覆，請稍後重試', 'Could not reply. Please retry.',
                '未能回复，请稍后重试'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return StreamBuilder<UserReputation>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(children: [
              Text(t('暫時未能載入評價', 'Reviews could not be loaded', '暂时未能载入评价')),
              TextButton(
                  onPressed: () => setState(() => _stream = widget.onRetry()),
                  child: Text(t('重試', 'Retry', '重试')))
            ]);
          }
          final reputation = snapshot.data;
          if (reputation == null) {
            return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()));
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReputationSummary(
                    language: widget.language, reputation: reputation),
                for (final review in reputation.reviews)
                  CardBlock(
                      margin: const EdgeInsets.only(top: 12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(review.authorName,
                                      style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600))),
                              if (widget.onReport != null)
                                IconButton(
                                    tooltip: t('舉報評語', 'Report review', '举报评语'),
                                    onPressed: () => widget.onReport!(review),
                                    icon: const Icon(Icons.flag_outlined,
                                        size: 20))
                            ]),
                            if (review.commentHidden)
                              Text(
                                  t(
                                      '評語已由管理員隱藏；星級仍然保留。',
                                      'Comment hidden by an administrator; the star rating is retained.',
                                      '评语已由管理员隐藏；星级仍然保留。'),
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 14)),
                            Wrap(
                                spacing: 12,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                      '${'★' * review.rating}${'☆' * (5 - review.rating)}',
                                      style: const TextStyle(
                                          color: AppColors.action,
                                          fontSize: 19)),
                                  if (review.createdAt != null)
                                    Text(
                                        '${review.createdAt!.year}/${review.createdAt!.month}/${review.createdAt!.day}',
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.muted))
                                ]),
                            Text(t('已完成交易', 'Completed transaction', '已完成交易'),
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.muted)),
                            if (review.note.isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(review.note,
                                      style: const TextStyle(fontSize: 16))),
                            if (review.reply.isNotEmpty)
                              Container(
                                  margin: const EdgeInsets.only(top: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: AppColors.softPink,
                                      borderRadius: BorderRadius.circular(10)),
                                  child: Text(
                                      '${t('用戶回覆', 'Response', '用户回复')}\n${review.reply}')),
                            if (widget.currentUserId ==
                                    review.recipientUserId &&
                                !review.commentHidden)
                              Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                      onPressed: () => _reply(review),
                                      child: Text(review.reply.isEmpty
                                          ? t('回覆', 'Reply', '回复')
                                          : t('編輯回覆', 'Edit response',
                                              '编辑回复')))),
                          ])),
              ]);
        });
  }
}

class ReputationSummary extends StatelessWidget {
  const ReputationSummary(
      {required this.language, required this.reputation, super.key});
  final String language;
  final UserReputation reputation;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language),
        level = TradeLevel.fromCount(reputation.qualifyingCount);
    return CardBlock(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
          spacing: 14,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${reputation.average?.toStringAsFixed(1) ?? '—'} / 5',
                style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.action)),
            Text(t(
                '${reputation.reviewCount} 個交易評價',
                '${reputation.reviewCount} transaction reviews',
                '${reputation.reviewCount} 个交易评价')),
          ]),
      const SizedBox(height: 12),
      Row(children: [
        LevelBadgeRow(
            assetPath: level.assetPath, count: level.badgeCount, size: 22),
        const SizedBox(width: 8),
        Expanded(
            child: Text(
                '${level.name(language)} · ${t('${reputation.completedCount} 宗完成交易', '${reputation.completedCount} completed trades', '${reputation.completedCount} 宗完成交易')}'))
      ]),
      const SizedBox(height: 12),
      if (reputation.reviewCount == 0)
        Text(t(
            '完成交易後，雙方可以留下真實評價。',
            'After completing a trade, both people can share their experience.',
            '完成交易后，双方可以留下真实评价。'))
      else
        for (var star = 5; star >= 0; star--)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(34),
                    child: Text('$star ★')),
                Expanded(
                    child: LinearProgressIndicator(
                        value:
                            reputation.starCount(star) / reputation.reviewCount,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: AppColors.line)),
                SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(30),
                    child: Text('${reputation.starCount(star)}',
                        textAlign: TextAlign.right))
              ])),
    ]));
  }
}

DateTime? legacyPublicationTime(String id) {
  final value = int.tryParse(id.startsWith('listing-') ? id.substring(8) : '');
  return value == null || value < 1000000000000
      ? null
      : DateTime.fromMicrosecondsSinceEpoch(value, isUtc: true);
}

int comparePublicationNewest(BabyItem a, BabyItem b) {
  final comparison = (b.publicationTime ??
          DateTime.fromMillisecondsSinceEpoch(0))
      .compareTo(a.publicationTime ?? DateTime.fromMillisecondsSinceEpoch(0));
  return comparison != 0 ? comparison : b.id.compareTo(a.id);
}

int ageProximity(String itemAge, String preferredAge) {
  if (preferredAge.isEmpty || itemAge == preferredAge) return 0;
  final item = kAgeRanges.indexOf(itemAge),
      preferred = kAgeRanges.indexOf(preferredAge);
  if (item < 0 || preferred < 0) return 1000;
  return (item - preferred).abs();
}

String normalizeHongKongPhoneNumber(String raw) {
  final value = raw.replaceAll(RegExp(r'[\s()\-]'), '');
  if (RegExp(r'^\d{8}$').hasMatch(value)) return '+852$value';
  if (value.startsWith('00852')) return '+852${value.substring(5)}';
  return value;
}

class PhoneLoginAttempt {
  int current = 0;
  bool _active = true, _finished = false, _verifying = false;
  int start() {
    _finished = false;
    _verifying = false;
    return ++current;
  }

  bool isCurrent(int token) => _active && !_finished && token == current;
  bool beginVerification(int token) {
    if (!isCurrent(token) || _verifying) return false;
    _verifying = true;
    return true;
  }

  void releaseVerification() {
    _verifying = false;
  }

  bool finish(int token) {
    if (!isCurrent(token)) return false;
    _finished = true;
    return true;
  }

  void cancel() {
    _active = false;
    current++;
  }
}

class ReviewReportsPage extends StatelessWidget {
  const ReviewReportsPage(
      {required this.language, required this.backend, super.key});
  final String language;
  final FirebaseBackend backend;
  @override
  Widget build(BuildContext context) {
    final t = AppText(language);
    return ListView(padding: const EdgeInsets.all(20), children: [
      PageHeader(title: t('評語舉報管理', 'Review reports', '评语举报管理')),
      Text(t(
          '低分或意見不同並非違規。隱藏只處理違規文字，保留原有星級及評分。',
          'A low score or disagreement is not a violation. Hide inappropriate text while retaining its original star rating.',
          '低分或意见不同并非违规。隐藏只处理违规文字，保留原有星级及评分。')),
      const SizedBox(height: 16),
      StreamBuilder<List<ItemReport>>(
          stream: backend.watchReviewReports(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(t(
                  '未能載入，請確認管理員權限及網絡。',
                  'Could not load reports. Check admin access and connection.',
                  '未能载入，请确认管理员权限及网络。'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.isEmpty) {
              return Text(t('暫時未有評語舉報', 'No review reports yet', '暂时没有评语举报'));
            }
            return Column(children: [
              for (final report in snapshot.data!)
                _ReviewReportCard(
                    key: ValueKey(report.id),
                    report: report,
                    backend: backend,
                    language: language)
            ]);
          }),
    ]);
  }
}

class _ReviewReportCard extends StatefulWidget {
  const _ReviewReportCard(
      {required this.report,
      required this.backend,
      required this.language,
      super.key});
  final ItemReport report;
  final FirebaseBackend backend;
  final String language;
  @override
  State<_ReviewReportCard> createState() => _ReviewReportCardState();
}

class _ReviewReportCardState extends State<_ReviewReportCard> {
  late Future<TransactionReview?> _review =
      widget.backend.loadReviewForModeration(widget.report.reviewId!);
  bool _busy = false;
  String? _error;
  Future<void> _act(bool? hide) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.backend.moderateReviewReport(widget.report, hide: hide);
      if (mounted) {
        setState(() => _review =
            widget.backend.loadReviewForModeration(widget.report.reviewId!));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = AppText(widget.language)('未確認處理成功，請稍後重試。',
            'Action was not confirmed. Retry later.', '尚未确认处理成功，请稍后重试。'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText(widget.language);
    return CardBlock(
        margin: const EdgeInsets.only(bottom: 12),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
              '${t('舉報原因', 'Reported reason', '举报原因')}：${t.value(widget.report.reason)}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(widget.report.status == 'resolved'
              ? t('已處理', 'Resolved', '已处理')
              : t('待審核', 'Pending review', '待审核')),
          FutureBuilder<TransactionReview?>(
              future: _review,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(t('未能載入原評語', 'Could not load the original review',
                      '未能载入原评语'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                final review = snapshot.data;
                if (review == null) {
                  return Text(t(
                      '評價已不存在，可關閉舉報。',
                      'Review no longer exists. You can close the report.',
                      '评价已不存在，可关闭举报。'));
                }
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('${review.authorName} · ${review.rating} / 5'),
                      if (review.note.isNotEmpty) Text(review.note),
                      if (review.reply.isNotEmpty)
                        Text('${t('回覆', 'Response', '回复')}：${review.reply}'),
                      const SizedBox(height: 12),
                      OutlinedButton(
                          onPressed:
                              _busy ? null : () => _act(!review.commentHidden),
                          child: Text(review.commentHidden
                              ? t('恢復評語', 'Restore comment', '恢复评语')
                              : t(
                                  '隱藏違規評語（保留星級）',
                                  'Hide inappropriate text (keep stars)',
                                  '隐藏违规评语（保留星级）'))),
                    ]);
              }),
          if (widget.report.status != 'resolved')
            TextButton(
                onPressed: _busy ? null : () => _act(null),
                child: Text(t(
                    '毋須處理，關閉舉報', 'No violation — close report', '无需处理，关闭举报'))),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.red)),
        ]));
  }
}
