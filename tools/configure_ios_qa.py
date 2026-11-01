"""Configure only the disposable cloud Simulator fixture, never a release build."""
from pathlib import Path
import os
import plistlib
import shutil

if os.environ.get('GITHUB_ACTIONS') != 'true' or os.environ.get('IOS_QA_FIXTURE') != 'demo-molokheya-qa':
    raise SystemExit('This fixture is restricted to the explicit cloud demo job.')

root = Path(__file__).resolve().parents[1]
entrypoint = root / 'app/lib/main_qa.dart'
source = entrypoint.read_text(encoding='utf-8')
assert "projectId: 'demo-molokheya-qa'" in source
assert source.count("appId: '1:123456789:web:localqa'") == 1
assert source.count("apiKey: 'demo-molokheya-qa-key'") == 1
source = source.replace("appId: '1:123456789:web:localqa'", "appId: '1:123456789:ios:0000000000000000'")
source = source.replace("apiKey: 'demo-molokheya-qa-key'", "apiKey: 'AIzaSy" + '0' * 33 + "'")
entrypoint.write_text(source, encoding='utf-8')

# AuthService imports this file even for email-only QA. Supply a demo-only
# compile fixture rather than restoring any production project configuration.
options_path = root / 'app/lib/firebase_options.dart'
if options_path.exists():
    raise SystemExit('Refusing to overwrite existing Firebase configuration.')
options_path.write_text("""import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const ios = FirebaseOptions(
    apiKey: 'AIzaSy000000000000000000000000000000000',
    appId: '1:123456789:ios:0000000000000000',
    messagingSenderId: '123456789',
    projectId: 'demo-molokheya-qa',
    iosBundleId: 'com.molokheya.app',
  );
}
""", encoding='utf-8')

# Permit loopback emulator networking in this disposable test app only. The
# committed production plist and its external TLS policy remain unchanged.
plist_path = root / 'app/ios/Runner/Info.plist'
with plist_path.open('rb') as handle:
    info = plistlib.load(handle)
info.setdefault('NSAppTransportSecurity', {})['NSAllowsLocalNetworking'] = True
info['CFBundleDisplayName'] = 'Molokheya QA'
with plist_path.open('wb') as handle:
    plistlib.dump(info, handle)

test_path = root / 'app/integration_test/launch_smoke_test.dart'
test = test_path.read_text(encoding='utf-8')
binding = 'IntegrationTestWidgetsFlutterBinding.ensureInitialized();'
assert test.count(binding) == 1
assert test.count('TextDirection.rtl);') == 1
test = test.replace(binding, 'final binding = ' + binding, 1)
test = test.replace('TextDirection.rtl);', "TextDirection.rtl);\n    await visible(find.byType(Checkbox));\n    await binding.takeScreenshot('ios_qa_ar');", 1)
test_path.write_text(test, encoding='utf-8')
shutil.copyfile(root / 'tools/ios_qa_driver.dart', root / 'app/test_driver/ios_qa_driver.dart')
print('Configured demo-only iOS fixture and screenshot capture; no production credentials used.')
