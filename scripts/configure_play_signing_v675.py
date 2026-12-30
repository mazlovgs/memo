"""Configure release signing for the temporary Flutter build only.
Never copy the keystore or password into the source repo."""
from pathlib import Path
import re
import argparse
parser=argparse.ArgumentParser()
parser.add_argument('--app-dir',type=Path,default=Path('/tmp/app/android/app'))
root=parser.parse_args().app_dir
kts=root/'build.gradle.kts'
groovy=root/'build.gradle'
if kts.exists():
    p=kts
    config='''android {
    signingConfigs {
        create("tospikUpload") {
            storeFile = file(System.getenv("TOSPIK_PLAY_KEYSTORE") ?: error("Missing upload keystore"))
            storeType = "PKCS12"
            storePassword = System.getenv("TOSPIK_KEYSTORE_PASSWORD")
            keyAlias = "tospik"
            keyPassword = System.getenv("TOSPIK_KEYSTORE_PASSWORD")
        }
    }
'''
    pattern=r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)'
    replacement='signingConfig = signingConfigs.getByName("tospikUpload")'
elif groovy.exists():
    p=groovy
    config='''android {
    signingConfigs {
        tospikUpload {
            storeFile file(System.getenv("TOSPIK_PLAY_KEYSTORE"))
            storeType "PKCS12"
            storePassword System.getenv("TOSPIK_KEYSTORE_PASSWORD")
            keyAlias "tospik"
            keyPassword System.getenv("TOSPIK_KEYSTORE_PASSWORD")
        }
    }
'''
    pattern=r'signingConfig\s+signingConfigs\.debug'
    replacement='signingConfig signingConfigs.tospikUpload'
else:
    raise RuntimeError('Android Gradle file missing')
s=p.read_text()
assert s.count('android {')==1 and 'tospikUpload' not in s
s=s.replace('android {',config,1)
s,count=re.subn(pattern,replacement,s)
if count!=1:
    raise RuntimeError('Could not safely replace Flutter release signing config')
p.write_text(s)
