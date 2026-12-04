import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';

void main() {
  test('a profile cannot turn the chain on, and the required extra-security block stays', () {
    final own = {
      'chain-status': 'off',
      'extra-security': {'mode': 'off', 'warp': {}},
      'other': 1,
    };
    final merged = {
      'chain-status': 'extra_security',
      'extra-security': {'mode': 'warp', 'warp': {}},
      'other': 2,
    };
    final out = ConfigOptionRepository.withoutChain(own, merged);
    expect(out['chain-status'], 'off');
    expect(out['extra-security'], own['extra-security']);
    expect(out['other'], 2);
    expect(out.containsKey('extra-security'), isTrue);
  });
}
