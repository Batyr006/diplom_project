import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import '../../controllers/auth/auth_controller.dart';

// Сервис для перехвата и обработки внешних ссылок (например, подтверждение email).
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  // Инициализирует подписку на входящие ссылки.
  void init() {
    _appLinks = AppLinks();
    _handleInitialLink();
    _listenToLinks();
  }

  Future<void> _handleInitialLink() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        debugPrint('App opened with initial link: $initialUri');
        _processLink(initialUri);
      }
    } catch (e) {
      debugPrint('Error getting initial deep link: $e');
    }
  }

  void _listenToLinks() {
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        debugPrint('Incoming deep link: $uri');
        _processLink(uri);
      },
      onError: (err) {
        debugPrint('Deep link stream error: $err');
      },
    );
  }

  // Передает ссылку в AuthController для выполнения действий (смена пароля и т.д.).
  void _processLink(Uri uri) {
    AuthController.instance.handleDeepLink(uri);
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
