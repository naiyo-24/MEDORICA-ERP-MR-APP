import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_app/models/monthly_target.dart';
import 'package:mr_app/models/order.dart';
import 'package:mr_app/notifiers/order_notifier.dart';
import 'package:mr_app/services/monthly_target/monthly_target_services.dart';
import 'package:mr_app/services/order/order_services.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }
}

void main() {
  test('HomeMonthlyTarget.fromJson maps fields and clamps progress', () {
    final target = HomeMonthlyTarget.fromJson({
      'id': 1,
      'mr_id': 'MR-EC7716F0FC05',
      'month': 1,
      'year': 2027,
      'opening_target_rupees': 50000.0,
      'deducted_target_rupees': 12000.0,
      'remaining_target_rupees': 38000.0,
      'created_at': '2027-01-02T00:00:00Z',
      'updated_at': '2027-01-02T00:00:00Z',
    });

    expect(target.hasTarget, isTrue);
    expect(target.targetAmount, 50000.0);
    expect(target.achievedAmount, 12000.0);
    expect(target.remainingAmount, 38000.0);
    expect(target.achievedPercentage, closeTo(0.24, 0.0001));

    final overAchieved = HomeMonthlyTarget.fromJson({
      'month': 1,
      'year': 2027,
      'opening_target_rupees': 1000.0,
      'deducted_target_rupees': 1500.0,
      'remaining_target_rupees': -500.0,
    });
    expect(overAchieved.achievedPercentage, 1.0);
    expect(overAchieved.remainingAmount, 0.0);
  });

  test('MonthlyTargetServices handles 404 gracefully as unset target', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) {
      return ResponseBody.fromString(
        '{"detail": "Monthly target not found"}',
        404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final service = MonthlyTargetServices(dio: dio);
    final target = await service.fetchMonthlyTargetByAsmYearMonth(
      mrId: 'MR-EC7716F0FC05',
      year: 2027,
      month: 1,
    );

    expect(target.hasTarget, isFalse);
    expect(target.targetAmount, 0);
    expect(target.achievedAmount, 0);
    expect(target.remainingAmount, 0);
    expect(target.achievedPercentage, 0);
  });

  test('OrderNotifier refreshes monthly target and surfaces 400 exceeded error', () async {
    int refreshCalls = 0;

    final successDio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    successDio.httpClientAdapter = _StubAdapter((options) {
      return ResponseBody.fromString(
        '{"order_id":"ORD-1","mr_id":"MR-1","total_amount_rupees":1000,"products_with_price":[],"status":"pending","created_at":"2027-01-02T00:00:00Z"}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final notifier = OrderNotifier(
      OrderServices(dio: successDio),
      onOrderChanged: () async {
        refreshCalls += 1;
      },
    );

    await notifier.createOrder(
      mrId: 'MR-1',
      medicines: [Medicine(id: 'm1', name: 'Med', pack: '10x10', quantity: 1, totalAmount: 1000)],
      totalAmountRupees: 1000,
    );
    expect(refreshCalls, 1);

    final exceededDio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    exceededDio.httpClientAdapter = _StubAdapter((options) {
      return ResponseBody.fromString(
        '{"detail":"Monthly target exceeded"}',
        400,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final failingNotifier = OrderNotifier(OrderServices(dio: exceededDio));
    await expectLater(
      failingNotifier.createOrder(
        mrId: 'MR-1',
        medicines: [Medicine(id: 'm1', name: 'Med', pack: '10x10', quantity: 1, totalAmount: 99999)],
        totalAmountRupees: 99999,
      ),
      throwsException,
    );
    expect(failingNotifier.state.error, 'Monthly target exceeded');
  });
}
