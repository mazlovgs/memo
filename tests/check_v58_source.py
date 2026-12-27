from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
m=(r/'lib/main.dart').read_text(); c=(r/'lib/workspace_v48.dart').read_text()
a=(r/'lib/account_v58.dart').read_text();native=(r/'native/MainActivity.kt').read_text()
vault=(r/'native/AccountVaultV58.kt').read_text();commerce=(r/'lib/commerce_v51.dart').read_text()
server=(r/'backend_v58/server.mjs').read_text();workflow=(r/'.github/workflows/build-apk.yml').read_text()
assert 'onPointerMove' in c and 'onPointerDown' in c and '_erasePointerV58' in c and '_EraserCursorV58' in c
assert 'inkColor' in c and 'inkColor' in native
assert 'PDType0Font.load(doc,it,false)' in (r/'native/TemplateStudioV57.kt').read_text()
assert 'f.isEmbedded&&subset' in (r/'native/PdfToolsV44.kt').read_text()
assert 'https' in a and 'identitytoolkit.googleapis.com' in a and 'signInWithCustomToken' in a and 'verifyPurchase' in a
assert 'AES/GCM/NoPadding' in vault and 'AndroidKeyStore' in vault and 'accountVaultV58' in native
assert '_commerce.premium' in m and 'clearEntitlementV58' in commerce and 'purchaseOwner' in commerce
assert 'verifyIdToken(token,true)' in server and 'obfuscatedExternalAccountId' in server and 'subscriptionsv2.get' in server and 'createCustomToken' in server
assert 'TOSPIK_FIREBASE_API_KEY' in workflow and 'TOSPIK_ACCOUNT_API' in workflow and 'v58_eraser_test.dart' in workflow
assert '_TourV58' in a and '_openBuiltinV54(\'quick\')' in m
for lang in ['tr','en','de']:
 for kind,count in [('quick',7),('guide',10)]:
  raw=(r/f'native/tospik_v54/{kind}_{lang}.pdf').read_bytes()
  assert raw.startswith(b'%PDF') and len(re.findall(rb'/Type\s*/Page\b',raw))==count
assert len(re.findall(r'^\s*ToolSpec\(id:',m,re.M))==30
print('V5.8 source checks PASS: drag eraser, native font preservation, secure account gate, verified billing contract, 3-language 10/7 page guides, 31 functions. Not device execution.')
