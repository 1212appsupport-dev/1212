// Shared wording for the in-app pages and the public-page generator.
const legalRevision = '2026-12-09';
const legalOperatorName = 'CHEUNG TIN CHAU JUSTIN';
const legalSupportEmail = '1212app.support@gmail.com';
const legalPublicBaseUrl = 'https://project-8156903810836915343.web.app/legal';
const legalAccountDeletionReady = false;
const legalDocumentIds = ['terms', 'privacy', 'safety', 'delete-account'];

String legalDocumentUrl(String id, String language) =>
    '$legalPublicBaseUrl/$id${language == 'English' ? '-en' : ''}.html';

// Publishing an accurate current policy does not approve the app for store release.
bool legalPublicationReady(Map config) =>
    config['publishReady'] == true &&
    config['policyReviewed'] == true &&
    config['operatorName'] == legalOperatorName &&
    config['supportEmail'] == legalSupportEmail &&
    config['accountDeletionReady'] == legalAccountDeletionReady;

bool legalStoreReleaseReady(Map config) =>
    legalPublicationReady(config) && legalAccountDeletionReady;

({String title, List<String> sections}) legalDocument(
    String id, String language) {
  final english = language == 'English';
  final document = _documents[id]!;
  return (
    title: document[english ? 'enTitle' : 'zhTitle'] as String,
    sections: [
      ...List<String>.from(document[english ? 'en' : 'zh'] as List),
      english
          ? 'Operator: $legalOperatorName (individual).'
          : '營運者：$legalOperatorName（個人）。',
      english
          ? 'Customer support and privacy enquiries: $legalSupportEmail'
          : '客服及私隱查詢：$legalSupportEmail',
    ]
  );
}

const _documents = {
  'terms': {
    'zhTitle': '使用條款',
    'enTitle': 'Terms of use',
    'zh': [
      '1212 為香港家長及照顧者提供兒童用品出售、免費轉贈及交換資訊。服務供年滿 18 歲人士使用。刊登、付款及交收條件由交易雙方確認；1212 現時不代收款項、不提供託管付款，亦不逐件檢驗物品。',
      '請使用你有權使用的登入帳戶，保護登入憑證及驗證碼。不得冒認他人、濫用帳戶、刷交易或評價，或未經同意刊登他人的相片及個人資料。',
      '群主可更改群組資料、移除成員、解除重新加入限制、重設私人邀請碼、轉移群主予現有成員或解散群組。被移除者須先獲群主解除限制才可重新加入。解散會停止群組存取並撤銷邀請碼，不會即時實體刪除儲存紀錄或已下載副本；由群組建立的獨立私人對話仍供雙方使用。用戶可封鎖／解除封鎖私人訊息及舉報用戶或訊息；封鎖停止雙方新增私人訊息，不刪除舊紀錄，亦不隱藏共同群組內的用戶。',
      '你必須有權轉讓所刊登物品，並如實說明型號、配件、適用年齡、瑕疵、使用痕跡、清潔情況及交易條件。不可單憑「九成新」等標籤省略已知問題。',
      '禁止違法、冒牌、被召回、受污染、損壞而有安全風險、受限制醫療用品，以及不適合兒童使用的物品。餵食、護理及衛生類用品只可按平台限制刊登全新未拆物品。',
      '不得發布騷擾、威脅、色情、仇恨、詐騙、垃圾廣告或侵犯他人權利的內容。用戶可建立公開或私人爸媽 Group。公開群組可供登入用戶查找及加入；私人群組須持有有效邀請碼加入。成員可閱讀歷史訊息及分享刊登。請私下保管邀請碼；私人群組不會把已公開的市場刊登改為私人。',
      '刊登相片的辨識功能只協助分類及辨識文字，不會自動估價或判斷適用年齡。辨識結果須由用戶核對；文字不會自動加入刊登。用戶須確認資料、安全及衛生；平台沒有提供自動安全認證或召回保證。',
      '買賣、贈送及交換雙方應在交收前確認物品、價錢、地點、配件、取消及退款安排。出價、接受或還價只記錄雙方議價安排，不會自動扣款或證明已交收；完成交收後由物主確認，雙方才可獨立評價。遇到可疑或不符描述的物品，請停止交易並使用刊登舉報功能。',
      '管理員可調查舉報、下架內容、限制違規帳戶及保留處理所需紀錄。上述說明不限制任何適用法律下不可排除的責任或用戶權利。',
      '測試版功能及條款可能更新；影響個人資料用途或重要權利的改動，會在適當位置通知並按需要取得同意。',
    ],
    'en': [
      '1212 helps parents and caregivers in Hong Kong list, buy, give away and swap children’s items. The service is for adults aged 18 or over. Participants agree payment and handover arrangements directly. 1212 currently does not collect payments, provide escrow or inspect every item.',
      'Use an account you are entitled to use and keep credentials and verification codes private. Do not impersonate others, abuse accounts, fabricate trades or reviews, or publish someone else’s images or personal information without permission.',
      'Group owners may edit group details, remove members, restore their ability to join, reset private invite codes, transfer ownership to a current member, or close the group. Removal blocks rejoining until the owner restores access. Closing revokes group access and invite codes; it does not instantly erase stored records or copies already downloaded. A separate private chat remains available to its participants after leaving or closing the source group. Users can block or unblock private messages and report users or messages. Blocking stops new messages in both directions; it does not erase existing records or hide people in shared groups.',
      'You must have the right to transfer a listed item. Describe its model, accessories, suitable age, defects, wear, cleaning status and trading conditions honestly. A condition label does not replace disclosure of known defects.',
      'Illegal, counterfeit, recalled, contaminated or dangerously damaged products, restricted medical products and items unsuitable for children are prohibited. Feeding, care and hygiene categories are restricted to new, unopened items under the listing rules.',
      'Harassment, threats, sexual or hateful content, scams, spam and infringement of others’ rights are prohibited. Users can create public or private parent groups. Public groups are discoverable; private groups require a valid invite code. Members can read group history and share listings. Anyone holding an invite code may join, so share codes privately. Private group settings do not make an already-public marketplace listing private.',
      'Photo recognition for listings assists only with classification and text recognition. It does not automatically estimate prices or suitable ages. Users must check the results; extracted text is not automatically added to a listing. Users must verify descriptions, safety and hygiene. There is no automatic safety certification or guaranteed recall screening.',
      'Before a sale, giveaway or swap, agree the item, amount, location, accessories, cancellation and refund arrangements. Offers, acceptance and counteroffers record the negotiation; they do not charge a payment or confirm handover. After handover the owner confirms completion, and each participant can review the other independently. Stop a suspicious transaction and use the listing report feature for misleading or unsafe items.',
      'Administrators may investigate reports, remove listings, restrict abusive accounts and retain records needed to handle the matter. These terms do not exclude liabilities or user rights that cannot lawfully be excluded.',
      'Features and terms may change during testing. Material changes affecting personal data use or important rights will be communicated appropriately, with consent obtained when needed.',
    ],
  },
  'privacy': {
    'zhTitle': '私隱政策',
    'enTitle': 'Privacy policy',
    'zh': [
      '本政策說明 1212 如何處理資料。營運者為 $legalOperatorName，以個人身分營運。客服及資料查閱／更正查詢可透過文末的電郵聯絡。',
      '登入時可取得 Firebase 用戶識別碼、登入方式、姓名，以及登入供應商按你授權提供的電郵、電話號碼及頭像。1212 不會取得你的 Apple 或 Google 帳戶密碼。手機驗證由 Google/Firebase 處理。',
      '你提交的資料包括刊登文字與相片、交收地點或港鐵站、私人對話文字與相片、圈子文字與相片、收藏、最近及已儲存搜尋、關注、交易評價及舉報。家庭問卷與小朋友年齡範圍屬自願資料；可略過問卷，不需提供小朋友姓名、出生日期、學校或健康資料。',
      '資料用於提供帳戶、刊登、搜尋推薦、溝通、交易紀錄、安全管理及產品改善。家庭問卷作產品改善參考，不作公開展示。展示名稱與雲端頭像會存於獨立公開個人頁。粉絲及關注總數、完成交易次數、交易評分平均分及評價數會公開；私人關注名單不會因此公開。你提交評價時，名稱、星級及評語會公開，對方可公開回覆。交易評分範圍為 0–5 分，0 分亦為有效評分；所有有效評分（包括低分）均計入平均分；評語請勿加入聯絡資料。用戶可舉報違規評語；獲授權管理員可隱藏違規文字並保留星級，原文會另存於非公開審核紀錄，供處理舉報及恢復評語。家庭問卷、收藏及登入聯絡資料不會放入公開個人頁。刊登及圈子訊息可能供其他用戶查看；請勿在公開位置上載敏感個人資料。',
      'App 於開啟、返回前景及前景使用約每五分鐘記錄伺服器活動時間。登入聯絡資料及活動紀錄只供本人和獲授權管理員作帳戶、安全及支援管理，不會展示於公開個人頁。群組相片於相片服務啟用後只供群組成員透過登入權限讀取；離開群組不能收回其他成員已儲存的副本。',
      '由群組開啟的私人對話會獨立儲存，只供對話參與者及獲授權管理員存取；離開或解散原群組不會刪除該獨立對話。移除成員及群主轉移資料會用於執行群組權限。相片儲存啟用後，私人聊天相片須由已登入的對話參與者讀取，不作公開圖片連結發布。舉報會保留相關訊息文字及相片參照，供授權管理員審核。個人封鎖狀態只供相關雙方查看，封鎖名單不公開；已下載副本無法收回。',
      '私人對話供參與者使用；獲授權管理員可能因舉報、安全或支援需要存取相關紀錄。對話並非端對端加密服務。',
      'Firebase／Google 提供驗證、資料庫、相片儲存及背景推送服務（啟用後），可能處理裝置識別碼、網絡及安全紀錄。Firestore 目前設於香港，但這不表示所有供應商的驗證、傳送、備份或支援處理均只在香港進行。',
      '相片辨識在裝置上以 Apple Vision 或 Google ML Kit 運行；此辨識步驟不會把相片交給遠端生成式 AI。另行發佈的相片會按雲端相片功能的啟用情況上載。請自行確認辨識結果。',
      '如你允許通知，App 會登記裝置推送識別碼及語言，用於私人／群組新訊息、交易更新、收藏物品成交及自願開啟的搜尋配對提醒。通知內容、偏好及已讀時間會存在私人帳戶，以便跨裝置同步；最近搜尋最多保留 10 個，已儲存搜尋最多 20 個。可在通知中心關閉個別類別；搜尋配對預設關閉。登出時會嘗試移除該裝置登記。推送不包含私人訊息正文或搜尋產品詳情。你可在手機設定撤回通知、相機或相簿權限。拒絕通知不影響手動開啟聊天室。',
      '查閱、更正、刪除或保留資料查詢，可使用「聯絡客服 → 個人資料申請」或電郵 1212app.support@gmail.com。電郵只會在你自行寄出後送達。營運者會按適用法例處理，可能要求合理資料核實帳戶，但不會要求密碼、一次性驗證碼或身分證照片。提交申請不代表資料已刪除；如需保留部分紀錄，會說明原因，確認清理後才會通知完成。',
      '1212 不出售個人資料。資料可能按服務所需交予供應商、按合法要求披露，或供獲授權人員處理舉報。未經另行說明及所需同意，不會把家庭問卷用於直接促銷。',
      '資料只應保留至提供服務、處理爭議、安全或法律要求所需的期間。刊登刪除目前為下架保留紀錄；登出不等於刪除帳戶或雲端資料。App 已有刪除帳戶入口，但雲端刪除服務仍未啟用；顯示失敗不代表資料已刪除。服務啟用後會移除帳戶、個人頁、刊登及本人發出的訊息；其他交易參與者保留去識別化交易紀錄，其他成員仍在的群組交由另一位成員管理。無法收回其他人已下載的副本。營運者會人工覆核保留需要，資料不再有用途且無適用保留理由時安排清理；App 並不在固定日數後自動刪除全部紀錄。備份及他人已下載副本按供應商或持有人的安排處理，可向客服查詢個別申請狀態。',
    ],
    'en': [
      'This policy explains how 1212 handles information. The operator is $legalOperatorName, operating as an individual. Use the email at the end for support, access or correction enquiries.',
      'Sign-in may provide a Firebase user ID, sign-in method, name and, with your authorization, an email address, phone number or profile photo from your provider. 1212 does not receive your Apple or Google password. Google/Firebase handles phone verification.',
      'Information you provide includes listings and photos, handover areas or MTR stations, private conversation text and photos, circle messages and photos, favorites, recent and saved searches, follows, trade reviews and reports. Family survey answers and children’s age ranges are voluntary. You can skip the survey; children’s names, dates of birth, schools and health details are not required.',
      'We use information for accounts, listings, search recommendations, communication, trade records, safety administration and product improvements. Survey answers are not publicly displayed. Display names and cloud profile photos are stored in a separate public profile. Follower and following totals, completed trade counts, transaction-linked rating averages and review counts are public. Private follow lists are not exposed by these totals. When you submit a review, your display name, stars and comments are public; the recipient may post a public reply. Transaction ratings range from 0 to 5. Zero is a valid score, and all valid ratings, including low scores, contribute to the average. Do not include contact details in reviews. Users can report inappropriate review text. Authorized administrators may hide that text while retaining its star rating; the original text is kept in a non-public moderation record for report handling and restoration. Family answers, favorites and sign-in contact details are excluded from that profile. Listings and circle messages may be seen by other users. Do not post sensitive personal information in public areas.',
      'The app records a server activity time when opened, when returning to the foreground, and about every five minutes while in use. Sign-in contact details and activity records are accessible only to the user and authorized administrators for account, safety and support management, and are excluded from public profiles. Once photo services are enabled, group photos require signed-in membership to read. Leaving a group cannot recall copies already saved by other members.',
      'Private conversations started from a group are stored separately and are available only to their participants and authorized administrators. Leaving or closing the source group does not delete a separate private chat. Removal and ownership changes are recorded to enforce group permissions. Once photo storage is enabled, private-chat photos require signed-in participant access and are not published as public image links. Reports retain the relevant message text and photo references for authorized administrator review. Personal block records are visible only within the affected pair; your block list is private to you. Blocking cannot recall downloaded copies.',
      'Private conversations are for their participants. Authorized administrators may access relevant records when needed for reports, safety or support. Conversations are not an end-to-end encrypted service.',
      'Firebase/Google supplies authentication, databases, photo storage and background push delivery when enabled. These services may process device identifiers, network and security records. Firestore is currently located in Hong Kong; this does not mean all provider authentication, delivery, backup or support processing takes place only in Hong Kong.',
      'Photo recognition runs on the device using Apple Vision or Google ML Kit. This recognition step does not send photos to a remote generative AI service. Photos you publish may separately be uploaded when cloud photo features are enabled. Check all suggested information yourself.',
      'If you allow notifications, the app registers a device push identifier and language for private/group messages, trade updates, completed saved items and optional search-match alerts. Notification content, preferences and read times are stored privately for cross-device sync. Up to 10 recent searches and 20 saved searches are kept. Each category can be disabled in Notifications; search alerts are off by default. The app attempts to remove the device registration on sign-out. Push alerts contain neither private message text nor searched-product details. You can revoke notification, camera and photo-library permissions in your device settings. You can still open chats manually without notifications.',
      'For access, correction, deletion or retention enquiries, use Contact support > Privacy request or email 1212app.support@gmail.com. The draft is sent only when you choose to send it in your email app. Requests are handled by the operator under applicable law, with reasonable account verification without passwords or one-time codes. Do not send identity document photos. A request is not an automatic confirmation that cloud data has been erased. The operator reviews retention needs case by case and explains any continuing purpose or applicable basis for retention. A request is not marked as erased until cleanup has been confirmed.',
      '1212 does not sell personal information. Information may be handled by service providers, disclosed where lawfully required, or accessed by authorized staff for reports. Family survey data will not be used for direct marketing without appropriate notice and any required consent.',
      'Information should be kept only as long as needed for the service, disputes, safety or legal requirements. Deleting a listing currently removes it from display while retaining a record. Signing out does not delete an account or cloud data. The app has a deletion entry, but the cloud deletion service is not yet enabled; an error does not mean data has been erased. Once enabled, it removes the account, public profile, listings and messages authored by that user. Other participants keep a de-identified transaction record, and groups with other members transfer to another member. Copies already downloaded by others cannot be recalled. The operator periodically reviews retention needs manually and arranges cleanup when records are no longer needed and there is no applicable basis to keep them. The app does not automatically erase all records after a fixed number of days. Backups and downloaded copies may be subject to separate provider or recipient handling; contact support for the status of a particular request.',
    ],
  },
  'delete-account': {
    'zhTitle': '帳戶及資料刪除申請',
    'enTitle': 'Account and data deletion requests',
    'zh': [
      '毋須登入 App，直接電郵 1212app.support@gmail.com，主旨填寫「1212 帳戶及資料刪除申請」。也可在 App「我的 → 聯絡客服 → 個人資料申請」開啟電郵草稿。',
      '請說明希望刪除帳戶還是指定資料，以及用於登入 1212 的電郵或電話，供核對帳戶。不要提供密碼、驗證碼、身分證照片或孩子的個人資料；如需其他合理核實資料，營運者會再聯絡你。',
      '現時雲端自動刪帳戶服務未啟用。電郵申請交由營運者跟進；本頁或寄出電郵均不會即時刪除資料。未獲確認前，不應假設帳戶、相片或訊息已移除。此頁不代表商店上架或自動刪除服務已通過驗收。',
      '申請範圍可包括帳戶、公開個人頁、本人刊登及發出的訊息與相片，須先核實身分及實際清理結果。如有爭議、安全或法律上的保留需要，會說明保留哪些紀錄及原因。其他參與者可能保留去識別化交易紀錄、自己的訊息及已下載副本。',
      '營運者會回覆申請，說明處理進度及適用的保留安排，核實清理後才確認完成。亦可就部分資料提出查閱、更正或刪除查詢；完整資料用途及保留說明見私隱政策。',
    ],
    'en': [
      'You can request deletion without signing in to the app. Email 1212app.support@gmail.com with the subject “1212 account and data deletion request”, or open an email draft through Me > Contact support > Privacy request in the app.',
      'Say whether you want to delete the account or specific data, and provide the email address or phone number used to sign in to 1212 so the account can be identified. Do not send passwords, verification codes, identity document photos or children’s personal information. The operator will contact you if further reasonable account verification is needed.',
      'The automated cloud account-deletion service is not enabled at present. Email requests are followed up by the operator. Neither visiting this page nor sending an email instantly deletes data. Until completion is confirmed, do not assume that an account, photo or message has been erased. This page does not mean that store-release requirements or automated deletion have passed validation.',
      'The requested scope can include the account, public profile, listings, and messages and photos authored by the account holder, subject to identity verification and confirmed cleanup. If some records need to be retained for disputes, safety or legal reasons, the operator will explain which records and why. Other participants may keep de-identified trade records, their own messages and downloaded copies.',
      'The operator will reply, explain progress and any applicable retention arrangements, and confirm the outcome after cleanup has been verified. You may also request access, correction or deletion of specific information. See the privacy policy for the full explanation of data use and retention.',
    ],
  },
  'safety': {
    'zhTitle': '安全指引',
    'enTitle': 'Safety guide',
    'zh': [
      '選擇符合小朋友年齡及能力的用品。細小零件、磁石、鈕扣電池、長繩及破損配件可能造成窒息、吞嚥或纏繞風險；有疑問就不要使用或轉讓。',
      '檢查品牌、型號、批次、製造年份、說明書及召回資料。嬰兒床、汽車安全座椅、高椅及電器要特別小心；安全座椅如有事故史、過期或無法確認歷史，不應當作安全用品轉讓。',
      '清潔標籤不是衛生認證。餵食、護理及衛生類用品須符合全新未拆限制；不要轉讓受污染、發霉或來歷不明的用品。',
      '請拍攝實物、配件及瑕疵。收到物品時檢查功能、穩固程度、破損及是否與描述相符。AI 建議不能代替製造商說明或安全檢查。',
      '交收選擇日間、有其他人在場的公開位置。不要公開住址、證件、孩子的學校或行程；避免帶小朋友到不熟悉的私人地點。',
      '付款前確認物品及對方身分。1212 現時沒有託管付款；不要相信要求付款才可收取贈品、輸入銀行密碼或提供一次性驗證碼的訊息。',
      '在 App 內保留交易條件及交收安排。遇到詐騙、騷擾或危險物品，停止交易並舉報；如有即時人身危險，在香港致電 999 求助。',
      '公開群組可供未被限制且符合加入條件的登入用戶加入，私人群組須以有效邀請碼加入；加入後可讀取歷史訊息，離開亦無法收回其他成員已下載的副本。不要把私人聊天內容、小朋友相片或其他人的個人資料轉貼到圈子。',
    ],
    'en': [
      'Choose products suited to the child’s age and abilities. Small parts, magnets, button batteries, long cords and damaged accessories can cause choking, ingestion or entanglement risks. Do not use or transfer an item if you are unsure.',
      'Check the brand, model, batch, manufacture date, instructions and recall information. Take particular care with cots, car seats, high chairs and electrical products. Do not pass on a car seat as safe if it has an accident history, has expired or its history cannot be established.',
      'A cleaning label is not a hygiene certification. Feeding, care and hygiene items must meet the new-and-unopened restriction. Do not pass on contaminated, moldy or unknown-origin products.',
      'Photograph the actual item, accessories and defects. Check function, stability, damage and accuracy of the description at handover. AI suggestions do not replace manufacturer instructions or safety checks.',
      'Meet during the day in a public place with other people nearby. Do not publish home addresses, identity documents or children’s schools and schedules. Avoid taking children to unfamiliar private locations.',
      'Confirm the item and the other person before payment. 1212 currently offers no escrow. Do not trust requests to pay to receive a giveaway, enter bank passwords or share one-time verification codes.',
      'Keep trade conditions and handover arrangements in the app. Stop and report scams, harassment or unsafe items. For immediate danger to a person in Hong Kong, call 999.',
      'Public groups are discoverable and open to eligible signed-in users who are not restricted; private groups require a valid invite code. Joining gives access to message history. Leaving does not recall copies already downloaded by other members. Do not repost private conversations, children’s photos or other people’s personal information into a circle.',
    ],
  },
};
