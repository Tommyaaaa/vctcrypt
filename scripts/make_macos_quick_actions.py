#!/usr/bin/env python3
"""Generate the two macOS Finder Quick Actions (Services) for VCTCrypt.

Outputs into the directory given as argv[1]:
  Encrypt with VCTCrypt.workflow
  Decrypt with VCTCrypt.workflow

Each workflow is an Automator document whose single Run Shell Script action
opens VCTCrypt with the selected file path (and --decrypt for the Decrypt
action). Users install them by copying to ~/Library/Services (see
scripts/install_macos_quick_actions.sh, bundled in the DMG).
"""

import os
import plistlib
import sys
import uuid

INFO_PLIST = {
    "CFBundleIdentifier": "com.tommy.vctcrypt.quickaction",
    "CFBundleName": "VCTCrypt Quick Actions",
    "NSServices": [],
}

WFLOW_TEMPLATE = {
    "AMApplicationBuild": "521",
    "AMApplicationVersion": "2.10",
    "AMDocumentVersion": "2",
    "actions": [],
    "connectors": {},
    "workflowMetaData": {
        "serviceInputTypeIdentifier": "com.apple.Automator.fileSystemObject",
        "serviceOutputTypeIdentifier": "com.apple.Automator.nothing",
        "serviceProcessesInput": 0,
        "workflowTypeIdentifier": "com.apple.Automator.servicesMenu",
    },
}


def make_workflow(dest_dir, name, label, command):
    bundle = os.path.join(dest_dir, f"{name}.workflow")
    contents = os.path.join(bundle, "Contents")
    os.makedirs(contents, exist_ok=True)

    info = {
        "CFBundleIdentifier": f"com.tommy.vctcrypt.quickaction.{name.lower().replace(' ', '')}",
        "CFBundleName": label,
        "NSServices": [
            {
                "NSMenuItem": {"default": label},
                "NSMessage": "runWorkflowAsService",
                "NSRequiredContext": {
                    "NSApplicationIdentifier": "com.apple.finder"
                },
            }
        ],
    }
    with open(os.path.join(contents, "Info.plist"), "wb") as f:
        plistlib.dump(info, f)

    action = {
        "action": {
            "AMAccepts": {
                "Container": "AMAcceptWatchedValues",
                "Optional": True,
                "Types": ["com.apple.cocoa.string"],
            },
            "AMActionVersion": "2.0.3",
            "AMApplication": ["Automator"],
            "AMParameterProperties": {
                "COMMAND_STRING": {},
                "CheckedForUserDefaultShell": {},
                "inputMethod": {},
                "shell": {},
                "source": {},
            },
            "AMProvides": {
                "Container": "AMProvidestheResultingString",
                "Types": ["com.apple.cocoa.string"],
            },
            "ActionBundlePath": "/System/Library/Automator/Run Shell Script.action",
            "ActionName": "Run Shell Script",
            "ActionParameters": {
                "COMMAND_STRING": command,
                "CheckedForUserDefaultShell": True,
                "inputMethod": 1,
                "shell": "/bin/bash",
                "source": "",
            },
            "BundleIdentifier": "com.apple.RunShellScript",
            "CFBundleVersion": "2.0.3",
            "CanShowSelectedItemsWhenRun": False,
            "CanShowWhenRun": True,
            "Category": ["AMCategoryUtilities"],
            "Class Name": "RunShellScriptAction",
            "InputUUID": str(uuid.uuid4()).upper(),
            "Keywords": [],
            "OutputUUID": str(uuid.uuid4()).upper(),
            "UUID": str(uuid.uuid4()).upper(),
            "UnlocalizedApplications": ["Automator"],
        },
        "isViewVisible": 1,
    }

    wflow = dict(WFLOW_TEMPLATE)
    wflow["actions"] = [action]
    with open(os.path.join(contents, "document.wflow"), "wb") as f:
        plistlib.dump(wflow, f)
    print(f"created {bundle}")


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "macos_quick_actions"
    os.makedirs(out, exist_ok=True)
    # The Flutter macOS bundle is named vctcrypt.app, so try the display
    # name case-insensitively and fall back to the bundle identifier.
    open_cmd = (
        'open -a "VCTCrypt" --args {flags}"$f" 2>/dev/null || '
        'open -a "vctcrypt" --args {flags}"$f" 2>/dev/null || '
        'open -b com.tommy.vctcrypt --args {flags}"$f"'
    )
    make_workflow(
        out,
        "Encrypt with VCTCrypt",
        "Encrypt with VCTCrypt",
        'for f in "$@"; do ' + open_cmd.format(flags="") + '; done',
    )
    make_workflow(
        out,
        "Decrypt with VCTCrypt",
        "Decrypt with VCTCrypt",
        'for f in "$@"; do ' + open_cmd.format(flags="--decrypt ") + '; done',
    )


if __name__ == "__main__":
    main()
