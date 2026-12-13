"""스토어 검색어 — 로케일(=그 말을 쓰는 출시 국가)마다 그곳에서 많이 배우는 언어 순으로.
사용자 2026-12-13 "검색어를 출시 국가별로 배우고 싶은 언어의 키워드로 조금씩 바꿔서".
앞의 네 낱말(교육·AI·자격증·시험대비)은 12-11 지시 그대로. 상표(토익 등)·꺼진 기능(언어교류) 금지. 100자 한도.
el·hu·it·pl 은 주로 EU(판매 안 함) 로케일이라 그대로 둔다. 원어민 검수 없음.
  ASC_V=<버전 id> python3 keywords.py [check|apply]"""
import asc, os, sys
KW = {
 'ko': '챗리쉬,챗리시,교육,AI,자격증,시험대비,영어회화,영어,일본어,중국어,스페인어,프랑스어,독일어,베트남어,회화,스피킹,말하기,외국어,공부,AI친구,챗봇,이탈리아어,태국어',
 'ja': '教育,AI,資格,試験対策,英会話,英語,韓国語,中国語,フランス語,スペイン語,ドイツ語,イタリア語,タイ語,ベトナム語,外国語,会話練習,スピーキング,発音,勉強,チャット,インドネシア語',
 'zh-Hant': '教育,AI,證照,考試準備,英文,英語,日文,日語,韓文,韓語,西班牙文,法文,德文,泰文,越南文,會話,口說,發音,外語,學英文,AI老師,翻譯,聊天,印尼文,義大利文,俄文',
 'zh-Hans': '教育,AI,证书,考试备考,英语,英文,日语,韩语,西班牙语,法语,德语,泰语,马来语,越南语,口语,会话,发音,外语,学英语,AI老师,翻译,聊天,印尼语,意大利语,俄语,阿拉伯语',
 'en-US': 'education,AI,certification,exam prep,Spanish,French,Japanese,Korean,German,Italian,Chinese,speak',
 'vi': 'giáo dục,AI,chứng chỉ,luyện thi,tiếng Anh,tiếng Hàn,tiếng Nhật,tiếng Trung,giao tiếp,luyện nói,học',
 'th': 'การศึกษา,AI,ใบรับรอง,สอบ,ภาษาอังกฤษ,เกาหลี,ญี่ปุ่น,จีน,ฝรั่งเศส,เยอรมัน,ฝึกพูด,สนทนา,เรียนภาษา',
 'id': 'edukasi,AI,sertifikasi,ujian,bahasa Inggris,Korea,Jepang,Mandarin,Arab,Jerman,belajar,percakapan',
 'hi': 'शिक्षा,AI,प्रमाणपत्र,परीक्षा,अंग्रेज़ी,इंग्लिश,स्पोकन,जर्मन,फ्रेंच,जापानी,कोरियाई,स्पेनिश,बोलना',
 'ar-SA': 'تعليم,AI,شهادة,تحضير اختبار,الإنجليزية,انجليزي,الفرنسية,التركية,الكورية,الألمانية,الإسبانية,تعلم',
 'tr': 'eğitim,yapay zeka,sertifika,sınav,İngilizce,Almanca,Fransızca,İspanyolca,Rusça,Korece,Arapça,konuşma',
 'ru': 'образование,ИИ,сертификат,экзамен,английский,немецкий,китайский,турецкий,корейский,испанский,речь',
 'es-MX': 'educación,IA,certificación,examen,inglés,francés,portugués,italiano,alemán,japonés,coreano,conversar',
 'pt-BR': 'educação,IA,certificação,exame,inglês,espanhol,francês,italiano,alemão,japonês,coreano,conversar',
 'fr-FR': 'éducation,IA,certification,examen,anglais,espagnol,allemand,italien,arabe,japonais,coréen,oral',
 'de-DE': 'Bildung,KI,Zertifikat,Prüfung,Englisch,Spanisch,Französisch,Italienisch,Japanisch,Koreanisch,reden',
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
