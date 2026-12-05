# KirKingDom iOS v7.1

This repository contains the v7.1 iOS app source, ReplayKit Broadcast Upload Extension, XcodeGen project specification, and GitHub Actions workflow.

## Build from Windows

1. Create a GitHub repository with a `main` branch.
2. Install Git for Windows.
3. Extract this ZIP and open PowerShell in the extracted folder (the folder containing `project.yml`).
4. Run:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\publish-v7.1.ps1 -RepositoryUrl "https://github.com/USERNAME/REPOSITORY.git"
```

Replace `USERNAME/REPOSITORY` with your GitHub repository. The script clones that repository, replaces its tracked project files with this v7.1 source, commits, and pushes to the selected branch. It reuses your global Git identity or asks for one if missing.

5. Open the repository's Actions tab and inspect the `Build KirKingDom iOS IPA` workflow.
6. Download the `KirKingDom-iOS-v7.1-IPA` artifact after a successful run. The IPA is unsigned and must be signed with a valid Apple signing setup before installation.

## Notes

- The workflow runs on a GitHub-hosted macOS runner; Xcode is not required on the Windows PC.
- The Broadcast Extension Info.plist contains `CFBundleDisplayName` set to `KirKingDom Screen`. The workflow verifies that the embedded extension retains this key.
- A successful unsigned build does not by itself verify device installation, signing, or end-to-end PC connectivity.

## v7.1 compiler fix

The Swift model property is named `type` (lowercase) in Swift code to avoid conflict with the reserved metatype member `Type`. Its `CodingKeys` mapping remains `type = "Type"`, so the existing keymap JSON format is unchanged. `KeymapPreviewView` now reads `item.type`.
