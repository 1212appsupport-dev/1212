import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_1212/main.dart';
import 'package:flutter/material.dart';

AppState seedState() {
  final state = AppState();
  final items = <BabyItem>[];
  final conversations = <Conversation>[];
  items.addAll([
    const BabyItem(
      id: 'learning-table',
      title: 'VTech 益智學習桌',
      category: '玩具',
      ageRange: '18-24 個月',
      condition: '九成新',
      station: '太古站',
      tradeType: TradeType.free,
      trustLine: '4.8 分 · 皇冠家庭',
      sampleColor: AppColors.softBlue,
      sampleIcon: Icons.toys,
      ownerUserId: 'parent-amy',
      isFavorite: true,
    ),
    const BabyItem(
      id: 'stroller',
      title: 'Combi BB 車',
      category: '出行用品',
      ageRange: '6-9 個月',
      condition: '全新未用（無包裝）',
      station: '沙田站',
      tradeType: TradeType.sale,
      price: 380,
      trustLine: '已清潔 · 可面交',
      sampleColor: AppColors.softPink,
      sampleIcon: Icons.stroller,
      ownerUserId: 'parent-cherry',
    ),
    const BabyItem(
      id: 'wood-blocks',
      title: '木製積木一套',
      category: '玩具',
      ageRange: '2-3 歲',
      condition: '七成新或以下',
      station: '將軍澳站',
      tradeType: TradeType.swap,
      swapWish: '想換繪本或益智玩具',
      trustLine: '想換繪本或益智玩具',
      sampleColor: AppColors.softPurple,
      sampleIcon: Icons.extension_outlined,
      ownerUserId: 'parent-joey',
      isFavorite: true,
    ),
  ]);
  conversations.addAll([
    Conversation(
      id: 'seed-buy',
      parentName: 'Amy 媽媽',
      item: items.first,
      lastMessage: '今日六點太古站方便嗎？',
      tag: '購買',
    ),
    Conversation(
      id: 'seed-sell',
      parentName: 'Cherry 媽媽',
      item: items[1],
      lastMessage: '可以，我幫你留起。',
      tag: '售賣',
    ),
  ]);
  state.replaceItems(items);
  state.replaceConversations(conversations);
  return state;
}

extension FixtureLogin on AppState {
  void signInDemo() => signInWith('Demo');
  void signInWith(String method, {String? userId, String? displayMethod}) {
    final fixtures = accountProfile == null ? conversations.toList() : null;
    signInWithProfile(AccountProfile(
        userId: userId ?? 'local-${method.toLowerCase()}-user',
        name: 'Test parent',
        signInMethod: displayMethod ?? method,
        lastActiveAt: DateTime.now()));
    if (fixtures != null) replaceConversations(fixtures);
  }
}

Map<String, Object> fixturePreferences = {};
void setFixturePreferences(Map<String, Object> values) {
  fixturePreferences = values;
  SharedPreferences.setMockInitialValues(values);
}

TwelveTwelveApp fixtureApp(
    {Future<Conversation> Function(Conversation)? confirmTrade}) {
  final state = seedState();
  if (fixturePreferences['1212_signed_in_v1'] == true) {
    final raw = fixturePreferences['1212_account_v1'];
    if (raw is String) {
      state.signInWithProfile(AccountProfile.fromJson(jsonDecode(raw)));
    } else {
      state.signInDemo();
    }
    state.replaceConversations(state.conversations
        .map((c) => Conversation.fromJson({
              ...c.toJson(),
              'buyerUserId':
                  c.tag == '售賣' ? 'fixture-buyer' : state.currentUserId,
              'sellerUserId':
                  c.tag == '售賣' ? state.currentUserId : c.sellerUserId,
              'id': 'fixture-${c.id}'
            }))
        .toList());
  }
  return TwelveTwelveApp(initialState: state, confirmTrade: confirmTrade);
}
