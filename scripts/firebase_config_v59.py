"""Resolve Android public Firebase settings into the build environment (not service credentials)."""
import json
import os
import re
from pathlib import Path

PACKAGE = 'com.tospik.app'


def load_config(path):
    data = json.loads(Path(path).read_text(encoding='utf-8'))
    project = data['project_info']['project_id']
    client, = [c for c in data['client']
               if c['client_info']['android_client_info']['package_name'] == PACKAGE]
    key, = [c['current_key'] for c in client['api_key']]
    web_id, = [c['client_id'] for c in client['oauth_client'] if c['client_type'] == 3]
    if not re.fullmatch(r'[a-z0-9][a-z0-9-]{2,62}', project):
        raise ValueError('Invalid Firebase project ID')
    if not re.fullmatch(r'[A-Za-z0-9_-]+', key):
        raise ValueError('Invalid Firebase API key')
    if not re.fullmatch(r'[A-Za-z0-9-]+\.apps\.googleusercontent\.com', web_id):
        raise ValueError('Invalid Google web client ID')
    return {
        'TOSPIK_FIREBASE_PROJECT': project,
        'TOSPIK_FIREBASE_API_KEY': key,
        'TOSPIK_GOOGLE_WEB_CLIENT_ID': web_id,
    }


if __name__ == '__main__':
    config = load_config(Path(__file__).resolve().parents[1] / 'google-services.json')
    print('::add-mask::' + config['TOSPIK_FIREBASE_API_KEY'])
    with open(os.environ['GITHUB_ENV'], 'a', encoding='utf-8') as env:
        for name, value in config.items():
            env.write(f'{name}={value}\n')
    print('Firebase Android configuration validated.')
