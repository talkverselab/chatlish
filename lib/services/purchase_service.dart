import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../l10n/tr.dart';
import '../state/progress_state.dart';
import 'account_service.dart';
import 'chatlish_api.dart';

/// 스토어 구독 결제(1단계, 2026-11-26).
///
/// 상품 = `chatlish_pro_monthly`(월 \$5.99) · `chatlish_pro_yearly`(연 \$44.99, 3일 무료 체험) — 스토어 콘솔에 같은 이름으로 만든다.
/// 결제가 끝나면 영수증을 서버(`/api/iap/verify`)로 보내 스토어에 직접 확인하게 하고, 확인된 뒤에만 chatlish+ 를 연다.
class PurchaseService extends ChangeNotifier {
  static const monthly = 'chatlish_pro_monthly';
  static const yearly = 'chatlish_pro_yearly';

  /// 시험 빌드(--dart-define=TEST_UPGRADE=true): 스토어에 상품이 없을 때 결제 없이 등급을 바꿀 수 있다.
  static const testUpgrade = bool.fromEnvironment('TEST_UPGRADE');

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  bool loaded = false;
  bool busy = false;
  String? error;
  final Map<String, ProductDetails> products = {};

  bool get canBuy => available && products.isNotEmpty;

  void init() {
    _sub ??= _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
      busy = false;
      error = tr('결제 중 오류가 났어요', 'Something went wrong with the payment', ja: '支払い中にエラーが発生しました', zh: '支付时出错了', tw: '付款時發生錯誤');
      notifyListeners();
    });
    // 안드로이드는 조용히 지난 구매를 다시 확인한다(새 폰·재설치). iOS 는 로그인 창이 뜰 수 있어 버튼으로만.
    if (defaultTargetPlatform == TargetPlatform.android) {
      _iap.restorePurchases().catchError((_) {});
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      _resendIos();
    }
  }

  /// 아이폰: 지금 유효한 구독(자동 갱신된 최신 거래)을 서버에 다시 알린다 — 로그인 창 없이 조용히(2026-12-13).
  /// 서버는 애플에 직접 묻지 못해, 앱이 새 거래를 보내야 만료일이 늘어난다. 이게 없으면 서버가 등급을 정하기 시작할 때
  /// (IAP_ENFORCE) 갱신한 구독자가 첫 기간 뒤 무료로 내려간다.
  Future<void> _resendIos() async {
    try {
      final list = await SK2Transaction.currentEntitlements();
      for (final t in list) {
        final jws = t.receiptData;
        if ((t.productId != monthly && t.productId != yearly) || jws == null || jws.isEmpty) continue;
        if (!account.ready) await account.refresh();
        await ChatlishApi.post('/iap/verify', {'platform': 'ios', 'product': t.productId, 'token': jws},
            timeout: const Duration(seconds: 25));
        if (!progress.tier.atLeast(Tier.pro)) progress.upgrade(Tier.pro);
        notifyListeners();
        break;
      }
    } catch (_) {
      // 스토어·네트워크가 안 되면 다음에 열 때 다시.
    }
  }

  Future<void> loadProducts() async {
    if (loaded) return;
    try {
      available = await _iap.isAvailable();
      if (available) {
        final r = await _iap.queryProductDetails({monthly, yearly});
        for (final p in r.productDetails) {
          final old = products[p.id];
          // 안드로이드는 같은 상품이 혜택(무료 체험)마다 따로 온다 — 무료 체험이 붙은 것을 고른다.
          if (old == null || (_hasTrial(p) && !_hasTrial(old))) products[p.id] = p;
        }
      }
    } catch (_) {
      available = false;
    }
    loaded = true;
    notifyListeners();
  }

  List<PricingPhaseWrapper> _phases(ProductDetails p) {
    if (p is! GooglePlayProductDetails) return const [];
    final i = p.subscriptionIndex;
    final offers = p.productDetails.subscriptionOfferDetails;
    if (i == null || offers == null || i >= offers.length) return const [];
    return offers[i].pricingPhases;
  }

  bool _hasTrial(ProductDetails p) => _phases(p).any((ph) => ph.priceAmountMicros == 0);

  bool hasTrial(String id) => products[id] != null && _hasTrial(products[id]!);

  /// 스토어가 주는 그 나라 가격(무료 체험 뒤의 정가). 상품을 못 받았으면 null.
  String? price(String id) {
    final p = products[id];
    if (p == null) return null;
    final ph = _phases(p);
    return ph.isNotEmpty ? ph.last.formattedPrice : p.price;
  }

  Future<void> buy(String id) async {
    final p = products[id];
    if (p == null || busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: p, applicationUserName: account.id));
    } catch (_) {
      busy = false;
      error = tr('결제를 시작하지 못했어요', 'Couldn’t start the purchase', ja: '購入を開始できませんでした', zh: '无法开始购买', tw: '無法開始購買');
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await _iap.restorePurchases();
    } catch (_) {
      error = tr('구매 내역을 불러오지 못했어요', 'Couldn’t load your purchases', ja: '購入履歴を読み込めませんでした', zh: '无法加载购买记录', tw: '無法載入購買紀錄');
    }
    // 복원할 것이 없으면 스토어가 아무것도 보내지 않는다.
    await Future<void>.delayed(const Duration(seconds: 3));
    busy = false;
    notifyListeners();
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          busy = true;
        case PurchaseStatus.canceled:
          busy = false;
        case PurchaseStatus.error:
          busy = false;
          error = tr('결제가 끝나지 않았어요', 'The purchase didn’t go through', ja: '購入が完了しませんでした', zh: '购买未完成', tw: '購買未完成');
          if (p.pendingCompletePurchase) await _iap.completePurchase(p);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final ok = await _verify(p);
          busy = false;
          // 서버 확인이 끝난 것만 스토어에 '받았다'고 알린다 — 확인 전에 알리면 돈만 나가고 chatlish+ 가 안 열릴 수 있다.
          if (ok && p.pendingCompletePurchase) await _iap.completePurchase(p);
      }
    }
    notifyListeners();
  }

  Future<bool> _verify(PurchaseDetails p) async {
    if (p.productID != monthly && p.productID != yearly) return false;
    try {
      if (!account.ready) await account.refresh();
      await ChatlishApi.post('/iap/verify', {
        'platform': defaultTargetPlatform == TargetPlatform.android ? 'android' : 'ios',
        'product': p.productID,
        'token': p.verificationData.serverVerificationData,
      }, timeout: const Duration(seconds: 25));
      if (!progress.tier.atLeast(Tier.pro)) progress.upgrade(Tier.pro);
      error = null;
      return true;
    } catch (e) {
      // 조용한 재확인(앱 시작)에서 난 실패는 화면에 띄우지 않는다.
      if (p.status == PurchaseStatus.purchased) error = tr('결제는 됐는데 확인이 늦어지고 있어요 — 잠시 뒤 "구매 복원"을 눌러 주세요', 'Payment went through, but confirming it is taking a while. Tap "Restore purchases" in a moment.', ja: '支払いは完了しましたが、確認に時間がかかっています。少ししてから「購入を復元」をタップしてください', zh: '已付款，但确认需要一点时间。请稍后点击“恢复购买”', tw: '已付款，但確認需要一點時間。請稍後點「恢復購買」');
      return false;
    }
  }
}

final purchases = PurchaseService();
