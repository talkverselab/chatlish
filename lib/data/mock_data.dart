import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';

/// All seed content for the prototype.
class Mock {
  Mock._();

  // ---- Personas: 시험 코치 1 + 일상대화 친구 4 (언어별 캐릭터) ----
  static const personas = <Persona>[
    Persona(
      id: 'coach',
      name: 'Kai',
      tagline: '시험 코치',
      tone: '선택한 시험에 맞춰 출제·코칭 — TOEIC S/OPIc/OPI/TOEFL',
      taglineEn: 'Exam coach',
      toneEn: 'Questions and coaching for the exam you pick — TOEIC S/OPIc/OPI/TOEFL',
      taglineJa: '試験コーチ',
      taglineZh: '考试教练',
      taglineTw: '考試教練',
      toneJa: '選んだ試験に合わせて出題・コーチング — TOEIC S/OPIc/OPI/TOEFL',
      toneZh: '根据你选的考试出题和辅导 — TOEIC S/OPIc/OPI/TOEFL',
      toneTw: '依照你選的考試出題和指導 — TOEIC S/OPIc/OPI/TOEFL',
      avatarSeed: 'persona_coach',
      icon: Icons.track_changes_rounded,
      gradient: [Color(0xFF5B5BF0), Color(0xFF7A6CF0)],
      accent: AppColors.indigo,
    ),
    Persona(
      id: 'yuna',
      name: '유나',
      tagline: '서울 토박이 친구',
      tone: '카페투어·전시 수다쟁이 · 반말↔존댓말 자유',
      taglineEn: 'Your friend from Seoul',
      toneEn: 'Loves cafe hopping and exhibitions · switches between casual and polite Korean',
      taglineJa: 'ソウル生まれの友だち',
      taglineZh: '首尔本地朋友',
      taglineTw: '首爾在地朋友',
      toneJa: 'カフェ巡りと展示が好きなおしゃべり · タメ口と敬語を自由に',
      toneZh: '爱聊探店和看展 · 随意切换平语和敬语',
      toneTw: '愛聊咖啡廳和看展 · 隨意切換半語和敬語',
      avatarSeed: 'persona_yuna',
      icon: Icons.local_cafe_rounded,
      gradient: [Color(0xFFFF6A5E), Color(0xFFFF3D8A)],
      accent: AppColors.coral,
      targetLang: 'ko',
    ),
    Persona(
      id: 'sophie',
      name: 'Sophie',
      tagline: '런던의 위트있는 친구',
      tone: '브런치·여행 토크 · 자연스러운 구어체 영어',
      taglineEn: 'Your witty friend in London',
      toneEn: 'Brunch and travel talk · natural spoken English',
      taglineJa: 'ロンドンのウィットに富んだ友だち',
      taglineZh: '伦敦的风趣朋友',
      taglineTw: '倫敦的風趣朋友',
      toneJa: 'ブランチと旅行の話 · 自然な話し言葉の英語',
      toneZh: '早午餐和旅行话题 · 地道的英语口语',
      toneTw: '早午餐和旅行話題 · 道地的英語口語',
      avatarSeed: 'persona_sophie',
      icon: Icons.local_bar_rounded,
      gradient: [Color(0xFF11B5A6), Color(0xFF18C7B6)],
      accent: AppColors.teal,
      targetLang: 'en',
    ),
    Persona(
      id: 'ren',
      name: 'Ren',
      tagline: '도쿄의 차분한 친구',
      tone: '영화·산책 이야기 · 부드러운 일본어(タメ口/敬語)',
      taglineEn: 'Your calm friend in Tokyo',
      toneEn: 'Movies and long walks · gentle Japanese (タメ口/敬語)',
      taglineJa: '東京の落ち着いた友だち',
      taglineZh: '东京的沉稳朋友',
      taglineTw: '東京的沉穩朋友',
      toneJa: '映画と散歩の話 · やわらかい日本語（タメ口/敬語）',
      toneZh: '电影和散步话题 · 温和的日语（タメ口/敬語）',
      toneTw: '電影和散步話題 · 溫和的日語（タメ口/敬語）',
      avatarSeed: 'persona_ren',
      icon: Icons.movie_outlined,
      gradient: [Color(0xFF8B5CF6), Color(0xFFA78BFA)],
      accent: AppColors.indigo,
      targetLang: 'ja',
    ),
    Persona(
      id: 'wei',
      name: 'Wei',
      tagline: '상하이의 활발한 친구',
      tone: '맛집·테크 수다 · 유행어 섞인 중국어',
      taglineEn: 'Your lively friend in Shanghai',
      toneEn: 'Food spots and tech chat · Chinese with a bit of slang',
      taglineJa: '上海の元気な友だち',
      taglineZh: '上海的活泼朋友',
      taglineTw: '上海的活潑朋友',
      toneJa: 'グルメとテックの話 · 流行語まじりの中国語',
      toneZh: '美食和科技闲聊 · 夹带流行语的中文',
      toneTw: '美食和科技閒聊 · 夾帶流行語的中文',
      avatarSeed: 'persona_wei',
      icon: Icons.ramen_dining_rounded,
      gradient: [Color(0xFFFF9F43), Color(0xFFFFC169)],
      accent: AppColors.coral,
      targetLang: 'zh',
    ),
  ];

  /// 일상대화 친구 중 [lang]을 쓰는 페르소나. 그 언어 친구가 없으면 코치(코치는 학습 언어로 말한다) —
  /// 예전에는 영어 친구 Sophie 로 떨어져 프랑스어 학습자의 첫 방이 영어였다(2026-12-13).
  static Persona personaForLang(String lang) => personas.firstWhere(
        (p) => p.id != 'coach' && p.targetLang == lang,
        orElse: () => personas.firstWhere((p) => p.id == 'coach'),
      );

  // ---- Onboarding goals: 일상 3종 + 학습언어별 시험 + 비즈니스 ----
  static const _commonGoals = <(String, IconData)>[
    ('친구만들기', Icons.emoji_people_rounded),
    ('회화실력늘리기', Icons.trending_up_rounded),
    ('일상대화하기', Icons.chat_bubble_outline_rounded),
  ];

  /// 시험 메뉴는 배우려는 언어를 따른다 — 영어=TOEIC/TOEFL/OPIc,
  /// 비영어=OPI(ACTFL 전언어 인터뷰). 비즈니스는 공통.
  static List<(String, IconData)> goalsFor(String targetLang) => [
        ..._commonGoals,
        if (targetLang == 'en') ...const [
          ('TOEIC', Icons.workspace_premium_rounded),
          ('TOEFL', Icons.school_rounded),
          ('OPIc', Icons.record_voice_over_rounded),
        ] else
          const ('OPI', Icons.forum_rounded),
        const ('비즈니스', Icons.business_center_rounded),
      ];

  /// 목표 키(저장·비교·서버 전송에 쓰는 값)를 화면 글자로. 키 자체는 바꾸지 않는다.
  static String goalLabel(String key) => switch (key) {
        '친구만들기' => tr('친구만들기', 'Make friends', ja: '友だちを作る', zh: '交朋友', tw: '交朋友'),
        '회화실력늘리기' => tr('회화실력늘리기', 'Improve my speaking', ja: '会話力を伸ばす', zh: '提高口语', tw: '提升口說'),
        '일상대화하기' => tr('일상대화하기', 'Everyday conversation', ja: '日常会話', zh: '日常对话', tw: '日常對話'),
        '비즈니스' => tr('비즈니스', 'Business', ja: 'ビジネス', zh: '商务', tw: '商務'),
        _ => key,
      };

  static const interestsPool = <String>[
    'K-pop', 'K-drama', 'Anime', 'Travel', 'Coffee', 'Photography',
    'Gaming', 'Cooking', 'Hiking', 'Fashion', 'Football', 'Movies',
    'Indie music', 'Startups', 'Books', 'Running',
  ];

  // ---- Community (Tandem-style rows) ----
  static const community = <CommunityUser>[
    CommunityUser(
        name: 'Haruka', photoSeed: 'c1', status: '카페에서 영어로 수다 떨 사람!',
        nativeLang: 'ja', learningLang: 'en', online: true, extraLangs: 1,
        lat: 0.30, lng: 0.42),
    CommunityUser(
        name: 'Mateo', photoSeed: 'c2', status: 'Learning Korean for my Seoul trip ✈️',
        nativeLang: 'en', learningLang: 'ko', online: true, lat: 0.62, lng: 0.20),
    CommunityUser(
        name: '小雨', photoSeed: 'c3', status: '谁想聊聊韩国文化？',
        nativeLang: 'tw', learningLang: 'ko', online: false, extraLangs: 2,
        lat: 0.48, lng: 0.70),
    CommunityUser(
        name: 'Chloe', photoSeed: 'c4', status: 'OPIc IH 같이 준비해요 🔥',
        nativeLang: 'ko', learningLang: 'en', online: true, lat: 0.55, lng: 0.55),
    CommunityUser(
        name: 'Tareq', photoSeed: 'c5', status: 'Anime without subtitles is the dream',
        nativeLang: 'en', learningLang: 'ja', online: false, lat: 0.25, lng: 0.30),
    CommunityUser(
        name: 'Linh', photoSeed: 'c6', status: 'Hỏi mình về tiếng Việt nhé!',
        nativeLang: 'vi', learningLang: 'ko', online: true, extraLangs: 1,
        lat: 0.70, lng: 0.78),
  ];

  // ---- Discover / swipe profiles (Hinge-style) ----
  static final discover = <MatchProfile>[
    MatchProfile(
      name: 'Yuna',
      age: 24,
      city: 'Seoul',
      country: 'South Korea',
      photos: [Img.person('yuna1'), Img.person('yuna2'), Img.person('yuna3')],
      nativeLang: 'ko',
      fluent: ['ko'],
      learning: ['en'],
      level: 'B1',
      bio: 'Designer by day. Trying to sound natural, not like a textbook 😅',
      interests: ['K-drama', 'Coffee', 'Photography', 'Indie music'],
      prompts: const [
        PromptCard('My simple pleasures', 'A flat white + 90s city pop on a rainy Seoul afternoon.'),
        PromptCard("I'll know it's going well if", 'we lose track of time arguing about playlists.'),
      ],
      verified: true,
      online: true,
      distanceKm: 2.4,
    ),
    MatchProfile(
      name: 'Ren',
      age: 27,
      city: 'Osaka',
      country: 'Japan',
      photos: [Img.person('ren1'), Img.person('ren2')],
      nativeLang: 'ja',
      fluent: ['ja', 'en'],
      learning: ['ko'],
      level: 'A2',
      bio: 'Ramen scientist. Want to read Korean webtoons raw.',
      interests: ['Anime', 'Cooking', 'Gaming', 'Travel'],
      prompts: const [
        PromptCard('We should debate this', 'Tonkotsu vs gukbap. I have charts.'),
        PromptCard('Teach me one slang word', 'and I will teach you one in Kansai-ben.'),
      ],
      verified: true,
      online: false,
      distanceKm: 1100,
    ),
    MatchProfile(
      name: 'Sophie',
      age: 29,
      city: 'Toronto',
      country: 'Canada',
      photos: [Img.person('sophie1'), Img.person('sophie2'), Img.person('sophie3')],
      nativeLang: 'en',
      fluent: ['en'],
      learning: ['ko'],
      level: 'A1',
      bio: 'NewJeans got me here, honestly. Patient teachers welcome 🙏',
      interests: ['K-pop', 'Running', 'Books', 'Coffee'],
      prompts: const [
        PromptCard('Green flags I look for', 'someone who corrects me *gently*.'),
        PromptCard('My most useless talent', 'memorising choreo I will never perform.'),
      ],
      verified: false,
      online: true,
      distanceKm: 9800,
    ),
    MatchProfile(
      name: 'Wei',
      age: 31,
      city: 'Taipei',
      country: 'Taiwan',
      photos: [Img.person('wei1'), Img.person('wei2')],
      nativeLang: 'tw',
      fluent: ['tw', 'zh'],
      learning: ['en'],
      level: 'B2',
      bio: 'Product manager. Here to keep my business English sharp.',
      interests: ['Startups', 'Hiking', 'Photography', 'Movies'],
      prompts: const [
        PromptCard('A non-negotiable', 'night markets are a personality trait.'),
        PromptCard('Best way to ask me out', 'pitch me a 3-bullet itinerary.'),
      ],
      verified: true,
      online: false,
      distanceKm: 1480,
    ),
  ];

  // ---- Chat threads ----
  static const threads = <ChatThread>[
    ChatThread(
        name: 'Mia · K-fandom 친구', photoSeed: 'persona_kfan',
        last: '오늘 연습한 표현 3개 복습할까? ✨', time: 'now', unread: 2, online: true,
        isPersona: true, nativeLang: 'en', learningLang: 'en', needsReply: true),
    ChatThread(
        name: 'Yuna', photoSeed: 'yuna1',
        last: 'haha okay teach me one more!', time: '14:02', unread: 1, online: true,
        nativeLang: 'ko', learningLang: 'en', needsReply: true),
    ChatThread(
        name: 'Sophie', photoSeed: 'sophie1',
        last: '안녕하세요! 저는 소피예요 🙂', time: '어제', unread: 0, online: true,
        nativeLang: 'en', learningLang: 'ko'),
    ChatThread(
        name: 'Daniel · TOEFL 감독관', photoSeed: 'persona_toefl',
        last: 'Your response scored 24/30. Let’s push delivery.', time: '어제', unread: 0,
        online: false, isPersona: true, nativeLang: 'en', learningLang: 'en'),
    ChatThread(
        name: 'Ren', photoSeed: 'ren1',
        last: 'Chào! 잘 부탁해요 🙇', time: '25/11/4', unread: 0, online: false,
        nativeLang: 'ja', learningLang: 'ko'),
    ChatThread(
        name: 'Wei', photoSeed: 'wei1',
        last: 'Let me know if that email sounds natural.', time: '25/10/28', unread: 0,
        online: false, nativeLang: 'tw', learningLang: 'en'),
  ];

  // ---- Expression-ladder suggestions (keyed by a rough intent) ----
  // 사다리 천장 = B2(이상). C1은 vocab 교체 영역이라 일반 교류 사다리에서 제외.
  // (격식·비즈니스 register는 사다리가 아니라 AI 페르소나/시나리오에서 다룸)
  static const ladders = <LadderSuggestion>[
    LadderSuggestion('커피 주문하기 — "I want coffee."', [
      LadderRung('A1', 'Coffee, please.', '아주 캐주얼 · 카페 카운터'),
      LadderRung('A2', "I'd like a coffee.", '기본 정중 · 일상'),
      LadderRung('B1', 'Could I get a latte, please?', '자연스러운 정중 · 추천'),
      LadderRung('B2+', 'Could I grab a flat white when you get a sec?', '원어민처럼 유창하게'),
    ]),
    LadderSuggestion('동의하기 — "I think so too."', [
      LadderRung('A1', 'Me too.', '짧고 캐주얼'),
      LadderRung('A2', 'I think so too.', '기본'),
      LadderRung('B1', "Yeah, I'm with you on that.", '자연스러운 동의'),
      LadderRung('B2+', "Honestly, couldn't agree more.", '원어민처럼 유창하게'),
    ]),
    LadderSuggestion('제안하기 — "Let\'s meet."', [
      LadderRung('A1', "Let's meet.", '직접적'),
      LadderRung('A2', 'Do you want to meet up?', '기본 제안'),
      LadderRung('B1', 'Wanna grab a coffee sometime?', '캐주얼 · 친근'),
      LadderRung('B2+', 'We should totally catch up soon.', '원어민처럼 유창하게'),
    ]),
  ];
}
