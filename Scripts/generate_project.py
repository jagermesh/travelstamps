"""Generate the dependency-free Xcode project. Run from the repository root."""
from pathlib import Path
import hashlib
import json
import zlib
import struct

ROOT = Path(__file__).resolve().parent.parent

def uid(value): return hashlib.sha1(value.encode()).hexdigest()[:24].upper()
objects = []
def add(key, body): objects.append(f'{uid(key)} = {{ {body} }};')

def swift_group(folder, label):
    files = sorted(folder.glob('*.swift'))
    children = []
    for file in files:
        key = str(file.relative_to(ROOT))
        add(key, f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{file.name}"; sourceTree = "<group>";')
        add('build-'+key, f'isa = PBXBuildFile; fileRef = {uid(key)};')
        children.append(uid(key))
    add(label, 'isa = PBXGroup; path = ' + folder.name + '; sourceTree = "<group>"; children = (' + ','.join(children) + ',);')
    return [uid(label)], ['build-'+str(file.relative_to(ROOT)) for file in files]

app = ROOT / 'Trailstamp'
core_children, core_builds = swift_group(app / 'Core', 'core-group')
ui_children, ui_builds = swift_group(app / 'UI', 'ui-group')
store_children, store_builds = swift_group(app / 'Store', 'store-group')
root_files = sorted(app.glob('*.swift'))
root_children, root_builds = [], []
for file in root_files:
    key = str(file.relative_to(ROOT))
    add(key, f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{file.name}"; sourceTree = "<group>";')
    add('build-'+key, f'isa = PBXBuildFile; fileRef = {uid(key)};')
    root_children.append(uid(key))
    root_builds.append('build-'+key)

add('entitlements', 'isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = Trailstamp.entitlements; sourceTree = "<group>";')
add('infoplist', 'isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>";')
add('assets', 'isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>";')
add('catalog', 'isa = PBXFileReference; lastKnownFileType = text.json; path = catalog.json; sourceTree = "<group>";')
add('privacy', 'isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = "<group>";')
for key in ['assets', 'privacy', 'catalog']:
    add('build-'+key, f'isa = PBXBuildFile; fileRef = {uid(key)};')
add('resources-group', f'isa = PBXGroup; path = Resources; sourceTree = "<group>"; children = ({uid("assets")},{uid("privacy")},{uid("catalog")},);')
add('product', 'isa = PBXFileReference; explicitFileType = wrapper.application; path = Trailstamp.app; sourceTree = BUILT_PRODUCTS_DIR;')
source_children = ','.join(core_children + store_children + ui_children + [uid('resources-group'), uid('entitlements'), uid('infoplist')] + root_children)
add('source-group', f'isa = PBXGroup; path = Trailstamp; sourceTree = "<group>"; children = ({source_children},);')
add('products-group', f'isa = PBXGroup; name = Products; sourceTree = "<group>"; children = ({uid("product")},);')
add('root-group', f'isa = PBXGroup; sourceTree = "<group>"; children = ({uid("source-group")},{uid("products-group")},);')
builds = ','.join(uid(key) for key in core_builds + store_builds + ui_builds + root_builds)
add('sources', f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({builds},); runOnlyForDeploymentPostprocessing = 0;')
add('resources', f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({uid("build-assets")},{uid("build-privacy")},{uid("build-catalog")},); runOnlyForDeploymentPostprocessing = 0;')
add('frameworks', 'isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
for scope in ['project', 'app']:
    for config in ['Debug', 'Release']:
        settings = {
            'SDKROOT': 'iphoneos', 'IPHONEOS_DEPLOYMENT_TARGET': '17.0',
            'SWIFT_VERSION': '5.0', 'CLANG_ENABLE_MODULES': 'YES',
            'SWIFT_OPTIMIZATION_LEVEL': '-Onone' if config == 'Debug' else '-O',
            'DEBUG_INFORMATION_FORMAT': 'dwarf' if config == 'Debug' else 'dwarf-with-dsym',
        }
        if config == 'Debug':
            settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = 'DEBUG'
            settings['ONLY_ACTIVE_ARCH'] = 'YES'
        if scope == 'app': settings.update({
            'PRODUCT_BUNDLE_IDENTIFIER': 'com.jagermesh.trailstamp', 'PRODUCT_NAME': '$(TARGET_NAME)',
            'MARKETING_VERSION': '1.0', 'CURRENT_PROJECT_VERSION': '1', 'CODE_SIGN_STYLE': 'Automatic',
            'TARGETED_DEVICE_FAMILY': '1', 'GENERATE_INFOPLIST_FILE': 'YES',
            'INFOPLIST_KEY_CFBundleDisplayName': 'Trailstamp',
                        'INFOPLIST_KEY_UILaunchScreen_Generation': 'YES',
            'INFOPLIST_KEY_UIApplicationSceneManifest_Generation': 'YES',
            'INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone': 'UIInterfaceOrientationPortrait',
            'SUPPORTS_MACCATALYST': 'NO', 'ASSETCATALOG_COMPILER_APPICON_NAME': 'AppIcon',
            'LD_RUNPATH_SEARCH_PATHS': '$(inherited) @executable_path/Frameworks',
            'INFOPLIST_FILE': 'Trailstamp/Info.plist',
            'CODE_SIGN_ENTITLEMENTS': 'Trailstamp/Trailstamp.entitlements',
        })
        body = ' '.join(f'{k} = {json.dumps(v, ensure_ascii=False)};' for k, v in settings.items())
        add(scope+config, f'isa = XCBuildConfiguration; name = {config}; buildSettings = {{ {body} }};')
    add(scope+'configs', f'isa = XCConfigurationList; buildConfigurations = ({uid(scope+"Debug")},{uid(scope+"Release")},); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
add('target', f'''isa = PBXNativeTarget; name = Trailstamp; productName = Trailstamp;
    productType = "com.apple.product-type.application"; productReference = {uid('product')};
    buildConfigurationList = {uid('appconfigs')}; buildPhases = ({uid('sources')},{uid('frameworks')},{uid('resources')},);
    buildRules = (); dependencies = (); packageProductDependencies = ();''')
add('project', f'''isa = PBXProject; attributes = {{ LastUpgradeCheck = 1600; }}; compatibilityVersion = "Xcode 14.0";
    buildConfigurationList = {uid('projectconfigs')}; developmentRegion = en; knownRegions = (en,Base,);
    mainGroup = {uid('root-group')}; productRefGroup = {uid('products-group')}; projectDirPath = ""; projectRoot = "";
    targets = ({uid('target')},);''')
(ROOT / 'Trailstamp.xcodeproj/xcshareddata/xcschemes').mkdir(parents=True, exist_ok=True)
(ROOT / 'Trailstamp.xcodeproj/project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {uid("project")}; }}\n')
(ROOT / 'Trailstamp.xcodeproj/xcshareddata/xcschemes/Trailstamp.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Trailstamp.app" BlueprintName="Trailstamp" ReferencedContainer="container:Trailstamp.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"/>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Trailstamp.app" BlueprintName="Trailstamp" ReferencedContainer="container:Trailstamp.xcodeproj"/></BuildableProductRunnable></LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Trailstamp.app" BlueprintName="Trailstamp" ReferencedContainer="container:Trailstamp.xcodeproj"/></BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''')

PLIST_HEAD = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n'
(app / 'Resources').mkdir(parents=True, exist_ok=True)
(app / 'Info.plist').write_text(PLIST_HEAD + '<dict>\n\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>\n\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>remote-notification</string>\n\t</array>\n</dict>\n</plist>\n')
(app / 'Trailstamp.entitlements').write_text(PLIST_HEAD + """<dict>
\t<key>aps-environment</key>
\t<string>development</string>
\t<key>com.apple.developer.icloud-container-identifiers</key>
\t<array>
\t\t<string>iCloud.com.jagermesh.trailstamp</string>
\t</array>
\t<key>com.apple.developer.icloud-services</key>
\t<array>
\t\t<string>CloudKit</string>
\t</array>
\t<key>com.apple.developer.ubiquity-kvstore-identifier</key>
\t<string>$(TeamIdentifierPrefix)$(CFBundleIdentifier)</string>
</dict>
</plist>
""")
(app / 'Resources/PrivacyInfo.xcprivacy').write_text(PLIST_HEAD + """<dict>
<key>NSPrivacyTracking</key><false/>
<key>NSPrivacyTrackingDomains</key><array/>
<key>NSPrivacyCollectedDataTypes</key><array/>
<key>NSPrivacyAccessedAPITypes</key>
<array><dict>
<key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
<key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array>
</dict></array>
</dict>
</plist>
""")

def chunk(tag, data): return struct.pack('!I', len(data))+tag+data+struct.pack('!I', zlib.crc32(tag+data)&0xffffffff)

# App icon: a circular rust stamp (double ring) with one pine and a sun on paper. Analytic anti-aliasing.
import math
N = 1024
WHITE, CORAL, OCEAN, FOREST, SUN, MINT = (255, 255, 255), (255, 93, 115), (30, 144, 240), (18, 166, 114), (255, 194, 46), (95, 224, 183)
def convex(points):
    edges = []
    for k in range(len(points)):
        (x1, y1), (x2, y2) = points[k], points[(k+1) % len(points)]
        length = math.hypot(x2-x1, y2-y1)
        edges.append(((y2-y1)/length, -(x2-x1)/length, x1, y1))  # outward normal for clockwise points (y down)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return ('poly', edges, (min(xs)-2, min(ys)-2, max(xs)+2, max(ys)+2))
def disc(cx, cy, r): return ('disc', (cx, cy, r), (cx-r-2, cy-r-2, cx+r+2, cy+r+2))
def ring(cx, cy, r, w): return ('ring', (cx, cy, r, w), (cx-r-w, cy-r-w, cx+r+w, cy+r+w))
def tri(ax, ay, half, base): return convex([(ax, ay), (ax+half, base), (ax-half, base)])
def box(x1, y1, x2, y2): return convex([(x1, y1), (x2, y1), (x2, y2), (x1, y2)])
shapes = [(ring(512, 512, 440, 26), CORAL), (ring(512, 512, 396, 10), CORAL), (disc(512, 512, 384), OCEAN), (disc(650, 360, 62), SUN),
          (tri(450, 300, 95, 470), FOREST), (tri(450, 390, 130, 580), FOREST), (tri(450, 480, 165, 690), FOREST),
          (box(430, 690, 470, 760), FOREST), (box(300, 760, 724, 782), MINT)]
def coverage(shape, x, y):
    kind, data, (x1, y1, x2, y2) = shape
    if x < x1 or x > x2 or y < y1 or y > y2: return 0.0
    if kind == 'disc': d = math.hypot(x-data[0], y-data[1]) - data[2]
    elif kind == 'ring': d = abs(math.hypot(x-data[0], y-data[1]) - data[2]) - data[3]/2
    else: d = max((nx*(x-px) + ny*(y-py)) for nx, ny, px, py in data)
    return min(1.0, max(0.0, 0.5 - d))
rows = []
for yi in range(N):
    row = bytearray()
    y = yi + 0.5
    for xi in range(N):
        x = xi + 0.5
        col = [float(c) for c in WHITE]
        for shape, color in shapes:
            a = coverage(shape, x, y)
            if a > 0:
                for k in range(3): col[k] = col[k]*(1-a) + color[k]*a
        row.extend(bytes(round(v) for v in col))
    rows.append(b'\0'+row)
png = b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR', struct.pack('!2I5B', N, N, 8, 2, 0, 0, 0))+chunk(b'IDAT', zlib.compress(b''.join(rows)))+chunk(b'IEND', b'')
icon = ROOT / 'Trailstamp/Resources/Assets.xcassets/AppIcon.appiconset'
icon.mkdir(parents=True, exist_ok=True)
assets_contents = ROOT / 'Trailstamp/Resources/Assets.xcassets/Contents.json'
if not assets_contents.exists():
    assets_contents.write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}))
if True:
    (icon / 'AppIcon.png').write_bytes(png)
    (icon / 'Contents.json').write_text(json.dumps({'images': [{'filename': 'AppIcon.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}], 'info': {'author': 'xcode', 'version': 1}}, indent=2))
    print('Generated Trailstamp.xcodeproj and app icon')
