#!/usr/bin/env python3
"""Regenerate the base NestGuard Xcode project from the on-disk Swift files.

The production project also contains manually configured Swift Package and
Notification Service Extension records. To avoid silently discarding those
records, this generator refuses to overwrite an integrated project.
"""
import os, hashlib

ROOT = os.path.dirname(os.path.abspath(__file__))
APP_DIR = os.path.join(ROOT, "NestGuard")
PROJ = os.path.join(ROOT, "NestGuard.xcodeproj", "project.pbxproj")

_used = set()
def gid(key):
    h = hashlib.md5(key.encode()).hexdigest().upper()[:24]
    while h in _used:
        h = hashlib.md5((key + "x").encode()).hexdigest().upper()[:24]
        key += "x"
    _used.add(h)
    return h

# Collect swift files relative to NestGuard/
swift = []
for dirpath, dirnames, filenames in os.walk(APP_DIR):
    dirnames.sort()
    for f in sorted(filenames):
        if f.endswith(".swift"):
            rel = os.path.relpath(os.path.join(dirpath, f), APP_DIR)
            swift.append(rel.replace(os.sep, "/"))
swift.sort()

# Group swift files by top-level folder (root-level files have group None)
groups = {}      # topdir -> list of relpaths
for rel in swift:
    parts = rel.split("/")
    top = parts[0] if len(parts) > 1 else None
    groups.setdefault(top, []).append(rel)

# Fixed structural IDs
ID = {
    "rootObject": gid("rootObject"),
    "mainGroup": gid("mainGroup"),
    "productsGroup": gid("productsGroup"),
    "appGroup": gid("appGroup"),
    "previewGroup": gid("previewContent"),
    "target": gid("target"),
    "product": gid("product.app"),
    "sources": gid("phase.sources"),
    "frameworks": gid("phase.frameworks"),
    "resources": gid("phase.resources"),
    "projConfigList": gid("cfglist.proj"),
    "targetConfigList": gid("cfglist.target"),
    "projDebug": gid("cfg.proj.debug"),
    "projRelease": gid("cfg.proj.release"),
    "targetDebug": gid("cfg.target.debug"),
    "targetRelease": gid("cfg.target.release"),
    "assets": gid("file.assets"),
    "assetsBuild": gid("build.assets"),
    "previewAssets": gid("file.previewassets"),
    "previewAssetsBuild": gid("build.previewassets"),
    "infoPlist": gid("file.infoplist"),
    "entitlements": gid("file.entitlements"),
}

# Per-file ids
file_ref = {}     # rel -> fileRef id
build_ref = {}    # rel -> buildFile id
for rel in swift:
    file_ref[rel] = gid("fref:" + rel)
    build_ref[rel] = gid("build:" + rel)

# Subgroup ids for top-level folders
subgroup_id = {}
for top in groups:
    if top is not None:
        subgroup_id[top] = gid("group:" + top)

L = []
def w(s=""): L.append(s)

w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 55;")
w("\tobjects = {")
w("")

# PBXBuildFile
w("/* Begin PBXBuildFile section */")
for rel in swift:
    base = rel.split("/")[-1]
    w(f"\t\t{build_ref[rel]} /* {base} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref[rel]} /* {base} */; }};")
w(f"\t\t{ID['assetsBuild']} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ID['assets']} /* Assets.xcassets */; }};")
w(f"\t\t{ID['previewAssetsBuild']} /* Preview Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ID['previewAssets']} /* Preview Assets.xcassets */; }};")
w("/* End PBXBuildFile section */")
w("")

# PBXFileReference
w("/* Begin PBXFileReference section */")
w(f"\t\t{ID['product']} /* NestGuard.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = NestGuard.app; sourceTree = BUILT_PRODUCTS_DIR; }};")
for rel in swift:
    base = rel.split("/")[-1]
    w(f"\t\t{file_ref[rel]} /* {base} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = {base}; path = \"{rel}\"; sourceTree = \"<group>\"; }};")
w(f"\t\t{ID['assets']} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; }};")
w(f"\t\t{ID['previewAssets']} /* Preview Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = \"Preview Assets.xcassets\"; sourceTree = \"<group>\"; }};")
w(f"\t\t{ID['infoPlist']} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist; path = Info.plist; sourceTree = \"<group>\"; }};")
w(f"\t\t{ID['entitlements']} /* NestGuard.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = NestGuard.entitlements; sourceTree = \"<group>\"; }};")
w("/* End PBXFileReference section */")
w("")

# PBXFrameworksBuildPhase
w("/* Begin PBXFrameworksBuildPhase section */")
w(f"\t\t{ID['frameworks']} /* Frameworks */ = {{")
w("\t\t\tisa = PBXFrameworksBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")
w("")

# PBXGroup
w("/* Begin PBXGroup section */")
# main group
w(f"\t\t{ID['mainGroup']} = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{ID['appGroup']} /* NestGuard */,")
w(f"\t\t\t\t{ID['productsGroup']} /* Products */,")
w("\t\t\t);")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
# products group
w(f"\t\t{ID['productsGroup']} /* Products */ = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{ID['product']} /* NestGuard.app */,")
w("\t\t\t);")
w("\t\t\tname = Products;")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
# app group (path NestGuard)
w(f"\t\t{ID['appGroup']} /* NestGuard */ = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
# root-level swift files first
for rel in groups.get(None, []):
    base = rel.split("/")[-1]
    w(f"\t\t\t\t{file_ref[rel]} /* {base} */,")
# top-level subgroups (sorted)
for top in sorted(subgroup_id.keys()):
    w(f"\t\t\t\t{subgroup_id[top]} /* {top} */,")
# resources / config
w(f"\t\t\t\t{ID['assets']} /* Assets.xcassets */,")
w(f"\t\t\t\t{ID['infoPlist']} /* Info.plist */,")
w(f"\t\t\t\t{ID['entitlements']} /* NestGuard.entitlements */,")
w(f"\t\t\t\t{ID['previewGroup']} /* Preview Content */,")
w("\t\t\t);")
w("\t\t\tpath = NestGuard;")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
# each top-level subgroup (name only, children paths relative to NestGuard)
for top in sorted(subgroup_id.keys()):
    w(f"\t\t{subgroup_id[top]} /* {top} */ = {{")
    w("\t\t\tisa = PBXGroup;")
    w("\t\t\tchildren = (")
    for rel in sorted(groups[top]):
        base = rel.split("/")[-1]
        w(f"\t\t\t\t{file_ref[rel]} /* {base} */,")
    w("\t\t\t);")
    w(f"\t\t\tname = {top};")
    w("\t\t\tsourceTree = \"<group>\";")
    w("\t\t};")
# preview content group
w(f"\t\t{ID['previewGroup']} /* Preview Content */ = {{")
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f"\t\t\t\t{ID['previewAssets']} /* Preview Assets.xcassets */,")
w("\t\t\t);")
w("\t\t\tpath = \"Preview Content\";")
w("\t\t\tsourceTree = \"<group>\";")
w("\t\t};")
w("/* End PBXGroup section */")
w("")

# PBXNativeTarget
w("/* Begin PBXNativeTarget section */")
w(f"\t\t{ID['target']} /* NestGuard */ = {{")
w("\t\t\tisa = PBXNativeTarget;")
w(f"\t\t\tbuildConfigurationList = {ID['targetConfigList']} /* Build configuration list for PBXNativeTarget \"NestGuard\" */;")
w("\t\t\tbuildPhases = (")
w(f"\t\t\t\t{ID['sources']} /* Sources */,")
w(f"\t\t\t\t{ID['frameworks']} /* Frameworks */,")
w(f"\t\t\t\t{ID['resources']} /* Resources */,")
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w("\t\t\tname = NestGuard;")
w("\t\t\tproductName = NestGuard;")
w(f"\t\t\tproductReference = {ID['product']} /* NestGuard.app */;")
w("\t\t\tproductType = \"com.apple.product-type.application\";")
w("\t\t};")
w("/* End PBXNativeTarget section */")
w("")

# PBXProject
w("/* Begin PBXProject section */")
w(f"\t\t{ID['rootObject']} /* Project object */ = {{")
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1340;")
w("\t\t\t\tLastUpgradeCheck = 1340;")
w("\t\t\t\tTargetAttributes = {")
w(f"\t\t\t\t\t{ID['target']} = {{")
w("\t\t\t\t\t\tCreatedOnToolsVersion = 13.4.1;")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f"\t\t\tbuildConfigurationList = {ID['projConfigList']} /* Build configuration list for PBXProject \"NestGuard\" */;")
w("\t\t\tcompatibilityVersion = \"Xcode 13.0\";")
w("\t\t\tdevelopmentRegion = en;")
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f"\t\t\tmainGroup = {ID['mainGroup']};")
w(f"\t\t\tproductRefGroup = {ID['productsGroup']} /* Products */;")
w("\t\t\tprojectDirPath = \"\";")
w("\t\t\tprojectRoot = \"\";")
w("\t\t\ttargets = (")
w(f"\t\t\t\t{ID['target']} /* NestGuard */,")
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")
w("")

# PBXResourcesBuildPhase
w("/* Begin PBXResourcesBuildPhase section */")
w(f"\t\t{ID['resources']} /* Resources */ = {{")
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w(f"\t\t\t\t{ID['previewAssetsBuild']} /* Preview Assets.xcassets in Resources */,")
w(f"\t\t\t\t{ID['assetsBuild']} /* Assets.xcassets in Resources */,")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")
w("")

# PBXSourcesBuildPhase
w("/* Begin PBXSourcesBuildPhase section */")
w(f"\t\t{ID['sources']} /* Sources */ = {{")
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for rel in swift:
    base = rel.split("/")[-1]
    w(f"\t\t\t\t{build_ref[rel]} /* {base} in Sources */,")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")
w("")

# Build settings blocks
def proj_build_settings(debug):
    s = []
    s.append("\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;")
    s.append("\t\t\t\tCLANG_ANALYZER_NONNULL = YES;")
    s.append("\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;")
    s.append("\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = \"gnu++17\";")
    s.append("\t\t\t\tCLANG_ENABLE_MODULES = YES;")
    s.append("\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;")
    s.append("\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;")
    s.append("\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;")
    s.append("\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;")
    s.append("\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;")
    s.append("\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;")
    s.append("\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;")
    s.append("\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;")
    s.append("\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;")
    s.append("\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;")
    s.append("\t\t\t\tCOPY_PHASE_STRIP = NO;")
    s.append("\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;")
    s.append("\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu11;")
    s.append("\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;")
    s.append("\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;")
    s.append("\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;")
    s.append("\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;")
    s.append("\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;")
    s.append("\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;")
    s.append("\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;")
    s.append("\t\t\t\tMTL_FAST_MATH = YES;")
    s.append("\t\t\t\tSDKROOT = iphoneos;")
    if debug:
        s.append("\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;")
        s.append("\t\t\t\tENABLE_TESTABILITY = YES;")
        s.append("\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;")
        s.append("\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;")
        s.append("\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\n\t\t\t\t\t\"DEBUG=1\",\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t);")
        s.append("\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;")
        s.append("\t\t\t\tONLY_ACTIVE_ARCH = YES;")
        s.append("\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;")
        s.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";")
    else:
        s.append("\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";")
        s.append("\t\t\t\tENABLE_NS_ASSERTIONS = NO;")
        s.append("\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;")
        s.append("\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;")
        s.append("\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-O\";")
        s.append("\t\t\t\tVALIDATE_PRODUCT = YES;")
    return "\n".join(s)

def target_build_settings():
    s = []
    s.append("\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;")
    s.append("\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;")
    s.append("\t\t\t\tCODE_SIGN_ENTITLEMENTS = NestGuard/NestGuard.entitlements;")
    s.append("\t\t\t\tCODE_SIGN_STYLE = Automatic;")
    s.append("\t\t\t\tCURRENT_PROJECT_VERSION = 1;")
    s.append("\t\t\t\tDEVELOPMENT_ASSET_PATHS = \"\\\"NestGuard/Preview Content\\\"\";")
    s.append("\t\t\t\tENABLE_PREVIEWS = YES;")
    s.append("\t\t\t\tGENERATE_INFOPLIST_FILE = YES;")
    s.append("\t\t\t\tINFOPLIST_FILE = NestGuard/Info.plist;")
    s.append("\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;")
    s.append("\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;")
    s.append("\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = \"UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\";")
    s.append("\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = \"UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight\";")
    s.append("\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t\t\"@executable_path/Frameworks\",\n\t\t\t\t);")
    s.append("\t\t\t\tMARKETING_VERSION = 1.0;")
    s.append("\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.guardian.NestGuard;")
    s.append("\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";")
    s.append("\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;")
    s.append("\t\t\t\tSWIFT_VERSION = 5.0;")
    s.append("\t\t\t\tTARGETED_DEVICE_FAMILY = \"1,2\";")
    return "\n".join(s)

# XCBuildConfiguration
w("/* Begin XCBuildConfiguration section */")
for cid, name, debug in [(ID['projDebug'], "Debug", True), (ID['projRelease'], "Release", False)]:
    w(f"\t\t{cid} /* {name} */ = {{")
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    w(proj_build_settings(debug))
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")
for cid, name in [(ID['targetDebug'], "Debug"), (ID['targetRelease'], "Release")]:
    w(f"\t\t{cid} /* {name} */ = {{")
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    w(target_build_settings())
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")
w("/* End XCBuildConfiguration section */")
w("")

# XCConfigurationList
w("/* Begin XCConfigurationList section */")
w(f"\t\t{ID['projConfigList']} /* Build configuration list for PBXProject \"NestGuard\" */ = {{")
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f"\t\t\t\t{ID['projDebug']} /* Debug */,")
w(f"\t\t\t\t{ID['projRelease']} /* Release */,")
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w(f"\t\t{ID['targetConfigList']} /* Build configuration list for PBXNativeTarget \"NestGuard\" */ = {{")
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f"\t\t\t\t{ID['targetDebug']} /* Debug */,")
w(f"\t\t\t\t{ID['targetRelease']} /* Release */,")
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w("/* End XCConfigurationList section */")
w("\t};")
w(f"\trootObject = {ID['rootObject']} /* Project object */;")
w("}")

if os.path.exists(PROJ):
    with open(PROJ) as existing:
        if "AppsFlyerFramework" in existing.read():
            raise SystemExit("Refusing to overwrite Wrapper-integrated project.pbxproj")

with open(PROJ, "w") as f:
    f.write("\n".join(L) + "\n")

print(f"Wrote {PROJ}")
print(f"Swift files: {len(swift)}")
