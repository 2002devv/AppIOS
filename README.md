# KirKingDom iOS – Windows-to-GitHub Actions build

This repository is a minimal XcodeGen project assembled from the two Swift files supplied for KirKingDom. It is intended to be uploaded from Windows and built on a GitHub-hosted macOS runner.

## Repository structure

```text
.
├── .github/workflows/ios-ipa.yml
├── Config/
│   ├── App-Info.plist
│   └── BroadcastExtension-Info.plist
├── Sources/
│   ├── App/
│   │   ├── Assets.xcassets/AppIcon.appiconset/
│   │   ├── ContentView.swift
│   │   └── KirKingDomApp.swift
│   └── BroadcastExtension/SampleHandler.swift
├── project.yml
└── publish-to-github.ps1
```

**Important:** `.github/workflows/ios-ipa.yml` is at the repository root. Do not move the `KirKingDom-iOS-Project` folder inside another repository folder before pushing. Initialize Git from this folder itself.

## Build from Windows

1. Install [Git for Windows](https://git-scm.com/install/win), then close and reopen PowerShell.
2. Create a new, empty repository on GitHub. Do not initialize it with a README, license, or `.gitignore`.
3. Extract this ZIP. Open PowerShell in the extracted `KirKingDom-iOS-Project` folder.
4. Run:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass -Force
   .\publish-to-github.ps1 -RepositoryUrl "https://github.com/USERNAME/REPOSITORY.git"
   ```

   Replace the URL with your new repository URL. The script initializes Git in this folder, commits all files, sets the `main` branch, and pushes it to GitHub. GitHub may open a browser for authentication.

5. Open the repository on GitHub and select **Actions**. The `Build KirKingDom IPA` workflow starts after the push. You can also run it manually with **Run workflow**.
6. When the run is green, open the run and download the `KirKingDom-IPA` artifact. It contains `KirKingDom-unsigned.ipa`.

## Manual PowerShell commands (alternative)

Run these from the extracted project folder after creating an empty GitHub repository:

```powershell
git init
git add --all
git config user.name "YOUR NAME"
git config user.email "YOUR EMAIL"
git commit -m "Initial KirKingDom iOS project"
git branch -M main
git remote add origin https://github.com/USERNAME/REPOSITORY.git
git push -u origin main
```

Set `user.name` and `user.email` before `git commit` if they are not already configured globally. Replace the remote URL with the URL of the empty repository you created.

## Signing and installing

The workflow creates an **unsigned IPA**. It is a build artifact, not yet a ready-to-install signed app. To install it on a physical iPhone, use a compatible signing/sideloading process and valid Apple signing credentials. The app and Broadcast Upload Extension must be signed consistently; the ability to install depends on the provisioning/signing setup.

## Functional limitation

The supplied `SampleHandler.swift` currently receives ReplayKit sample buffers but does not process, encode, or transmit the video. This project creates the app and Broadcast Extension build targets, but does **not** implement the PC receiver or USB/Wi-Fi transport. A successful IPA build therefore does not mean screen streaming to the PC is already functional.
