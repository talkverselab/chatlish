"""스토어 검색어 — 로케일(=그 말을 쓰는 출시 국가)마다 그곳에서 많이 배우는 언어 순으로.
사용자 2026-12-13 "검색어를 출시 국가별로 배우고 싶은 언어의 키워드로 조금씩 바꿔서".
앞의 네 낱말(교육·AI·자격증·시험대비)은 12-11 지시 그대로. 상표(토익 등)·다른 앱 이름 금지. 언어 교환 낱말은 1.0.4 부터 넣는다(2026-12-19 사용자 "검색어에 언어교류라고 써야해"). 100자 한도. 2026-12-20: 교정·반복 낱말(회화교정·첨삭·피드백·복습·쉐도잉)을 5개 로케일에 — "대화만 하고 끝나는 앱"과 갈리는 점. 보상(포인트·할인) 낱말은 할인이 열리는 빌드부터.
el·hu·it·pl 은 주로 EU(판매 안 함) 로케일이라 그대로 둔다. 원어민 검수 없음.
  ASC_V=<버전 id> python3 keywords.py [check|apply]"""
import asc, os, sys
KW = {
 'ko': '챗리쉬,챗리시,언어교환,언어교류,펜팔,외국인친구,교육,AI,자격증,시험대비,회화교정,첨삭,피드백,복습,반복학습,쉐도잉,영어회화,영어,일본어,중국어,회화,스피킹,AI친구,챗봇',
 'ja': '言語交換,ペンパル,外国人の友達,教育,AI,資格,試験対策,添削,フィードバック,復習,反復,シャドーイング,英会話,英語,韓国語,中国語,外国語,会話練習,スピーキング,発音,チャット',
 'zh-Hant': '語言交換,筆友,外國朋友,教育,AI,證照,考試準備,批改,糾錯,回饋,複習,跟讀,英文,英語,日文,日語,韓文,韓語,西班牙文,法文,會話,口說,發音,外語,學英文,AI老師,聊天',
 'zh-Hans': '语言交换,笔友,外国朋友,语伴,教育,AI,证书,考试备考,批改,纠错,反馈,复习,跟读,英语,英文,日语,韩语,西班牙语,法语,口语,会话,发音,外语,学英语,AI老师,聊天',
 'en-US': 'language exchange,pen pal,education,AI,exam prep,correction,feedback,review,shadowing,Spanish,Korean',
 'vi': 'trao đổi ngôn ngữ,bạn nước ngoài,giáo dục,AI,luyện thi,tiếng Anh,tiếng Hàn,tiếng Nhật,tiếng Trung',
 'th': 'แลกเปลี่ยนภาษา,เพื่อนต่างชาติ,การศึกษา,AI,สอบ,ภาษาอังกฤษ,เกาหลี,ญี่ปุ่น,จีน,ฝึกพูด,สนทนา',
 'id': 'tukar bahasa,teman asing,edukasi,AI,ujian,bahasa Inggris,Korea,Jepang,Mandarin,Arab,belajar',
 'hi': 'भाषा विनिमय,विदेशी दोस्त,शिक्षा,AI,परीक्षा,अंग्रेज़ी,इंग्लिश,स्पोकन,जर्मन,फ्रेंच,जापानी,कोरियाई',
 'ar-SA': 'تبادل لغوي,أصدقاء أجانب,تعليم,AI,شهادة,اختبار,الإنجليزية,انجليزي,الفرنسية,التركية,الكورية',
 'tr': 'dil değişimi,yabancı arkadaş,eğitim,yapay zeka,sınav,İngilizce,Almanca,Fransızca,Rusça,Korece',
 'ru': 'языковой обмен,друзья иностранцы,образование,ИИ,экзамен,английский,немецкий,китайский,корейский',
 'es-MX': 'intercambio de idiomas,amigos extranjeros,educación,IA,examen,inglés,francés,portugués,coreano',
 'pt-BR': 'intercâmbio de idiomas,amigos estrangeiros,educação,IA,exame,inglês,espanhol,francês,coreano',
 'fr-FR': 'échange linguistique,correspondant,éducation,IA,examen,anglais,espagnol,allemand,japonais,coréen',
 'de-DE': 'Sprachaustausch,Tandempartner,Brieffreund,Bildung,KI,Prüfung,Englisch,Spanisch,Französisch',
}
def main():
    bad = {k: len(v) for k, v in KW.items() if len(v) > 100}
    for k, v in KW.items(): print(k, len(v))
    if bad: raise SystemExit('too long: %s' % bad)
    if (sys.argv[1:] or ['check'])[0] != 'apply': return
    V = os.environ['ASC_V']
    s, d = asc.iris('GET', f'/appStoreVersions/{V}/appStoreVersionLocalizations?limit=50')
    for x in d['data']:
        loc = x['attributes']['locale']
        if loc not in KW: continue
        s, r = asc.iris('PATCH', f"/appStoreVersionLocalizations/{x['id']}", {'data': {'type': 'appStoreVersionLocalizations', 'id': x['id'], 'attributes': {'keywords': KW[loc]}}})
        print(loc, s, '' if s < 300 else str(r)[:200])
if __name__ == '__main__': main()
