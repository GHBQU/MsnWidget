#!/usr/bin/env python3
"""Generate a valid project.pbxproj for the MsnWidget macOS app (classic group format)."""
import os

ROOT = os.path.dirname(os.path.abspath(__file__))

_counter = 0

def nid():
    global _counter
    _counter += 1
    # 24 hex chars, unique per call.
    return "%024X" % _counter

# --- inventory ---------------------------------------------------------------------
SWIFT = []
for dirpath, _, files in os.walk(os.path.join(ROOT, "MsnWidget")):
    for f in sorted(files):
        if f.endswith(".swift"):
            rel = os.path.relpath(os.path.join(dirpath, f), ROOT)   # e.g. MsnWidget/App/AppDelegate.swift
            SWIFT.append(rel)
SWIFT.sort()

ASSETS = ["MsnWidget/Resources/Assets.xcassets"]
INFOPLIST = "MsnWidget/Info.plist"

# --- ids ---------------------------------------------------------------------------
product_ref = nid()
assets_build = nid()
sources_phase = nid()
resources_phase = nid()
frameworks_phase = nid()
native_target = nid()
project = nid()
project_cfglist = nid()
target_cfglist = nid()
cfg_debug, cfg_release = nid(), nid()
tcfg_debug, tcfg_release = nid(), nid()
main_group, products_group = nid(), nid()
src_group = None  # resolved later from group_for_dir("MsnWidget")

fref = {}            # path -> PBXFileReference id
swift_fref = {}
swift_build = {}
for p in SWIFT:
    swift_fref[p] = nid()
    swift_build[p] = nid()
fref[ASSETS[0]] = nid()
fref[INFOPLIST] = nid()

# --- directory groups --------------------------------------------------------------
# dirpath (relative to ROOT, no trailing slash) -> group id
dir_groups = {}
def group_for_dir(dirpath):
    if dirpath not in dir_groups:
        dir_groups[dirpath] = nid()
    return dir_groups[dirpath]

def dir_of(path):
    return os.path.dirname(path)   # e.g. MsnWidget/Views/Components

# ensure all needed dir group ids exist
for p in SWIFT:
    group_for_dir(dir_of(p))
group_for_dir(os.path.dirname(ASSETS[0]))
group_for_dir(os.path.dirname(INFOPLIST))
src_group = group_for_dir("MsnWidget")  # src group itself
# ensure parent dirs exist too
for d in list(dir_groups):
    parent = dir_of(d)
    while parent and parent != ".":
        group_for_dir(parent)
        parent = dir_of(parent)

# children of a dir group = files directly in that dir + child dirs one level deeper
def children_of(dirpath):
    child_ids = []
    # child sub-groups (one level deeper)
    for d in dir_groups:
        if os.path.dirname(d) == dirpath:
            child_ids.append((d, "group"))
    # files directly in this dir
    for p in SWIFT:
        if dir_of(p) == dirpath:
            child_ids.append((p, "swift"))
    # assets / infoplist
    if dirpath == os.path.dirname(ASSETS[0]):
        child_ids.append((ASSETS[0], "asset"))
    if dirpath == os.path.dirname(INFOPLIST):
        child_ids.append((INFOPLIST, "plist"))
    return child_ids

# --- emit --------------------------------------------------------------------------
L = []
add = L.append
add("// !$*UTF8*$!")
add("{")
add("\tarchiveVersion = 1;")
add("\tclasses = {")
add("\t};")
add("\tobjectVersion = 56;")
add("\tobjects = {")
add("")

# PBXBuildFile (swift) + assets
for p in SWIFT:
    add("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };" % (
        swift_build[p], os.path.basename(p), swift_fref[p], os.path.basename(p)))
add("\t\t%s /* Assets.xcassets in Resources */ = {isa = PBXBuildFile; fileRef = %s /* Assets.xcassets */; };" % (
    assets_build, fref[ASSETS[0]]))
add("")

# PBXFileReference
add("\t\t%s /* MsnWidget.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = MsnWidget.app; sourceTree = BUILT_PRODUCTS_DIR; };" % product_ref)
for p in SWIFT:
    add("\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = %s; sourceTree = \"<group>\"; };" % (
        swift_fref[p], os.path.basename(p), os.path.basename(p)))
add("\t\t%s /* Assets.xcassets */ = {isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; };" % fref[ASSETS[0]])
add("\t\t%s /* Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; };" % fref[INFOPLIST])
add("")

# PBXFrameworksBuildPhase
add("\t\t%s /* Frameworks */ = {" % frameworks_phase)
add("\t\t\tisa = PBXFrameworksBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("")

# Groups
add("\t\t%s = {" % main_group)
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
add("\t\t\t\t%s /* MsnWidget */," % src_group)
add("\t\t\t\t%s /* Products */," % products_group)
add("\t\t\t);")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")
add("")
add("\t\t%s /* Products */ = {" % products_group)
add("\t\t\tisa = PBXGroup;")
add("\t\t\tchildren = (")
add("\t\t\t\t%s /* MsnWidget.app */," % product_ref)
add("\t\t\t);")
add("\t\t\tname = Products;")
add("\t\t\tsourceTree = \"<group>\";")
add("\t\t};")
add("")

# src group (MsnWidget) + all sub-dir groups
def emit_group(dirpath):
    gid = group_for_dir(dirpath)
    name = os.path.basename(dirpath)
    add("\t\t%s /* %s */ = {" % (gid, name))
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for child, kind in sorted(children_of(dirpath), key=lambda x: x[0]):
        if kind == "group":
            add("\t\t\t\t%s /* %s */," % (group_for_dir(child), os.path.basename(child)))
        elif kind == "swift":
            add("\t\t\t\t%s /* %s */," % (swift_fref[child], os.path.basename(child)))
        elif kind == "asset":
            add("\t\t\t\t%s /* %s */," % (fref[child], os.path.basename(child)))
        elif kind == "plist":
            add("\t\t\t\t%s /* %s */," % (fref[child], os.path.basename(child)))
    add("\t\t\t);")
    add("\t\t\tpath = %s;" % name)
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")
    add("")

# emit the src group first, then sub-groups (depth doesn't strictly matter)
for d in sorted(dir_groups, key=lambda x: (x.count("/"), x)):
    emit_group(d)
add("")

# PBXNativeTarget
add("\t\t%s /* MsnWidget */ = {" % native_target)
add("\t\t\tisa = PBXNativeTarget;")
add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"MsnWidget\" */;" % target_cfglist)
add("\t\t\tbuildPhases = (")
add("\t\t\t\t%s /* Sources */," % sources_phase)
add("\t\t\t\t%s /* Frameworks */," % frameworks_phase)
add("\t\t\t\t%s /* Resources */," % resources_phase)
add("\t\t\t);")
add("\t\t\tbuildRules = (")
add("\t\t\t);")
add("\t\t\tdependencies = (")
add("\t\t\t);")
add("\t\t\tname = MsnWidget;")
add("\t\t\tproductName = MsnWidget;")
add("\t\t\tproductReference = %s /* MsnWidget.app */;" % product_ref)
add("\t\t\tproductType = \"com.apple.product-type.application\";")
add("\t\t};")
add("")

# PBXProject
add("\t\t%s /* Project object */ = {" % project)
add("\t\t\tisa = PBXProject;")
add("\t\t\tattributes = {")
add("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
add("\t\t\t\tLastSwiftUpdateCheck = 1500;")
add("\t\t\t\tLastUpgradeCheck = 1500;")
add("\t\t\t\tTargetAttributes = {")
add("\t\t\t\t\t%s = { CreatedOnToolsVersion = 15.0; };" % native_target)
add("\t\t\t\t};")
add("\t\t\t};")
add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXProject \"MsnWidget\" */;" % project_cfglist)
add("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
add("\t\t\tdevelopmentRegion = en;")
add("\t\t\thasScannedForEncodings = 0;")
add("\t\t\tknownRegions = (")
add("\t\t\t\ten,")
add("\t\t\t\tBase,")
add("\t\t\t);")
add("\t\t\tmainGroup = %s;" % main_group)
add("\t\t\tproductRefGroup = %s /* Products */;" % products_group)
add("\t\t\tprojectDirPath = \"\";")
add("\t\t\tprojectRoot = \"\";")
add("\t\t\ttargets = (")
add("\t\t\t\t%s /* MsnWidget */," % native_target)
add("\t\t\t);")
add("\t\t};")
add("")

# PBXResourcesBuildPhase
add("\t\t%s /* Resources */ = {" % resources_phase)
add("\t\t\tisa = PBXResourcesBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
add("\t\t\t\t%s /* Assets.xcassets in Resources */," % assets_build)
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("")

# PBXSourcesBuildPhase
add("\t\t%s /* Sources */ = {" % sources_phase)
add("\t\t\tisa = PBXSourcesBuildPhase;")
add("\t\t\tbuildActionMask = 2147483647;")
add("\t\t\tfiles = (")
for p in SWIFT:
    add("\t\t\t\t%s /* %s in Sources */," % (swift_build[p], os.path.basename(p)))
add("\t\t\t);")
add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
add("\t\t};")
add("")

# XCBuildConfiguration
def proj_build_settings(dbg):
    return {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ENABLE_MODULES": "YES",
        "CLANG_ENABLE_OBJC_ARC": "YES",
        "CODE_SIGN_STYLE": "Automatic",
        "COPY_PHASE_STRIP": "NO",
        "DEBUG_INFORMATION_FORMAT": "dwarf" if dbg else "dwarf-with-dsym",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "ENABLE_TESTABILITY": "YES" if dbg else "NO",
        "GCC_C_LANGUAGE_STANDARD": "gnu11",
        "GCC_NO_COMMON_BLOCKS": "YES",
        "MACOSX_DEPLOYMENT_TARGET": "13.0",
        "ONLY_ACTIVE_ARCH": "YES" if dbg else "NO",
        "SDKROOT": "macosx",
        "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG" if dbg else "",
        "SWIFT_OPTIMIZATION_LEVEL": "-Onone" if dbg else "-O",
        "SWIFT_EMIT_LOC_STRINGS": "YES",
    }

def target_build_settings():
    return {
        "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
        "CODE_SIGN_IDENTITY": "-",
        "CODE_SIGN_STYLE": "Automatic",
        "COMBINE_HIDPI_IMAGES": "YES",
        "CURRENT_PROJECT_VERSION": "1",
        "ENABLE_HARDENED_RUNTIME": "NO",
        "GENERATE_INFOPLIST_FILE": "NO",
        "INFOPLIST_FILE": "MsnWidget/Info.plist",
        "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/../Frameworks",
        "MARKETING_VERSION": "1.0",
        "PRODUCT_BUNDLE_IDENTIFIER": "com.dsh.MsnWidget",
        "PRODUCT_NAME": "$(TARGET_NAME)",
        "SWIFT_VERSION": "5.0",
    }

for name, cfgid, dbg in [("Debug", cfg_debug, True), ("Release", cfg_release, False)]:
    add("\t\t%s /* %s */ = {" % (cfgid, name))
    add("\t\t\tisa = XCBuildConfiguration;")
    add("\t\t\tbuildSettings = {")
    for k, v in proj_build_settings(dbg).items():
        add("\t\t\t\t%s = %s;" % (k, v if v != "" else ""))
    add("\t\t\t};")
    add("\t\t\tname = %s;" % name)
    add("\t\t};")
    add("")

for name, cfgid in [("Debug", tcfg_debug), ("Release", tcfg_release)]:
    add("\t\t%s /* %s */ = {" % (cfgid, name))
    add("\t\t\tisa = XCBuildConfiguration;")
    add("\t\t\tbuildSettings = {")
    for k, v in target_build_settings().items():
        add("\t\t\t\t%s = %s;" % (k, v))
    add("\t\t\t};")
    add("\t\t\tname = %s;" % name)
    add("\t\t};")
    add("")

# XCConfigurationList
for name, cfgid, ids in [
    ("Build configuration list for PBXProject \"MsnWidget\"", project_cfglist, [cfg_debug, cfg_release]),
    ("Build configuration list for PBXNativeTarget \"MsnWidget\"", target_cfglist, [tcfg_debug, tcfg_release]),
]:
    add("\t\t%s /* %s */ = {" % (cfgid, name))
    add("\t\t\tisa = XCConfigurationList;")
    add("\t\t\tbuildConfigurations = (")
    for i in ids:
        add("\t\t\t\t%s /* %s */," % (i, "Debug" if i in (cfg_debug, tcfg_debug) else "Release"))
    add("\t\t\t);")
    add("\t\t\tdefaultConfigurationIsVisible = 0;")
    add("\t\t\tdefaultConfigurationName = Release;")
    add("\t\t};")
    add("")

add("\t};")
add("\trootObject = %s /* Project object */;" % project)
add("}")

out = "\n".join(L) + "\n"
path = os.path.join(ROOT, "MsnWidget.xcodeproj", "project.pbxproj")
with open(path, "w") as f:
    f.write(out)

# --- structural validation ---------------------------------------------------------
import re
def validate(text):
    # brace balance
    if text.count("{") != text.count("}"):
        raise SystemExit("UNBALANCED BRACES")
    # collect defined ids (keys at start of an object line)
    defined = set(re.findall(r'^\s+([A-Z0-9]{24}) /\*.*?\*/ = \{', text, re.M))
    # collect referenced ids (values referencing objects)
    referenced = set(re.findall(r'([A-Z0-9]{24}) /\*', text))
    missing = sorted(referenced - defined)
    if missing:
        raise SystemExit("MISSING ID REFS: " + ",".join(missing))
    return len(defined), len(referenced)

swift_total = len(SWIFT)
print("Wrote", path)
print("swift files:", swift_total)
print("validated:", validate(out))
