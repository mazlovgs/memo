#!/usr/bin/env python3
"""Validate opt-in configuration; never print configured identifiers or URLs."""
import os,re
from urllib.parse import urlsplit

def validate(env):
    release=env.get('TOSPIK_RELEASE_BUILD','')=='true'
    for key in ('TOSPIK_RELEASE_BUILD','TOSPIK_ADMOB_LIVE','TOSPIK_BILLING_ENABLED'):
        if env.get(key,'') not in ('','true','false'):
            raise ValueError(f'{key} must be true or false')
    ads=release and env.get('TOSPIK_ADMOB_LIVE')=='true'
    billing=release and env.get('TOSPIK_BILLING_ENABLED')=='true'
    if ads:
        app=re.fullmatch(r'ca-app-pub-([0-9]{16})~[0-9]{10}',env.get('TOSPIK_ADMOB_APP_ID',''))
        banner=re.fullmatch(r'ca-app-pub-([0-9]{16})/[0-9]{10}',env.get('TOSPIK_ADMOB_BANNER_ID',''))
        if not app or not banner or app[1]!=banner[1] or app[1]=='3940256099942544':
            raise ValueError('Live AdMob requires matching non-sample application and banner IDs')
    if billing:
        u=urlsplit(env.get('TOSPIK_ACCOUNT_API',''))
        if u.scheme!='https' or not u.hostname or u.username or u.password or u.query or u.fragment or u.hostname in ('localhost','127.0.0.1','invalid.invalid'):
            raise ValueError('Billing requires a configured HTTPS verification backend')
    for key in ('TOSPIK_PRIVACY_URL','TOSPIK_ACCOUNT_DELETE_URL'):
        value=env.get(key,'')
        if value:
            u=urlsplit(value)
            if u.scheme!='https' or not u.hostname or u.username or u.password:
                raise ValueError(f'{key} must be a public HTTPS URL')
    return 'live' if ads else 'disabled' if release else 'test',billing

if __name__=='__main__':
    try:
        ads,billing=validate(os.environ)
        print(f'V720 configuration: ads={ads}, billing={"enabled" if billing else "disabled"}')
        if os.environ.get('TOSPIK_RELEASE_BUILD')=='true' and not all(os.environ.get(k) for k in ('TOSPIK_PRIVACY_URL','TOSPIK_ACCOUNT_DELETE_URL')):
            print('::warning::Public privacy and deletion URLs not configured; internal testing only, not public launch.')
    except ValueError as exc:
        raise SystemExit(str(exc))
