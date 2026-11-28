#!/usr/bin/env python3
# Re-issues the repository's fake provisioning profiles with a future ExpirationDate.
#
# build-system/fake-codesigning/profiles expired on 2026-10-30 and rules_apple refuses expired profiles
# ("provisioning profile ExpirationDate ... is in the past"). The certificate they are signed with
# (fake-codesigning/certs/SelfSigned.p12) is valid until 2030, so the profiles are decoded, their
# ExpirationDate moved forward and signed again with that certificate, the same way
# build-system/Make/GenerateProfiles.py re-signs them. macOS only (security, plutil).

import os
import subprocess
import sys
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.join(ROOT, 'build-system', 'Make'))

import GenerateProfiles  # noqa: E402

PROFILES = os.path.join(ROOT, 'build-system', 'fake-codesigning', 'profiles')
P12 = os.path.join(ROOT, 'build-system', 'fake-codesigning', 'certs', 'SelfSigned.p12')
NEW_EXPIRATION = '2030-01-01T00:00:00Z'


def run(args):
    subprocess.run(args, check=True)


def main():
    identity = GenerateProfiles.get_signing_identity_from_p12(P12, '')
    if not identity:
        print('cannot read the signing identity from', P12)
        sys.exit(1)
    keychain = GenerateProfiles.setup_temp_keychain(P12, '')
    try:
        for name in sorted(os.listdir(PROFILES)):
            if not name.endswith('.mobileprovision'):
                continue
            path = os.path.join(PROFILES, name)
            plist = tempfile.mktemp(suffix='.plist')
            with open(plist, 'wb') as f:
                f.write(subprocess.run(['security', 'cms', '-D', '-i', path], check=True, capture_output=True).stdout)
            run(['plutil', '-replace', 'ExpirationDate', '-date', NEW_EXPIRATION, plist])
            subprocess.run(['plutil', '-remove', 'DER-Encoded-Profile', plist], check=False, capture_output=True)
            run(['security', 'cms', '-S', '-k', keychain, '-N', identity, '-i', plist, '-o', path])
            os.unlink(plist)
            print('refreshed', name)
    finally:
        GenerateProfiles.cleanup_temp_keychain(keychain)


if __name__ == '__main__':
    main()
