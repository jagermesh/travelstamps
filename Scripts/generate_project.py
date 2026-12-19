"""Generate the dependency-free Xcode project. Run from the repository root."""
from pathlib import Path
import hashlib
import json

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

app = ROOT / 'Roampass'
import subprocess, sys
# App art is generated from the print masters in Art/; run first so the bundle cannot drift.
subprocess.run([sys.executable, str(ROOT / 'Scripts/optimize_art.py')], check=True)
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

add('entitlements', 'isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = Roampass.entitlements; sourceTree = "<group>";')
add('infoplist', 'isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>";')
add('assets', 'isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>";')
add('catalog', 'isa = PBXFileReference; lastKnownFileType = text.json; path = catalog.json; sourceTree = "<group>";')
add('outlines', 'isa = PBXFileReference; lastKnownFileType = text.json; path = outlines.json; sourceTree = "<group>";')
add('stories', 'isa = PBXFileReference; lastKnownFileType = text.json; path = stories.json; sourceTree = "<group>";')
add('details-sqlite', 'isa = PBXFileReference; lastKnownFileType = file; path = details.sqlite; sourceTree = "<group>";')
add('privacy', 'isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = "<group>";')
add('badge-art', 'isa = PBXFileReference; lastKnownFileType = folder; path = BadgeArt; sourceTree = "<group>";')
add('rank-art', 'isa = PBXFileReference; lastKnownFileType = folder; path = RankArt; sourceTree = "<group>";')
add('place-art', 'isa = PBXFileReference; lastKnownFileType = folder; path = PlaceArt; sourceTree = "<group>";')
# details.sqlite is the details store the app reads. details.json is no longer used by anything (the single source of truth is details.sqlite).
# geo.json (place boundaries for check-in) is optional: it joins the bundle only when the file exists.
has_geo = (app / 'Resources/geo.json').is_file()
resource_keys = ['assets', 'privacy', 'catalog', 'details-sqlite', 'outlines', 'stories'] + (['geo'] if has_geo else []) + ['place-art', 'badge-art', 'rank-art']
if has_geo:
    add('geo', 'isa = PBXFileReference; lastKnownFileType = text.json; path = geo.json; sourceTree = "<group>";')
for key in resource_keys:
    add('build-'+key, f'isa = PBXBuildFile; fileRef = {uid(key)};')
resource_children = ''.join(f'{uid(k)},' for k in resource_keys)
add('resources-group', f'isa = PBXGroup; path = Resources; sourceTree = "<group>"; children = ({resource_children});')
add('product', 'isa = PBXFileReference; explicitFileType = wrapper.application; path = Roampass.app; sourceTree = BUILT_PRODUCTS_DIR;')
source_children = ','.join(core_children + store_children + ui_children + [uid('resources-group'), uid('entitlements'), uid('infoplist')] + root_children)
add('source-group', f'isa = PBXGroup; path = Roampass; sourceTree = "<group>"; children = ({source_children},);')
add('products-group', f'isa = PBXGroup; name = Products; sourceTree = "<group>"; children = ({uid("product")},);')
add('root-group', f'isa = PBXGroup; sourceTree = "<group>"; children = ({uid("source-group")},{uid("products-group")},);')
builds = ','.join(uid(key) for key in core_builds + store_builds + ui_builds + root_builds)
add('sources', f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({builds},); runOnlyForDeploymentPostprocessing = 0;')
add('resources', f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({"".join(uid("build-"+k)+"," for k in resource_keys)}); runOnlyForDeploymentPostprocessing = 0;')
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
            'PRODUCT_BUNDLE_IDENTIFIER': 'com.jagermesh.roampass', 'PRODUCT_NAME': '$(TARGET_NAME)',
            'MARKETING_VERSION': '1.0', 'CURRENT_PROJECT_VERSION': '1', 'CODE_SIGN_STYLE': 'Automatic',
            'TARGETED_DEVICE_FAMILY': '1', 'GENERATE_INFOPLIST_FILE': 'YES',
            'INFOPLIST_KEY_CFBundleDisplayName': 'Roampass',
                        'INFOPLIST_KEY_UILaunchScreen_Generation': 'YES',
            'INFOPLIST_KEY_UIApplicationSceneManifest_Generation': 'YES',
            'INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone': 'UIInterfaceOrientationPortrait',
            'SUPPORTS_MACCATALYST': 'NO', 'ASSETCATALOG_COMPILER_APPICON_NAME': 'AppIcon',
            'LD_RUNPATH_SEARCH_PATHS': '$(inherited) @executable_path/Frameworks',
            'INFOPLIST_FILE': 'Roampass/Info.plist',
            'CODE_SIGN_ENTITLEMENTS': 'Roampass/Roampass.entitlements',
        })
        body = ' '.join(f'{k} = {json.dumps(v, ensure_ascii=False)};' for k, v in settings.items())
        add(scope+config, f'isa = XCBuildConfiguration; name = {config}; buildSettings = {{ {body} }};')
    add(scope+'configs', f'isa = XCConfigurationList; buildConfigurations = ({uid(scope+"Debug")},{uid(scope+"Release")},); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
add('target', f'''isa = PBXNativeTarget; name = Roampass; productName = Roampass;
    productType = "com.apple.product-type.application"; productReference = {uid('product')};
    buildConfigurationList = {uid('appconfigs')}; buildPhases = ({uid('sources')},{uid('frameworks')},{uid('resources')},);
    buildRules = (); dependencies = (); packageProductDependencies = ();''')
add('project', f'''isa = PBXProject; attributes = {{ LastUpgradeCheck = 1600; }}; compatibilityVersion = "Xcode 14.0";
    buildConfigurationList = {uid('projectconfigs')}; developmentRegion = en; knownRegions = (en,Base,);
    mainGroup = {uid('root-group')}; productRefGroup = {uid('products-group')}; projectDirPath = ""; projectRoot = "";
    targets = ({uid('target')},);''')
(ROOT / 'Roampass.xcodeproj/xcshareddata/xcschemes').mkdir(parents=True, exist_ok=True)
(ROOT / 'Roampass.xcodeproj/project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {uid("project")}; }}\n')
# Local StoreKit testing file for Run only (not part of any target or the bundle); the Release build never reads it.
storekit_ref = '<StoreKitConfigurationFileReference identifier="../../Roampass/TipJar.storekit"/>' if (app / 'TipJar.storekit').is_file() else ''
(ROOT / 'Roampass.xcodeproj/xcshareddata/xcschemes/Roampass.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Roampass.app" BlueprintName="Roampass" ReferencedContainer="container:Roampass.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" shouldUseLaunchSchemeArgsEnv="YES"/>
<LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Roampass.app" BlueprintName="Roampass" ReferencedContainer="container:Roampass.xcodeproj"/></BuildableProductRunnable>{storekit_ref}</LaunchAction>
<ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid('target')}" BuildableName="Roampass.app" BlueprintName="Roampass" ReferencedContainer="container:Roampass.xcodeproj"/></BuildableProductRunnable></ProfileAction>
<AnalyzeAction buildConfiguration="Debug"/><ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''')

PLIST_HEAD = '<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0">\n'
(app / 'Resources').mkdir(parents=True, exist_ok=True)
(app / 'Info.plist').write_text(PLIST_HEAD + '<dict>\n\t<key>ITSAppUsesNonExemptEncryption</key>\n\t<false/>\n\t<key>NSLocationWhenInUseUsageDescription</key>\n\t<string>Roampass shows where you are on the map and checks you in at places you visit. Your location stays on your device.</string>\n\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>remote-notification</string>\n\t</array>\n</dict>\n</plist>\n')
(app / 'Roampass.entitlements').write_text(PLIST_HEAD + """<dict>
\t<key>aps-environment</key>
\t<string>development</string>
\t<key>com.apple.developer.icloud-container-identifiers</key>
\t<array>
\t\t<string>iCloud.com.jagermesh.roampass</string>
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

# The original AppIcon.png is a checked-in asset, not generated by this script.
icon = ROOT / 'Roampass/Resources/Assets.xcassets/AppIcon.appiconset'
if not (icon / 'AppIcon.png').is_file() or not (icon / 'Contents.json').is_file():
    raise FileNotFoundError(f'Missing checked-in app icon asset: {icon}')
assets_contents = ROOT / 'Roampass/Resources/Assets.xcassets/Contents.json'
if not assets_contents.exists():
    assets_contents.write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}))
print('Generated Roampass.xcodeproj')

# Passport tab icons (template PNG imagesets); skipped when already generated.
import runpy
runpy.run_path(str(ROOT / 'Scripts/make_tab_icons.py'), run_name='tab_icons')['write_all']()
