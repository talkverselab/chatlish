import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/models.dart';
import '../../services/people_service.dart';
import '../../services/photo_verify_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../verify/photo_verify_screen.dart';
import 'person_widgets.dart';

const countries = <(String, String)>[
  ('KR', '대한민국'), ('US', '미국'), ('JP', '일본'), ('CN', '중국'), ('TW', '대만'), ('HK', '홍콩'), ('VN', '베트남'),
  ('TH', '태국'), ('ID', '인도네시아'), ('PH', '필리핀'), ('MY', '말레이시아'), ('SG', '싱가포르'), ('IN', '인도'),
  ('GB', '영국'), ('CA', '캐나다'), ('AU', '호주'), ('NZ', '뉴질랜드'), ('DE', '독일'), ('FR', '프랑스'), ('ES', '스페인'),
  ('IT', '이탈리아'), ('NL', '네덜란드'), ('SE', '스웨덴'), ('PL', '폴란드'), ('RU', '러시아'), ('UA', '우크라이나'),
  ('TR', '튀르키예'), ('SA', '사우디아라비아'), ('AE', '아랍에미리트'), ('EG', '이집트'), ('BR', '브라질'), ('MX', '멕시코'),
  ('AR', '아르헨티나'), ('CO', '콜롬비아'), ('MN', '몽골'), ('KZ', '카자흐스탄'), ('UZ', '우즈베키스탄'), ('ZA', '남아프리카공화국'),
  ('KE', '케냐'), ('NG', '나이지리아'),
];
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
  late final _interests = TextEditingController(text: (people.me?.interests ?? const []).join(', '));
  late String _native = people.me?.native ?? appState.nativeLang;
  late String _learning = people.me?.learning ?? appState.targetLang;
  late String _level = people.me?.level.isNotEmpty == true ? people.me!.level : appState.level;
  late String _country = people.me?.country ?? '';
  late int _avatar = people.me?.avatar ?? 0;
  late bool _showMap = people.me?.showMap ?? true;
  int? _year, _month;
  bool _agreed = false, _busy = false;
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
    _interests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) return toast(context, '이름을 두 글자 이상 적어 주세요');
    if (_isNew && (_year == null || _month == null)) return toast(context, '태어난 해와 달을 골라 주세요');
    if (_country.isEmpty) return toast(context, '나라를 골라 주세요');
    if (_isNew && !_agreed) return toast(context, '이용 규칙에 동의해 주세요');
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
        interests: _interests.text.split(RegExp(r'[,，、]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        fluent: people.me?.fluent ?? const [],
        country: _country,
        city: _city.text.trim(),
        avatar: _avatar,
        showMap: _showMap,
        agreed: _agreed,
      );
      if (!mounted) return;
      toast(context, wasNew ? '프로필을 만들었어요' : '저장했어요');
      if (!wasNew) Navigator.pop(context);
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPhoto(int ord) async {
    try {
      final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      if (x == null) return;
      setState(() => _busy = true);
      if (ord == 0) {
        await people.setMainPhoto(x.path); // 대표 사진을 바꾸면 사진인증이 풀린다
      } else {
        await people.putPhoto(ord, x.path);
      }
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, '사진을 불러오지 못했어요');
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
            'denied' => '위치 권한이 꺼져 있어요 — 설정에서 허용해 주세요',
            'off' => '폰의 위치 기능이 꺼져 있어요',
            _ => '위치를 읽지 못했어요',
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
        title: Text(_isNew ? '언어 친구 프로필 만들기' : '내 프로필', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (_isNew) ...[
              const Text('사람과 언어를 교환하려면 프로필이 필요해요. AI 친구·코치는 프로필 없이 그대로 쓸 수 있습니다.',
                  style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkSoft)),
              const SizedBox(height: 16),
            ],
            if (me != null && !me.minor) ..._photos(me),
            _label('이름(남에게 보이는 이름)'),
            _field(_name, '예: 민수', max: 24),
            if (_isNew) ...[
              _label('태어난 해와 달'),
              Row(children: [
                Expanded(
                  child: _drop<int>(_year, '해', [for (var y = DateTime.now().year - 13; y >= 1930; y--) (y, '$y년')],
                      (v) => setState(() => _year = v)),
                ),
                const SizedBox(width: 10),
                Expanded(child: _drop<int>(_month, '달', [for (var m = 1; m <= 12; m++) (m, '$m월')], (v) => setState(() => _month = v))),
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('만 14세부터 쓸 수 있어요. 한 번 정하면 바꿀 수 없고, 남에게는 나이만 보입니다(청소년은 나이도 안 보여요).',
                    style: TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkFaint)),
              ),
            ],
            if (_minor)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.indigoSoft, borderRadius: BorderRadius.circular(12)),
                child: const Text('청소년 구역(만 14~17세)이에요. 청소년끼리만 만나고, 얼굴 사진 대신 아바타를 쓰며, 지역은 나라까지만 보이고, 위치 기능은 없어요.',
                    style: TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.indigo)),
              ),
            _label('모국어 → 배우는 언어'),
            Row(children: [
              Expanded(child: _langButton(_native, () async {
                final c = await pickLanguage(context, title: '모국어');
                if (c != null) setState(() => _native = c);
              })),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.inkFaint)),
              Expanded(child: _langButton(_learning, () async {
                final c = await pickLanguage(context, title: '배우는 언어');
                if (c != null) setState(() => _learning = c);
              })),
            ]),
            _label('배우는 언어 수준'),
            Wrap(spacing: 8, children: [
              for (final lv in const ['A1', 'A2', 'B1', 'B2', 'C1'])
                PillChip(label: lv, selected: _level == lv, dense: true, accent: AppColors.teal, onTap: () => setState(() => _level = lv)),
            ]),
            _label('나라'),
            _drop<String>(_country.isEmpty ? null : _country, '나라 고르기', [for (final c in countries) (c.$1, c.$2)],
                (v) => setState(() => _country = v ?? '')),
            if (!_minor) ...[
              _label('도시(선택)'),
              _field(_city, '예: Seoul', max: 40),
            ],
            _label('소개'),
            _field(_bio, '어떤 언어 친구를 찾는지, 무엇을 이야기하고 싶은지', max: 300, lines: 3),
            _label('관심사(쉼표로 나눠서, 8개까지)'),
            _field(_interests, '예: 영화, 등산, 요리', max: 120),
            _label(_minor ? '아바타' : '아바타(사진이 없을 때)'),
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
                title: const Text('지도에 내 위치 쓰기', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                subtitle: const Text('앱을 열 때 한 번만 읽고, 정확한 좌표가 아니라 약 1km 칸 번호만 서버에 둡니다.',
                    style: TextStyle(fontSize: 12, height: 1.4)),
                value: me.hasLoc,
                onChanged: _toggleLocation,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.teal,
                title: const Text('지도에 나를 표시', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                subtitle: const Text('끄면 나도 지도를 볼 수 없어요.', style: TextStyle(fontSize: 12)),
                value: _showMap,
                onChanged: (v) => setState(() => _showMap = v),
              ),
            ],
            if (_isNew) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  '이용 규칙\n· 언어 교환을 위한 곳입니다. 데이트·만남 요구, 성적인 내용, 돈 요구, 광고는 금지입니다.\n'
                  '· 사람과의 대화는 신고 확인을 위해 서버에 마지막 메시지 후 90일 동안 보관됩니다(AI 대화는 폰에만 있습니다).\n'
                  '· 처음 3일은 전화번호·링크·메신저 아이디가 가려집니다.\n· 규칙을 어기면 경고·기간 정지·영구 정지됩니다.',
                  style: TextStyle(fontSize: 12.5, height: 1.55, color: AppColors.inkSoft),
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.teal,
                title: const Text('이용 규칙과 대화 보관에 동의합니다', style: TextStyle(fontSize: 14)),
                value: _agreed,
                onChanged: (v) => setState(() => _agreed = v == true),
              ),
            ],
            const SizedBox(height: 16),
            GradientButton(label: _busy ? '처리 중…' : (_isNew ? '프로필 만들기' : '저장'), enabled: !_busy, onTap: _save),
          ],
        ),
      ),
    );
  }

  List<Widget> _photos(MyProfile me) {
    final local = photoVerify.photoPath;
    return [
      _label('사진(1~${people.maxPhotos}장) — 첫 장이 대표 사진'),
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
                    ? '사진인증 완료 — 프로필에 인증 표시가 보여요'
                    : photoVerify.inReview
                        ? '사진인증 검토 중'
                        : me.photos.isEmpty
                            ? '대표 사진을 올린 뒤 사진인증을 해 주세요'
                            : people.verifyRequired
                                ? '사진인증을 해야 다른 사람에게 보여요'
                                : '사진인증을 하면 인증 표시가 붙어요',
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
