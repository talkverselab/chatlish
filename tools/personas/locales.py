# 코드: (앱 언어코드, 깃발코드, 영어 언어 이름, 영어 나라 이름, 한국어 나라 이름, 한국어 언어 이름)
LOCALES = {
 # 동아시아·동남아 — kr·jp·cn·tw 는 기존 16명(build_personas.py DATA)에 반대 성별 16명을 더한다
 "kr": ("ko", "ko", "Korean", "South Korea", "한국", "한국어"), "jp": ("ja", "ja", "Japanese", "Japan", "일본", "일본어"),
 "cn": ("zh", "zh", "Chinese (Simplified)", "China", "중국", "중국어(간체)"), "tw": ("tw", "tw", "Chinese (Traditional)", "Taiwan", "대만", "중국어(번체)"),
 "vi": ("vi", "vi", "Vietnamese", "Vietnam", "베트남", "베트남어"), "id": ("id", "id", "Indonesian", "Indonesia", "인도네시아", "인도네시아어"),
 "th": ("th", "th", "Thai", "Thailand", "태국", "태국어"), "fil": ("fil", "ph", "Filipino", "the Philippines", "필리핀", "필리핀어"),
 # 남아시아
 "hi": ("hi", "in", "Hindi", "India", "인도", "힌디어"), "bn": ("bn", "bd", "Bengali", "Bangladesh", "방글라데시", "벵골어"),
 "gu": ("gu", "in", "Gujarati", "India", "인도", "구자라트어"), "kn": ("kn", "in", "Kannada", "India", "인도", "칸나다어"),
 "ml": ("ml", "in", "Malayalam", "India", "인도", "말라얄람어"), "mr": ("mr", "in", "Marathi", "India", "인도", "마라티어"),
 "pa": ("pa", "in", "Punjabi (Gurmukhi)", "India", "인도", "펀자브어"), "ta": ("ta", "in", "Tamil", "India", "인도", "타밀어"),
 "te": ("te", "in", "Telugu", "India", "인도", "텔루구어"), "ur": ("ur", "pk", "Urdu", "Pakistan", "파키스탄", "우르두어"),
 # 중동·아프리카
 "ar-eg": ("ar-eg", "eg", "Arabic (Egyptian)", "Egypt", "이집트", "아랍어(이집트)"), "ar-sa": ("ar-sa", "sa", "Arabic (Saudi)", "Saudi Arabia", "사우디아라비아", "아랍어(사우디)"),
 "fa": ("fa", "ir", "Persian", "Iran", "이란", "페르시아어"), "he": ("he", "il", "Hebrew", "Israel", "이스라엘", "히브리어"),
 "tr": ("tr", "tr", "Turkish", "Türkiye", "튀르키예", "튀르키예어"), "sw-ke": ("sw-ke", "ke", "Swahili (Kenya)", "Kenya", "케냐", "스와힐리어(케냐)"),
 "sw-tz": ("sw-tz", "tz", "Swahili (Tanzania)", "Tanzania", "탄자니아", "스와힐리어(탄자니아)"), "zu": ("zu", "za", "Zulu", "South Africa", "남아프리카공화국", "줄루어"),
 # 서유럽
 "de": ("de", "de", "German", "Germany", "독일", "독일어"), "fr-fr": ("fr-fr", "fr", "French (France)", "France", "프랑스", "프랑스어(프랑스)"),
 "fr-ca": ("fr-ca", "ca", "French (Canada)", "Canada (Québec)", "캐나다", "프랑스어(캐나다)"), "es-mx": ("es-mx", "mx", "Spanish (Mexico)", "Mexico", "멕시코", "스페인어(멕시코)"),
 "it": ("it", "it", "Italian", "Italy", "이탈리아", "이탈리아어"), "pt-br": ("pt-br", "br", "Portuguese (Brazil)", "Brazil", "브라질", "포르투갈어(브라질)"),
 "pt-pt": ("pt-pt", "pt", "Portuguese (Portugal)", "Portugal", "포르투갈", "포르투갈어(포르투갈)"), "nl": ("nl", "nl", "Dutch", "the Netherlands", "네덜란드", "네덜란드어"),
 "ca": ("ca-es", "es-ct", "Catalan", "Spain (Catalonia)", "스페인", "카탈루냐어"),
 # 북유럽·발트
 "da": ("da", "dk", "Danish", "Denmark", "덴마크", "덴마크어"), "sv": ("sv", "se", "Swedish", "Sweden", "스웨덴", "스웨덴어"),
 "no": ("no", "no", "Norwegian (Bokmål)", "Norway", "노르웨이", "노르웨이어"), "fi": ("fi", "fi", "Finnish", "Finland", "핀란드", "핀란드어"),
 "is": ("is", "is", "Icelandic", "Iceland", "아이슬란드", "아이슬란드어"), "et": ("et", "ee", "Estonian", "Estonia", "에스토니아", "에스토니아어"),
 "lv": ("lv", "lv", "Latvian", "Latvia", "라트비아", "라트비아어"), "lt": ("lt", "lt", "Lithuanian", "Lithuania", "리투아니아", "리투아니아어"),
 # 동유럽
 "ru": ("ru", "ru", "Russian", "Russia", "러시아", "러시아어"), "uk": ("uk", "ua", "Ukrainian", "Ukraine", "우크라이나", "우크라이나어"),
 "pl": ("pl", "pl", "Polish", "Poland", "폴란드", "폴란드어"), "cs": ("cs", "cz", "Czech", "Czechia", "체코", "체코어"),
 "sk": ("sk", "sk", "Slovak", "Slovakia", "슬로바키아", "슬로바키아어"), "sl": ("sl", "si", "Slovenian", "Slovenia", "슬로베니아", "슬로베니아어"),
 "hr": ("hr", "hr", "Croatian", "Croatia", "크로아티아", "크로아티아어"), "sr": ("sr", "rs", "Serbian (Cyrillic)", "Serbia", "세르비아", "세르비아어"),
 "bg": ("bg", "bg", "Bulgarian", "Bulgaria", "불가리아", "불가리아어"), "ro": ("ro", "ro", "Romanian", "Romania", "루마니아", "루마니아어"),
 "hu": ("hu", "hu", "Hungarian", "Hungary", "헝가리", "헝가리어"), "el": ("el", "gr", "Greek", "Greece", "그리스", "그리스어"),
}
EXISTING = ("kr", "jp", "cn", "tw")  # 반대 성별 16줄만 쓰는 파일
