"""Generate a personal-team preview without changing the production project."""
from pathlib import Path
import plistlib
import shutil
import subprocess

root = Path(__file__).resolve().parents[1]
ios = root / 'ios'
project = ios / 'RunnerPersonal.xcodeproj'
workspace = ios / 'RunnerPersonal.xcworkspace'
shutil.copytree(ios / 'Runner.xcodeproj', project, dirs_exist_ok=True)
shutil.copytree(ios / 'Runner.xcworkspace', workspace, dirs_exist_ok=True)
raw = subprocess.check_output(['plutil', '-convert', 'xml1', '-o', '-',
                               str(project / 'project.pbxproj')])
data = plistlib.loads(raw)
for obj in data['objects'].values():
    if obj.get('isa') == 'PBXProject':
        for attributes in obj.get('attributes', {}).get('TargetAttributes', {}).values():
            capabilities = attributes.get('SystemCapabilities', {})
            capabilities.pop('com.apple.SignInWithApple', None)
            capabilities.pop('com.apple.Push', None)
    settings = obj.get('buildSettings', {})
    if 'CODE_SIGN_ENTITLEMENTS' in settings:
        settings['CODE_SIGN_ENTITLEMENTS'] = ''
(project / 'project.pbxproj').write_bytes(plistlib.dumps(data))
for path in list(project.rglob('*.xcscheme')) + [workspace / 'contents.xcworkspacedata']:
    path.write_text(path.read_text().replace('Runner.xcodeproj', 'RunnerPersonal.xcodeproj'))
print(f'Prepared {workspace}')
print('Personal preview excludes Apple sign-in and APNs push entitlements.')
