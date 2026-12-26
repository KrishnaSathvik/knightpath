"""Writes KnightPathShots.xcodeproj, which holds only the tapping tests. The app comes from KnightPath.xcodeproj."""
import os
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
i = lambda n: "5A0000000000000000000%03d" % n
def cfg(a, b, s):
    body = "".join(f"\t\t\t{k} = {v};\n" for k, v in s.items())
    return f"\t\t{i(a)} = {{ isa = XCBuildConfiguration; buildSettings = {{\n{body}\t\t}}; name = Debug; }};\n\t\t{i(b)} = {{ isa = XCConfigurationList; buildConfigurations = ({i(a)}); defaultConfigurationName = Debug; }};\n"
p = f'''// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 77;
	objects = {{
		{i(1)} = {{ isa = PBXProject; attributes = {{ LastUpgradeCheck = 2600; }}; buildConfigurationList = {i(91)}; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = {i(2)}; preferredProjectObjectVersion = 77; productRefGroup = {i(3)}; projectDirPath = ""; projectRoot = ""; targets = ({i(30)}); }};
		{i(2)} = {{ isa = PBXGroup; children = ({i(7)}, {i(3)}); sourceTree = "<group>"; }};
		{i(3)} = {{ isa = PBXGroup; children = ({i(31)}); name = Products; sourceTree = "<group>"; }};
		{i(7)} = {{ isa = PBXFileSystemSynchronizedRootGroup; path = "SimulatorShots/UITests"; sourceTree = "<group>"; }};
		{i(31)} = {{ isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ShotTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};
		{i(30)} = {{ isa = PBXNativeTarget; buildConfigurationList = {i(97)}; buildPhases = ({i(32)}); buildRules = (); dependencies = (); fileSystemSynchronizedGroups = ({i(7)}); name = ShotTests; productName = ShotTests; productReference = {i(31)}; productType = "com.apple.product-type.bundle.ui-testing"; }};
		{i(32)} = {{ isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
'''
p += cfg(90, 91, {'SDKROOT': 'iphoneos', 'IPHONEOS_DEPLOYMENT_TARGET': '17.0', 'SWIFT_VERSION': '5.0', 'TARGETED_DEVICE_FAMILY': '1',
                  'CODE_SIGN_IDENTITY': '"-"', 'CODE_SIGN_STYLE': 'Manual', 'ONLY_ACTIVE_ARCH': 'YES', 'GENERATE_INFOPLIST_FILE': 'YES',
                  'PRODUCT_NAME': '"$(TARGET_NAME)"', 'SWIFT_OPTIMIZATION_LEVEL': '"-Onone"'})
p += cfg(96, 97, {'PRODUCT_BUNDLE_IDENTIFIER': 'com.knightpath.app.shots'})
p += f"\t}};\n\trootObject = {i(1)};\n}}\n"
d = os.path.join(root, 'KnightPathShots.xcodeproj', 'xcshareddata', 'xcschemes'); os.makedirs(d, exist_ok=True)
open(os.path.join(root, 'KnightPathShots.xcodeproj', 'project.pbxproj'), 'w').write(p)
ref = f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{i(30)}" BuildableName="ShotTests.xctest" BlueprintName="ShotTests" ReferencedContainer="container:KnightPathShots.xcodeproj"/>'
open(os.path.join(d, 'Shots.xcscheme'), 'w').write(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2600" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
    <BuildActionEntry buildForTesting="YES" buildForRunning="NO" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">{ref}</BuildActionEntry>
  </BuildActionEntries></BuildAction>
  <TestAction buildConfiguration="Debug"><Testables><TestableReference skipped="NO" parallelizable="NO">{ref}</TestableReference></Testables></TestAction>
</Scheme>
''')
