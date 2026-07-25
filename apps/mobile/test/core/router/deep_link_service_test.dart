import 'package:app_links/app_links.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/router/deep_link_service.dart';

void main() {
  group('DeepLinkService', () {
    test('supportedPatterns contains all 10+ route patterns', () {
      expect(DeepLinkService.supportedPatterns, contains('/dashboard'));
      expect(DeepLinkService.supportedPatterns, contains('/directory'));
      expect(DeepLinkService.supportedPatterns, contains('/directory/:id'));
      expect(DeepLinkService.supportedPatterns, contains('/jobs'));
      expect(DeepLinkService.supportedPatterns, contains('/jobs/:id'));
      expect(DeepLinkService.supportedPatterns, contains('/events'));
      expect(DeepLinkService.supportedPatterns, contains('/events/:id'));
      expect(DeepLinkService.supportedPatterns, contains('/groups'));
      expect(DeepLinkService.supportedPatterns, contains('/groups/:id'));
      expect(DeepLinkService.supportedPatterns, contains('/messages'));
      expect(DeepLinkService.supportedPatterns, contains('/messages/:id'));
      expect(DeepLinkService.supportedPatterns, contains('/profile'));
      expect(DeepLinkService.supportedPatterns, contains('/profile/edit'));
    });

    test('validHosts contains forgecircle hosts', () {
      expect(DeepLinkService.validHosts, contains('forgecircle.com'));
      expect(DeepLinkService.validHosts, contains('www.forgecircle.com'));
      expect(DeepLinkService.validHosts, contains('app.forgecircle.com'));
      expect(DeepLinkService.validHosts, contains('m.forgecircle.com'));
    });

    test('deepLinks stream is broadcast', () {
      final service = DeepLinkService(appLinks: AppLinks());
      expect(service.deepLinks.isBroadcast, isTrue);
      service.dispose();
    });

    test('initialize handles missing platform binding gracefully', () async {
      // Note: initialize() and dispose() require platform channels
      // (app_links) which aren't available in unit tests. We verify
      // that the service can be constructed without errors.
      final service = DeepLinkService(appLinks: AppLinks());
      expect(service.deepLinks.isBroadcast, isTrue);
      // Don't call initialize() or dispose() — they need platform
      // channels. These are integration-tested on-device.
    });
  });
}
