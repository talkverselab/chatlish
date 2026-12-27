import 'exchange_strings.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart';

import '../../data/persona_tags.dart';
import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/account_service.dart';
import '../../services/people_service.dart';
import '../../services/photo_verify_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../verify/photo_verify_screen.dart';
import 'person_widgets.dart';

/// 나라 목록 — 이름은 화면 언어로(tr 는 실행할 때 정해지므로 const 가 아니라 getter).
List<(String, String)> get countries => [
      ('KR', tr('대한민국', 'South Korea', ja: '韓国', zh: '韩国', tw: '韓國')),
      ('US', tr('미국', 'United States', ja: 'アメリカ', zh: '美国', tw: '美國')),
      ('JP', tr('일본', 'Japan', ja: '日本', zh: '日本', tw: '日本')),
      ('CN', tr('중국', 'China', ja: '中国', zh: '中国', tw: '中國')),
      ('TW', tr('대만', 'Taiwan', ja: '台湾', zh: '台湾', tw: '台灣')),
      ('HK', tr('홍콩', 'Hong Kong', ja: '香港', zh: '香港', tw: '香港')),
      ('VN', tr('베트남', 'Vietnam', ja: 'ベトナム', zh: '越南', tw: '越南')),
      ('TH', tr('태국', 'Thailand', ja: 'タイ', zh: '泰国', tw: '泰國')),
      ('ID', tr('인도네시아', 'Indonesia', ja: 'インドネシア', zh: '印度尼西亚', tw: '印尼')),
      ('PH', tr('필리핀', 'Philippines', ja: 'フィリピン', zh: '菲律宾', tw: '菲律賓')),
      ('MY', tr('말레이시아', 'Malaysia', ja: 'マレーシア', zh: '马来西亚', tw: '馬來西亞')),
      ('SG', tr('싱가포르', 'Singapore', ja: 'シンガポール', zh: '新加坡', tw: '新加坡')),
      ('IN', tr('인도', 'India', ja: 'インド', zh: '印度', tw: '印度')),
      ('GB', tr('영국', 'United Kingdom', ja: 'イギリス', zh: '英国', tw: '英國')),
      ('CA', tr('캐나다', 'Canada', ja: 'カナダ', zh: '加拿大', tw: '加拿大')),
      ('AU', tr('호주', 'Australia', ja: 'オーストラリア', zh: '澳大利亚', tw: '澳洲')),
      ('NZ', tr('뉴질랜드', 'New Zealand', ja: 'ニュージーランド', zh: '新西兰', tw: '紐西蘭')),
      ('DE', tr('독일', 'Germany', ja: 'ドイツ', zh: '德国', tw: '德國')),
      ('FR', tr('프랑스', 'France', ja: 'フランス', zh: '法国', tw: '法國')),
      ('ES', tr('스페인', 'Spain', ja: 'スペイン', zh: '西班牙', tw: '西班牙')),
      ('IT', tr('이탈리아', 'Italy', ja: 'イタリア', zh: '意大利', tw: '義大利')),
      ('NL', tr('네덜란드', 'Netherlands', ja: 'オランダ', zh: '荷兰', tw: '荷蘭')),
      ('SE', tr('스웨덴', 'Sweden', ja: 'スウェーデン', zh: '瑞典', tw: '瑞典')),
      ('PL', tr('폴란드', 'Poland', ja: 'ポーランド', zh: '波兰', tw: '波蘭')),
      ('RU', tr('러시아', 'Russia', ja: 'ロシア', zh: '俄罗斯', tw: '俄羅斯')),
      ('UA', tr('우크라이나', 'Ukraine', ja: 'ウクライナ', zh: '乌克兰', tw: '烏克蘭')),
      ('TR', tr('튀르키예', 'Türkiye', ja: 'トルコ', zh: '土耳其', tw: '土耳其')),
      ('SA', tr('사우디아라비아', 'Saudi Arabia', ja: 'サウジアラビア', zh: '沙特阿拉伯', tw: '沙烏地阿拉伯')),
      ('AE', tr('아랍에미리트', 'United Arab Emirates', ja: 'アラブ首長国連邦', zh: '阿联酋', tw: '阿聯')),
      ('EG', tr('이집트', 'Egypt', ja: 'エジプト', zh: '埃及', tw: '埃及')),
      ('BR', tr('브라질', 'Brazil', ja: 'ブラジル', zh: '巴西', tw: '巴西')),
      ('MX', tr('멕시코', 'Mexico', ja: 'メキシコ', zh: '墨西哥', tw: '墨西哥')),
      ('AR', tr('아르헨티나', 'Argentina', ja: 'アルゼンチン', zh: '阿根廷', tw: '阿根廷')),
      ('CO', tr('콜롬비아', 'Colombia', ja: 'コロンビア', zh: '哥伦比亚', tw: '哥倫比亞')),
      ('MN', tr('몽골', 'Mongolia', ja: 'モンゴル', zh: '蒙古', tw: '蒙古')),
      ('KZ', tr('카자흐스탄', 'Kazakhstan', ja: 'カザフスタン', zh: '哈萨克斯坦', tw: '哈薩克')),
      ('UZ', tr('우즈베키스탄', 'Uzbekistan', ja: 'ウズベキスタン', zh: '乌兹别克斯坦', tw: '烏茲別克')),
      ('ZA', tr('남아프리카공화국', 'South Africa', ja: '南アフリカ', zh: '南非', tw: '南非')),
      ('KE', tr('케냐', 'Kenya', ja: 'ケニア', zh: '肯尼亚', tw: '肯亞')),
      ('NG', tr('나이지리아', 'Nigeria', ja: 'ナイジェリア', zh: '尼日利亚', tw: '奈及利亞')),
    ];

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String countryName(String code) => countries.firstWhere((c) => c.$1 == code, orElse: () => (code, code)).$2;

Future<String?> pickLanguage(BuildContext context, {String? title}) => showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ),
          for (final l in Language.all)
            ListTile(
              dense: true,
              leading: LangFlag(lang: l.code, size: 22, ring: false),
              title: Text(l.native),
              subtitle: Text(l.name),
              onTap: () => Navigator.pop(ctx, l.code),
            ),
        ],
      ),
    );

/// 언어 친구 프로필 만들기·고치기. 처음 만들 때는 생년월과 이용 규칙 동의를 받는다.
/// 본인확인(휴대전화)이 붙기 전이라 생년월은 자기 신고이고, 한 번 정하면 바꿀 수 없다.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final _name = TextEditingController(text: people.me?.name ?? (appState.displayName == 'John' ? '' : appState.displayName));
  late final _bio = TextEditingController(text: people.me?.bio ?? '');
  late final _city = TextEditingController(text: people.me?.city ?? '');
  // 관심사: 태그 키(버튼으로 고름) + 예전에 글로 적은 것(그대로 둠). 합쳐 8개까지.
  late final List<String> _tags = [...(people.me?.interests ?? const <String>[])];
  // 배우는 언어: 첫 번째가 주 언어, 5개까지(2026-12-19).
  late final List<String> _learnMore = [...(people.me?.learningMore ?? (people.me == null ? appState.targetLangs.where((c) => c != appState.targetLang && c != appState.nativeLang).take(4) : const <String>[]))];
  late String _native = people.me?.native ?? appState.nativeLang;
  late String _learning = people.me?.learning ?? appState.targetLang;
  late String _level = people.me?.level.isNotEmpty == true ? people.me!.level : appState.level;
  late String _country = people.me?.country ?? '';
  late int _avatar = people.me?.avatar ?? 0;
  late bool _showMap = people.me?.showMap ?? true;
  int? _year, _month;
  bool _agreed = false, _busy = false;
  late String _sex = people.me?.sex ?? (people.me == null ? appState.mySex : '');
  String? _newPhoto; // 프로필을 만들기 전에 고른 대표 사진(만든 직후 올린다)
  Map<String, List<String>> _cities = const {};
  final _cityFocus = FocusNode();
  final _picker = ImagePicker();

  bool get _isNew => people.me == null;
  bool get _minor {
    if (!_isNew) return people.me!.minor;
    if (_year == null || _month == null) return false;
    final now = DateTime.now();
    var age = now.year - _year!;
    if (now.month <= _month!) age -= 1;
    return age < 18;
  }

  @override
  void initState() {
    super.initState();
    _loadCities();
    people.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    people.removeListener(_changed);
    _name.dispose();
    _bio.dispose();
    _city.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  /// 도시 이름 목록(나라 코드 → "English|현지 이름", 인구순). 출처 GeoNames(CC BY 4.0), 인구 10만 이상.
  Future<void> _loadCities() async {
    try {
      final m = jsonDecode(await rootBundle.loadString('assets/data/cities.json')) as Map<String, dynamic>;
      if (mounted) setState(() => _cities = {for (final e in m.entries) e.key: (e.value as List).cast<String>()});
    } catch (_) {}
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) return toast(context, tr('이름을 두 글자 이상 적어 주세요', 'Enter a name with at least 2 characters', ja: '名前は2文字以上で入力してください', zh: '名字请至少输入 2 个字符', tw: '名字請至少輸入 2 個字元'));
    if (_isNew && (_year == null || _month == null)) return toast(context, tr('태어난 해와 달을 골라 주세요', 'Choose your birth year and month', ja: '生まれた年と月を選んでください', zh: '请选择出生年月', tw: '請選擇出生年月'));
    if (_country.isEmpty) return toast(context, tr('나라를 골라 주세요', 'Choose your country', ja: '国・地域を選んでください', zh: '请选择国家/地区', tw: '請選擇國家/地區'));
    if (_isNew && !_agreed) return toast(context, tr('이용 규칙에 동의해 주세요', 'Please agree to the rules', ja: '利用ルールに同意してください', zh: '请同意使用规则', tw: '請同意使用規則'));
    setState(() => _busy = true);
    final wasNew = _isNew;
    try {
      await people.saveProfile(
        name: name,
        birthYm: _isNew ? _year! * 100 + _month! : null,
        native: _native,
        learning: _learning,
        level: _level,
        bio: _bio.text.trim(),
        interests: _tags.take(8).toList(),
        learningMore: _learnMore.where((c) => c != _learning && c != _native).toList(),
        sex: _sex,
        fluent: people.me?.fluent ?? const [],
        country: _country,
        city: _city.text.trim(),
        avatar: _avatar,
        showMap: _showMap,
        agreed: _agreed,
      );
      if (wasNew && _newPhoto != null) {
        try {
          await people.setMainPhoto(_newPhoto!);
        } on PeopleError catch (e) {
          if (mounted) toast(context, e.message);
        } catch (_) {}
      }
      if (!mounted) return;
      if (wasNew && people.pendingPhotos > 0) toast(context, _pendingNote);
      toast(context, wasNew
              ? tr('프로필을 만들었어요', 'Profile created', ja: 'プロフィールを作成しました', zh: '已创建个人资料', tw: '已建立個人檔案')
              : tr('저장했어요', 'Saved', ja: '保存しました', zh: '已保存', tw: '已儲存'));
      if (!wasNew) Navigator.pop(context);
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
      if (e.limit == 'age') await account.refresh(); // 만 18세 미만 → 서버가 메뉴를 숨긴다
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 자동 검사가 판단하지 못한 사진은 운영자가 볼 때까지 남에게 안 보인다(2026-12-18 노출 검사).
  String get _pendingNote => tr('사진을 확인하고 있어요 — 확인이 끝나면 다른 사람에게 보여요', 'We’re reviewing your photo — others will see it once it’s approved',
      ja: '写真を確認しています — 確認が終わると他の人に表示されます', zh: '正在审核你的照片，通过后其他人才能看到', tw: '正在審核你的照片，通過後其他人才能看到',
      x: {'ar': 'نراجع صورتك — ستظهر للآخرين بعد الموافقة', 'de': 'Dein Foto wird geprüft – danach ist es für andere sichtbar', 'el': 'Ελέγχουμε τη φωτογραφία σου — θα εμφανιστεί στους άλλους μετά την έγκριση', 'es': 'Estamos revisando tu foto; los demás la verán cuando se apruebe', 'fa': 'عکس شما در حال بررسی است — پس از تأیید به دیگران نشان داده می‌شود', 'fil': 'Sinusuri namin ang larawan mo — makikita ito ng iba kapag naaprubahan', 'fr': 'Nous vérifions ta photo — elle sera visible une fois approuvée', 'hi': 'हम आपकी फ़ोटो की जाँच कर रहे हैं — मंज़ूरी के बाद यह दूसरों को दिखेगी', 'hu': 'Ellenőrizzük a fotódat — jóváhagyás után látják mások', 'id': 'Fotomu sedang kami periksa — akan terlihat orang lain setelah disetujui', 'it': 'Stiamo controllando la tua foto: sarà visibile agli altri dopo l’approvazione', 'kk': 'Суретіңізді тексеріп жатырмыз — мақұлданған соң басқаларға көрінеді', 'km': 'យើងកំពុងពិនិត្យរូបថតរបស់អ្នក — អ្នកដទៃនឹងឃើញបន្ទាប់ពីអនុម័ត', 'lo': 'ພວກເຮົາກຳລັງກວດຮູບຂອງທ່ານ — ຄົນອື່ນຈະເຫັນຫຼັງຈາກອະນຸມັດ', 'mn': 'Таны зургийг шалгаж байна — зөвшөөрсний дараа бусдад харагдана', 'ms': 'Kami sedang menyemak foto anda — ia akan kelihatan kepada orang lain selepas diluluskan', 'my': 'သင့်ဓာတ်ပုံကို စစ်ဆေးနေပါသည် — အတည်ပြုပြီးမှ အခြားသူများ မြင်ရပါမည်', 'nl': 'We controleren je foto — daarna is hij zichtbaar voor anderen', 'pl': 'Sprawdzamy Twoje zdjęcie — inni zobaczą je po zatwierdzeniu', 'pt': 'Estamos analisando sua foto — ela aparecerá para os outros após a aprovação', 'ru': 'Мы проверяем ваше фото — другие увидят его после одобрения', 'th': 'เรากำลังตรวจรูปของคุณ — คนอื่นจะเห็นหลังได้รับอนุมัติ', 'tr': 'Fotoğrafın inceleniyor — onaylandıktan sonra başkaları görebilir', 'uz': 'Rasmingiz tekshirilmoqda — tasdiqlangach boshqalarga ko‘rinadi', 'vi': 'Chúng tôi đang kiểm tra ảnh của bạn — người khác sẽ thấy sau khi được duyệt'});

  Future<void> _addPhoto(int ord) async {
    try {
      final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      if (x == null) return;
      if (_isNew) return setState(() => _newPhoto = x.path);
      setState(() => _busy = true);
      if (ord == 0) {
        await people.setMainPhoto(x.path); // 대표 사진을 바꾸면 사진인증이 풀린다
      } else {
        await people.putPhoto(ord, x.path);
      }
      if (mounted && people.pendingPhotos > 0) toast(context, _pendingNote);
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, tr('사진을 불러오지 못했어요', "Couldn't load the photo", ja: '写真を読み込めませんでした', zh: '无法加载照片', tw: '無法載入照片'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleLocation(bool on) async {
    setState(() => _busy = true);
    try {
      if (on) {
        final r = await people.updateLocation();
        if (!mounted) return;
        if (r != 'ok') {
          toast(context, switch (r) {
            'denied' => tr('위치 권한이 꺼져 있어요 — 설정에서 허용해 주세요', 'Location permission is off — allow it in Settings',
                ja: '位置情報の許可がオフです — 設定で許可してください', zh: '位置权限已关闭 — 请在设置中允许', tw: '位置權限已關閉 — 請在設定中允許'),
            'off' => tr('폰의 위치 기능이 꺼져 있어요', "Your phone's location services are off",
                ja: '端末の位置情報がオフになっています', zh: '手机的定位功能已关闭', tw: '手機的定位功能已關閉'),
            _ => tr('위치를 읽지 못했어요', "Couldn't get your location", ja: '位置情報を取得できませんでした', zh: '无法获取位置', tw: '無法取得位置'),
          });
        }
      } else {
        await people.clearLocation();
      }
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = people.me;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(
            _isNew
                ? tr('언어 친구 프로필 만들기', 'Create your language partner profile', ja: '言語パートナーのプロフィール作成', zh: '创建语伴资料', tw: '建立語言夥伴個人檔案')
                : tr('내 프로필', 'My profile', ja: 'マイプロフィール', zh: '我的资料', tw: '我的個人檔案'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 32 + MediaQuery.of(context).viewPadding.bottom),
          children: [
            if (_isNew) ...[
              Text(
                  tr('사람과 언어를 교환하려면 프로필이 필요해요. AI 친구·코치는 프로필 없이 그대로 쓸 수 있습니다.',
                      'You need a profile to exchange languages with people. AI friends and coaches work without one.',
                      ja: '人と言語交換をするにはプロフィールが必要です。AIフレンド・コーチはプロフィールなしでそのまま使えます。',
                      zh: '与真人进行语言交换需要个人资料。AI 朋友和教练无需资料即可照常使用。',
                      tw: '與真人進行語言交換需要個人檔案。AI 朋友和教練不需要檔案即可照常使用。'),
                  style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkSoft)),
              const SizedBox(height: 16),
            ],
            if (me != null && !me.minor) ..._photos(me),
            if (_isNew) ...[
              _label(tr('프로필 사진(선택)', 'Profile photo (optional)', ja: 'プロフィール写真（任意）', zh: '头像照片（可选）', tw: '大頭照（選填）')),
              Align(
                alignment: Alignment.centerLeft,
                child: Tappable(
                  onTap: () => _addPhoto(0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 104,
                      height: 104,
                      child: _newPhoto != null
                          ? Image.file(File(_newPhoto!), fit: BoxFit.cover)
                          : Container(color: AppColors.surfaceAlt, child: const Icon(Icons.add_a_photo_outlined, color: AppColors.inkSoft)),
                    ),
                  ),
                ),
              ),
            ],
            _label(tr('이름(남에게 보이는 이름)', 'Name (shown to others)', ja: '名前（他の人に表示されます）', zh: '名字（对他人显示）', tw: '名字（對他人顯示）')),
            _field(_name, tr('예: 민수', 'e.g. Alex', ja: '例: ゆうき', zh: '例如：小明', tw: '例如：小明'), max: 24),
            if (_isNew) ...[
              _label(tr('태어난 해와 달', 'Birth year and month', ja: '生まれた年と月', zh: '出生年月', tw: '出生年月')),
              Row(children: [
                Expanded(
                  child: _drop<int>(
                      _year,
                      tr('해', 'Year', ja: '年', zh: '年', tw: '年'),
                      [for (var y = DateTime.now().year - 13; y >= 1930; y--) (y, tr('$y년', '$y', ja: '$y年', zh: '$y年', tw: '$y年', /*L10N*/ x: {'ar': '$y', 'de': '$y', 'el': '$y', 'es': '$y', 'fa': '$y', 'fil': '$y', 'fr': '$y', 'hi': '$y', 'hu': '$y', 'id': '$y', 'it': '$y', 'kk': '$y', 'km': '$y', 'lo': '$y', 'mn': '$y он', 'ms': '$y', 'my': '$y', 'nl': '$y', 'pl': '$y', 'pt': '$y', 'ru': '$y', 'th': '$y', 'tr': '$y', 'uz': '$y', 'vi': '$y'} /*END*/))],
                      (v) => setState(() => _year = v)),
                ),
                const SizedBox(width: 10),
                Expanded(child: _drop<int>(
                        _month,
                        tr('달', 'Month', ja: '月', zh: '月', tw: '月'),
                        [for (var m = 1; m <= 12; m++) (m, tr('$m월', _monthsEn[m - 1], ja: '$m月', zh: '$m月', tw: '$m月'))],
                        (v) => setState(() => _month = v))),
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                    tr('언어 교환은 만 18세부터 쓸 수 있어요. 한 번 정하면 바꿀 수 없고, 남에게는 나이만 보입니다.',
                        "Language exchange is for ages 18 and up. This can't be changed once set, and others only see your age.",
                        ja: '言語交換は18歳以上の方のみご利用いただけます。一度設定すると変更できず、他の人には年齢だけが表示されます。',
                        zh: '语言交换仅限年满18岁的用户使用。一旦设定便无法更改，他人只能看到你的年龄。',
                        tw: '語言交換僅限年滿18歲的使用者使用。一旦設定便無法更改，他人只會看到你的年齡。'),
                    style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkFaint)),
              ),
            ],
            if (_minor)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.indigoSoft, borderRadius: BorderRadius.circular(12)),
                child: Text(
                    tr('언어 교환은 만 18세부터 쓸 수 있어요. 18세 미만은 AI 친구·코치와의 학습을 이용해 주세요.',
                        'Language exchange is for ages 18 and up. If you are under 18, please learn with AI friends and coaches.',
                        ja: '言語交換は18歳以上の方のみご利用いただけます。18歳未満の方はAIフレンド・コーチとの学習をご利用ください。',
                        zh: '语言交换仅限年满18岁的用户使用。未满18岁的用户请使用 AI 朋友和教练进行学习。',
                        tw: '語言交換僅限年滿18歲的使用者使用。未滿18歲的使用者請使用 AI 朋友和教練進行學習。'),
                    style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.indigo)),
              ),
            _label(tr('모국어 → 배우는 언어', 'Native language → learning', ja: '母語 → 学習中の言語', zh: '母语 → 学习的语言', tw: '母語 → 學習的語言')),
            Row(children: [
              Expanded(child: _langButton(_native, () async {
                final c = await pickLanguage(context, title: tr('모국어', 'Native language', ja: '母語', zh: '母语', tw: '母語'));
                if (c != null) setState(() => _native = c);
              })),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.inkFaint)),
              Expanded(child: _langButton(_learning, () async {
                final c = await pickLanguage(context, title: tr('배우는 언어', 'Language you are learning', ja: '学習中の言語', zh: '学习的语言', tw: '學習的語言'));
                if (c != null) setState(() => _learning = c);
              })),
            ]),
            _label(tr('더 배우는 언어(선택, 모두 5개까지)', 'More languages you are learning (optional, up to 5 in all)',
                ja: 'ほかに学んでいる言語（任意・合計5つまで）', zh: '还在学的语言（可选，合计最多 5 种）', tw: '還在學的語言（選填，合計最多 5 種）')),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final c in _learnMore)
                InputChip(
                  avatar: LangFlag(lang: c, size: 18, ring: false),
                  label: Text(Language.byCode(c).native),
                  onDeleted: () => setState(() => _learnMore.remove(c)),
                ),
              if (_learnMore.length < 4)
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr('언어 추가', 'Add a language', ja: '言語を追加', zh: '添加语言', tw: '新增語言')),
                  onPressed: () async {
                    final c = await pickLanguage(context, title: tr('배우는 언어', 'Language you are learning', ja: '学習中の言語', zh: '学习的语言', tw: '學習的語言'));
                    if (c != null && c != _learning && c != _native && !_learnMore.contains(c)) setState(() => _learnMore.add(c));
                  },
                ),
            ]),
            _label(tr('배우는 언어 수준', 'Level in the language you are learning', ja: '学習中の言語のレベル', zh: '学习语言的水平', tw: '學習語言的程度')),
            Wrap(spacing: 8, children: [
              for (final lv in const ['A1', 'A2', 'B1', 'B2', 'C1'])
                PillChip(label: lv, selected: _level == lv, dense: true, accent: AppColors.teal, onTap: () => setState(() => _level = lv)),
            ]),
            _label(fs('sex_q')),
            Wrap(spacing: 8, children: [
              for (final (k, l) in [('F', fs('female')), ('M', fs('male')), ('', fs('no_say'))])
                PillChip(label: l, selected: _sex == k, dense: true, accent: AppColors.teal, onTap: () => setState(() => _sex = k)),
            ]),
            _label(tr('나라', 'Country', ja: '国・地域', zh: '国家/地区', tw: '國家/地區')),
            _drop<String>(_country.isEmpty ? null : _country, tr('나라 고르기', 'Choose a country', ja: '国・地域を選ぶ', zh: '选择国家/地区', tw: '選擇國家/地區'), [for (final c in countries) (c.$1, c.$2)],
                (v) => setState(() => _country = v ?? '')),
            if (!_minor) ...[
              _label(tr('도시(선택)', 'City (optional)', ja: '都市（任意）', zh: '城市（选填）', tw: '城市（選填）')),
              RawAutocomplete<String>(
                textEditingController: _city,
                focusNode: _cityFocus,
                optionsBuilder: (v) {
                  final q = v.text.trim().toLowerCase();
                  if (q.isEmpty) return const Iterable<String>.empty();
                  bool hit(String c) => c.toLowerCase().split('|').any((n) => n.startsWith(q)) || (q.length >= 3 && c.toLowerCase().contains(q));
                  final out = <String>[...(_cities[_country] ?? const <String>[]).where(hit).take(8)];
                  if (out.length < 8 && q.length >= 2) {
                    for (final e in _cities.entries) {
                      if (e.key == _country) continue;
                      out.addAll(e.value.where(hit).take(2));
                      if (out.length >= 8) break;
                    }
                  }
                  return out.take(8);
                },
                displayStringForOption: (o) => o.split('|').first,
                fieldViewBuilder: (ctx, c, f, _) => TextField(
                  controller: c,
                  focusNode: f,
                  maxLength: 40,
                  decoration: InputDecoration(
                    hintText: tr('도시 이름을 적으세요 (예: Seoul)', 'Type your city (e.g. Seoul)', ja: '都市名を入力（例: Seoul）', zh: '输入城市名（例如：Seoul）', tw: '輸入城市名（例如：Seoul）'),
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surface,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.line)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.line)),
                  ),
                ),
                optionsViewBuilder: (ctx, onPick, opts) => Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 240, maxWidth: MediaQuery.of(ctx).size.width - 40),
                      child: ListView(padding: EdgeInsets.zero, shrinkWrap: true, children: [
                        for (final o in opts) ListTile(dense: true, title: Text(o.replaceFirst('|', ' · ')), onTap: () => onPick(o)),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
            _label(tr('소개', 'About me', ja: '自己紹介', zh: '自我介绍', tw: '自我介紹')),
            _field(
                _bio,
                tr('어떤 언어 친구를 찾는지, 무엇을 이야기하고 싶은지', 'What kind of language partner you want and what you would like to talk about',
                    ja: 'どんな言語パートナーを探しているか、何を話したいか', zh: '想找什么样的语伴，想聊些什么', tw: '想找什麼樣的語言夥伴，想聊些什麼'),
                max: 300,
                lines: 3),
            if (!_isNew) ...[
              _label(EX.talkLabel),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in const ['text', 'voice', 'fix'])
                  PillChip(
                      key: ValueKey('talk_$k'),
                      label: EX.talkName(k),
                      selected: (people.me?.talk ?? const []).contains(k),
                      dense: true,
                      accent: AppColors.teal,
                      onTap: () async {
                        final next = [...?people.me?.talk];
                        next.contains(k) ? next.remove(k) : next.add(k);
                        try {
                          await people.setTalk(next);
                        } on PeopleError catch (e) {
                          if (context.mounted) toast(context, e.message);
                        }
                        if (mounted) setState(() {});
                      }),
              ]),
            ],
            _label(tr('관심사(8개까지 고르기)', 'Interests (choose up to 8)', ja: '興味・関心（8個まで選択）', zh: '兴趣（最多选 8 个）', tw: '興趣（最多選 8 個）')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in [...PersonaTags.labels.keys, ..._tags.where((t) => !PersonaTags.labels.containsKey(t))])
                PillChip(
                    label: PersonaTags.label(k),
                    selected: _tags.contains(k),
                    dense: true,
                    accent: AppColors.teal,
                    onTap: () => setState(() {
                          if (_tags.contains(k)) {
                            _tags.remove(k);
                          } else if (_tags.length < 8) {
                            _tags.add(k);
                          } else {
                            toast(context, tr('8개까지 고를 수 있어요', 'You can choose up to 8', ja: '8個まで選べます', zh: '最多可选 8 个', tw: '最多可選 8 個'));
                          }
                        })),
            ]),
            _label(_minor
                ? tr('아바타', 'Avatar', ja: 'アバター', zh: '头像', tw: '頭像')
                : tr('아바타(사진이 없을 때)', 'Avatar (used when you have no photo)', ja: 'アバター（写真がないとき）', zh: '头像（没有照片时使用）', tw: '頭像（沒有照片時使用）')),
            SizedBox(
              height: 56,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < avatarIcons.length; i++)
                  Tappable(
                    onTap: () => setState(() => _avatar = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, border: Border.all(color: _avatar == i ? AppColors.ink : Colors.transparent, width: 2)),
                      child: AvatarBadge(index: i, size: 46),
                    ),
                  ),
              ]),
            ),
            if (me != null && !me.minor) ...[
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.teal,
                title: Text(tr('지도에 내 위치 쓰기', 'Use my location on the map', ja: '地図に自分の位置を使う', zh: '在地图上使用我的位置', tw: '在地圖上使用我的位置'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    tr('앱을 열 때 한 번만 읽고, 정확한 좌표가 아니라 약 1km 칸 번호만 서버에 둡니다.',
                        'Read only once when you open the app. The server keeps just the number of a roughly 1 km grid cell, not your exact coordinates.',
                        ja: 'アプリを開いたときに一度だけ取得し、正確な座標ではなく約1km四方のマス番号だけをサーバーに保存します。',
                        zh: '仅在打开应用时读取一次，服务器只保存约 1 公里网格的编号，而不是精确坐标。',
                        tw: '僅在開啟 App 時讀取一次，伺服器只保存約 1 公里網格的編號，而不是精確座標。'),
                    style: const TextStyle(fontSize: 12, height: 1.4)),
                value: me.hasLoc,
                onChanged: _toggleLocation,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.teal,
                title: Text(tr('지도에 나를 표시', 'Show me on the map', ja: '地図に自分を表示', zh: '在地图上显示我', tw: '在地圖上顯示我'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    tr('끄면 나도 지도를 볼 수 없어요.', "If you turn this off, you can't see the map either.",
                        ja: 'オフにすると、自分も地図を見られなくなります。', zh: '关闭后，你也无法查看地图。', tw: '關閉後，你也無法查看地圖。'),
                    style: const TextStyle(fontSize: 12)),
                value: _showMap,
                onChanged: (v) => setState(() => _showMap = v),
              ),
              if (!_isNew)
                SwitchListTile(
                  key: const ValueKey('recv_verified'),
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.teal,
                  title: Text(EX.recvVerified, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  subtitle: Text(EX.recvVerifiedSub, style: const TextStyle(fontSize: 12)),
                  value: me.recvVerified,
                  onChanged: (v) async {
                    try {
                      await people.setRecvVerified(v);
                    } on PeopleError catch (e) {
                      if (context.mounted) toast(context, e.message);
                    }
                    if (mounted) setState(() {});
                  },
                ),
            ],
            if (_isNew) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  tr(
                    '이용 규칙\n· 언어 교환을 위한 곳입니다. 데이트·만남 요구, 성적인 내용, 돈 요구, 광고는 금지입니다.\n'
                        '· 사람과의 대화는 신고 확인을 위해 서버에 마지막 메시지 후 30일 동안 보관됩니다(AI 대화는 폰에만 있습니다).\n'
                        '· 처음 3일은 전화번호·링크·메신저 아이디가 가려집니다.\n· 규칙을 어기면 경고·기간 정지·영구 정지됩니다.',
                    'Rules\n· This is a place for language exchange. Asking for dates or meetups, sexual content, asking for money, and ads are not allowed.\n'
                        '· Chats with people are kept on our server for 30 days after the last message so reports can be reviewed (AI chats stay only on your phone).\n'
                        '· For the first 3 days, phone numbers, links, and messenger IDs are hidden.\n· Breaking the rules leads to a warning, a temporary suspension, or a permanent ban.',
                    ja: '利用ルール\n· ここは言語交換のための場所です。デートや会うことの要求、性的な内容、金銭の要求、広告は禁止です。\n'
                        '· 人との会話は、通報内容の確認のため、最後のメッセージから30日間サーバーに保管されます（AIとの会話は端末にのみ保存されます）。\n'
                        '· 最初の3日間は、電話番号・リンク・メッセンジャーIDが伏せられます。\n· ルールに違反すると、警告・一時停止・永久停止となります。',
                    zh: '使用规则\n· 这里是进行语言交换的地方。禁止要求约会或见面、色情内容、索要钱财和广告。\n'
                        '· 为核实举报，与真人的聊天记录会在最后一条消息后在服务器上保存 30 天（AI 聊天只保存在手机上）。\n'
                        '· 最初 3 天内，电话号码、链接和聊天软件账号会被隐藏。\n· 违反规则将受到警告、限期封禁或永久封禁。',
                    tw: '使用規則\n· 這裡是進行語言交換的地方。禁止要求約會或見面、色情內容、索要金錢和廣告。\n'
                        '· 為查證檢舉，與真人的聊天紀錄會在最後一則訊息後於伺服器上保存 30 天（AI 聊天只保存在手機上）。\n'
                        '· 最初 3 天內，電話號碼、連結和通訊軟體帳號會被隱藏。\n· 違反規則將受到警告、限期停權或永久停權。',
                  ),
                  style: const TextStyle(fontSize: 12.5, height: 1.55, color: AppColors.inkSoft),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.teal,
                title: Text(
                    tr('이용 규칙과 대화 보관에 동의합니다', 'I agree to the rules and to chats being stored',
                        ja: '利用ルールと会話の保管に同意します', zh: '我同意使用规则和聊天记录的保存', tw: '我同意使用規則和聊天紀錄的保存'),
                    style: const TextStyle(fontSize: 14)),
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v == true),
              ),
            ],
            const SizedBox(height: 16),
            GradientButton(label: _busy
                    ? tr('처리 중…', 'Working…', ja: '処理中…', zh: '处理中…', tw: '處理中…')
                    : (_isNew
                        ? tr('프로필 만들기', 'Create profile', ja: 'プロフィールを作成', zh: '创建个人资料', tw: '建立個人檔案')
                        : tr('저장', 'Save', ja: '保存', zh: '保存', tw: '儲存')), enabled: !_busy, onTap: _save),
          ],
        ),
      ),
    );
  }

  List<Widget> _photos(MyProfile me) {
    final local = photoVerify.photoPath;
    return [
      _label(tr('사진(1~${people.maxPhotos}장) — 첫 장이 대표 사진', 'Photos (1–${people.maxPhotos}) — the first is your main photo',
          ja: '写真（1〜${people.maxPhotos}枚）— 1枚目がメイン写真', zh: '照片（1～${people.maxPhotos} 张）— 第一张为主照片', tw: '照片（1～${people.maxPhotos} 張）— 第一張為主要照片', /*L10N*/ x: {'ar': 'الصور (1–${people.maxPhotos}) — الأولى هي صورتك الرئيسية', 'de': 'Fotos (1–${people.maxPhotos}) — das erste ist dein Hauptfoto', 'el': 'Φωτογραφίες (1–${people.maxPhotos}) — η πρώτη είναι η κύρια', 'es': 'Fotos (1–${people.maxPhotos}) — la primera es tu foto principal', 'fa': 'عکس‌ها (۱ تا ${people.maxPhotos}) — اولی عکس اصلی شماست', 'fil': 'Mga photo (1–${people.maxPhotos}) — ang una ang main photo mo', 'fr': 'Photos (1–${people.maxPhotos}) — la première est ta photo principale', 'hi': 'फ़ोटो (1–${people.maxPhotos}) — पहली आपकी मुख्य फ़ोटो है', 'hu': 'Fotók (1–${people.maxPhotos}) — az első a fő fotód', 'id': 'Foto (1–${people.maxPhotos}) — yang pertama jadi foto utamamu', 'it': 'Foto (1–${people.maxPhotos}) — la prima è la tua foto principale', 'kk': 'Фотолар (1–${people.maxPhotos}) — біріншісі негізгі фото болады', 'km': 'រូបថត (1–${people.maxPhotos}) — រូបទីមួយជារូបចម្បង', 'lo': 'ຮູບຖ່າຍ (1–${people.maxPhotos} ຮູບ) — ຮູບທຳອິດແມ່ນຮູບຫຼັກ', 'mn': 'Зураг (1–${people.maxPhotos}) — эхнийх нь таны гол зураг', 'ms': 'Foto (1–${people.maxPhotos}) — yang pertama ialah foto utama anda', 'my': 'ဓာတ်ပုံ (1–${people.maxPhotos} ပုံ) — ပထမပုံက အဓိကဓာတ်ပုံပါ', 'nl': 'Foto\'s (1–${people.maxPhotos}) — de eerste is je hoofdfoto', 'pl': 'Zdjęcia (1–${people.maxPhotos}) — pierwsze jest zdjęciem głównym', 'pt': 'Fotos (1–${people.maxPhotos}) — a primeira é sua foto principal', 'ru': 'Фото (1–${people.maxPhotos}) — первое будет главным', 'th': 'รูปถ่าย (1–${people.maxPhotos} รูป) — รูปแรกคือรูปหลัก', 'tr': 'Fotoğraflar (1–${people.maxPhotos}) — ilki ana fotoğrafındır', 'uz': 'Suratlar (1–${people.maxPhotos}) — birinchisi asosiy suratingiz', 'vi': 'Ảnh (1–${people.maxPhotos}) — ảnh đầu tiên là ảnh chính'} /*END*/)),
      SizedBox(
        height: 104,
        child: Row(children: [
          for (var i = 0; i < people.maxPhotos; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == people.maxPhotos - 1 ? 0 : 8),
                child: Tappable(
                  onTap: () => i <= me.photos.length ? _addPhoto(i) : null,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(fit: StackFit.expand, children: [
                      if (i < me.photos.length)
                        (i == 0 && local != null)
                            ? Image.file(File(local), fit: BoxFit.cover)
                            : Image.network(people.photoUrl(me.photos[i]), headers: people.photoHeaders, fit: BoxFit.cover)
                      else
                        Container(
                          color: AppColors.surfaceAlt,
                          child: Icon(Icons.add_a_photo_outlined, color: i <= me.photos.length ? AppColors.inkSoft : AppColors.line),
                        ),
                      if (i > 0 && i < me.photos.length)
                        Positioned(
                          right: 2,
                          top: 2,
                          child: GestureDetector(
                            onTap: () => people.delPhoto(me.photos[i]).catchError((_) {}),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                              child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Tappable(
        scale: 0.99,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PhotoVerifyScreen())),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
              color: me.verified ? AppColors.tealSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: me.verified ? AppColors.tealSoft : AppColors.line)),
          child: Row(children: [
            Icon(me.verified ? Icons.verified_rounded : Icons.verified_user_outlined,
                size: 19, color: me.verified ? AppColors.tealDeep : AppColors.inkSoft),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                me.verified
                    ? tr('사진인증 완료 — 프로필에 인증 표시가 보여요', 'Photo verified — your profile shows a verified badge',
                        ja: '写真認証完了 — プロフィールに認証マークが表示されます', zh: '照片认证已完成 — 个人资料上会显示认证标志', tw: '照片認證已完成 — 個人檔案上會顯示認證標誌')
                    : photoVerify.inReview
                        ? tr('사진인증 검토 중', 'Photo verification under review', ja: '写真認証を審査中', zh: '照片认证审核中', tw: '照片認證審核中')
                        : me.photos.isEmpty
                            ? tr('대표 사진을 올린 뒤 사진인증을 해 주세요', 'Upload a main photo, then verify it',
                                ja: 'メイン写真をアップロードしてから写真認証をしてください', zh: '请先上传主照片，再进行照片认证', tw: '請先上傳主要照片，再進行照片認證')
                            : people.verifyRequired
                                ? tr('사진인증을 해야 다른 사람에게 보여요', 'Verify your photo to be shown to others',
                                    ja: '写真認証をすると他の人に表示されます', zh: '完成照片认证后才会对他人显示', tw: '完成照片認證後才會對他人顯示')
                                : tr('사진인증을 하면 인증 표시가 붙어요', 'Verify your photo to get a verified badge',
                                    ja: '写真認証をすると認証マークが付きます', zh: '完成照片认证后会获得认证标志', tw: '完成照片認證後會獲得認證標誌'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: me.verified ? AppColors.tealDeep : AppColors.ink),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.inkFaint),
          ]),
        ),
      ),
    ];
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
      );

  Widget _field(TextEditingController c, String hint, {int max = 40, int lines = 1}) => TextField(
        controller: c,
        maxLength: max,
        maxLines: lines,
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.line)),
        ),
      );

  Widget _drop<T>(T? value, String hint, List<(T, String)> items, ValueChanged<T?> onChanged) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            hint: Text(hint),
            items: [for (final i in items) DropdownMenuItem(value: i.$1, child: Text(i.$2))],
            onChanged: onChanged,
          ),
        ),
      );

  Widget _langButton(String code, VoidCallback onTap) => Tappable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
              color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
          child: Row(children: [
            LangFlag(lang: code, size: 20, ring: false),
            const SizedBox(width: 8),
            Expanded(child: Text(Language.byCode(code).native, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600))),
            const Icon(Icons.expand_more_rounded, size: 18, color: AppColors.inkFaint),
          ]),
        ),
      );
}
