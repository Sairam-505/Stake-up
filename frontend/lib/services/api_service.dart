import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static const String _baseUrl = 'http://10.0.2.2:5000/api'; // localhost for Android emulator

  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ));

    // Attach Firebase ID token to every request
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final token = await user.getIdToken();
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) {
        // You can add global error handling here
        return handler.next(error);
      },
    ));
  }

  // Auth
  Future<Map<String, dynamic>> verifyOtp(String idToken, {String? name, String? college, String? upiId}) async {
    final res = await _dio.post('/auth/verify-otp', data: {'idToken': idToken, 'name': name, 'college': college, 'upiId': upiId});
    return res.data;
  }

  Future<Map<String, dynamic>> getMe() async {
    final res = await _dio.get('/auth/me');
    return res.data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final res = await _dio.put('/auth/profile', data: data);
    return res.data;
  }

  // Tasks
  Future<Map<String, dynamic>> createTask({required String name, required int durationMinutes, required int stakeAmount, String verificationMethod = 'webcam'}) async {
    final res = await _dio.post('/tasks/create', data: {'name': name, 'durationMinutes': durationMinutes, 'stakeAmount': stakeAmount, 'verificationMethod': verificationMethod});
    return res.data;
  }

  Future<Map<String, dynamic>> startTask(String taskId) async {
    final res = await _dio.post('/tasks/$taskId/start');
    return res.data;
  }

  Future<Map<String, dynamic>> completeTask(String taskId) async {
    final res = await _dio.post('/tasks/$taskId/complete');
    return res.data;
  }

  Future<Map<String, dynamic>> failTask(String taskId) async {
    final res = await _dio.post('/tasks/$taskId/fail');
    return res.data;
  }

  Future<List<dynamic>> getTasks() async {
    final res = await _dio.get('/tasks');
    return res.data['tasks'];
  }

  // Payment
  Future<Map<String, dynamic>> createOrder(String taskId) async {
    final res = await _dio.post('/payment/create-order', data: {'taskId': taskId});
    return res.data;
  }

  Future<void> verifyPayment({required String orderId, required String paymentId, required String signature, required String taskId}) async {
    await _dio.post('/payment/verify', data: {
      'razorpayOrderId': orderId,
      'razorpayPaymentId': paymentId,
      'razorpaySignature': signature,
      'taskId': taskId,
    });
  }

  // Wallet
  Future<Map<String, dynamic>> getWalletBalance() async {
    final res = await _dio.get('/wallet/balance');
    return res.data;
  }

  Future<List<dynamic>> getTransactions() async {
    final res = await _dio.get('/wallet/transactions');
    return res.data['transactions'];
  }

  Future<Map<String, dynamic>> withdraw(int amount) async {
    final res = await _dio.post('/wallet/withdraw', data: {'amount': amount});
    return res.data;
  }

  // Sessions
  Future<Map<String, dynamic>> sendHeartbeat(String sessionId, {required bool faceDetected}) async {
    final res = await _dio.post('/sessions/$sessionId/heartbeat', data: {'faceDetected': faceDetected});
    return res.data;
  }

  Future<Map<String, dynamic>> joinPartnerQueue(String taskId, int durationMinutes) async {
    final res = await _dio.post('/sessions/partner/join-queue', data: {'taskId': taskId, 'durationMinutes': durationMinutes});
    return res.data;
  }
}
