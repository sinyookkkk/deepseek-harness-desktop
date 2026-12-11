---
description: "Self-use Tauri 2 desktop shell that runs the dsh Web UI from a bundled runtime on Windows x64, with an Import Runtime update path."
---

# DeepSeek Harness Tauri shell

English | [中文](README.zh.md)

## Summary

This application is a small Tauri 2 shell around the dsh Web UI for Windows 10 and 11 x64. It starts a bundled single-file dsh runtime as a supervised sidecar, loads the tokenized `dsh web` URL in WebView2, and terminates the sidecar tree with the window. The installer is self-contained: neither this repository nor a system Node installation is required after installation.

## Build

Step 1, the Harness runtime build, requires Node 24.22.3 x64, pnpm 11.28.5, and installed Harness dependencies. Step 2, the Desktop installer build, requires PowerShell 7, a Rust toolchain, and the Tauri CLI (`cargo tauri --version` reports 2.12.6 for this application); its script prepares the Node/pnpm toolchain bundled in the installer.

```powershell
pwsh scripts/build-installer.ps1
```

Build in two separate steps, in order:

**Step 1: Build the runtime from the `deepseek-harness` repository root**

```powershell
node --version # expect v24.22.3
pnpm --version # expect 11.28.5
pnpm exec tsx scripts/build-exe-for-python-sdk.ts --targets=node24-win-x64
```

This produces `deepseek-harness/dist-exe/deepseek-harness-sdk-runtime-win-x64.exe` and its `-rg.exe` sidecar, and updates the Harness Python SDK runtime artifacts.

**Step 2: Build the installer from the `deepseek-harness-desktop` repository root**

```powershell
pwsh scripts/build-installer.ps1
```

The Desktop script only consumes the runtime from step 1; it does not invoke a Harness build. By default it reads the sibling `../deepseek-harness/dist-exe/`. If the two checkouts are not siblings, set the Harness path first:

```powershell
$env:DSH_HARNESS_REPO = 'E:\workspace\deepseek-harness'
```

The script copies the runtime into `resources/runtime/`, prepares the bundled Node 24.22.3 and pnpm 11.28.5 toolchain, then runs `cargo tauri build` to compile the shell and create the NSIS installer.

The GitHub Release workflow does not check out your local Harness repository. It explicitly uses `DSH_DESKTOP_RUNTIME_MODE=pinned` and downloads the pinned `runtime-v0.2.3-alpha.4` asset into `dist-exe/` before building. Therefore, local and GitHub Actions installers may contain runtimes from different sources; to include a newer runtime in a remote release, publish/update its runtime asset first and update the workflow pin. The pinned asset includes the plugin-market Worker path fix: the single-file runtime uses a filesystem path for its Worker entry and normalizes the pkg snapshot drive.

On 2026-11-27 that asset was rebuilt from the harness sources and re-uploaded under the same tag and version string, so the pin still resolves: `deepseek-harness-sdk-runtime-win-x64.exe` is now `sha256 c031d8b2a278f00cc0711fe20805d3ce8e390e0902d6e6f2070f286c62585c89` (149,551,104 bytes). It adds the drive-spelling fix: a URL-spelled Windows path such as `/E:/repo/x` (the form chat links and Markdown destinations use) now resolves to `E:/repo/x` instead of the nonexistent `C:\E:\repo\x`, so file links and image destinations open again. The `-rg.exe` sidecar is byte-identical to the previous upload.

On 2026-12-09 the seed runtime moved to harness release 0.2.3-alpha.4 and was published as `runtime-v0.2.3-alpha.4`: `deepseek-harness-sdk-runtime-win-x64.exe` is `sha256 d719e160458702675d33bd44419866392f79db01b2ce79c820419c2ea83a6be3` (150,744,064 bytes, `--version` prints `0.2.3-alpha.4`). The `-rg.exe` sidecar is still byte-identical to the 0.2.3-alpha.2 upload.

To refresh an existing installation after rebuilding `dist-exe/`, close the app and run `pwsh scripts/update-installed-runtime.ps1`. The script replaces the seed and the recorded runtime when both carry the same version; replacing only `resources/runtime/` leaves an existing installation on its recorded runtime.

The NSIS installer is written under `target/release/bundle/nsis/` in the application directory. Generated payloads, `target/`, and installer output are not committed.

## Code signing

The installer is unsigned by default. CI can sign with Azure Trusted Signing when the credentials below are configured: `scripts/sign-cloud.ps1` is the Tauri `signCommand` for the app binary and installer; it skips NSIS plugin DLLs, and the bundled runtime executable stays unsigned. Without credentials, CI and local builds produce an unsigned installer. To require signatures on a release, add the credentials and set `DSH_DESKTOP_REQUIRE_SIGNING` to `1` in `.github/workflows/release.yml`.

Set these repository secrets:

- `AZURE_TENANT_ID`
- `AZURE_CLIENT_ID`
- `AZURE_CLIENT_SECRET`

Set these repository variables:

- `AZURE_TRUSTED_SIGNING_ENDPOINT`, for example `https://weu.codesigning.azure.net`
- `AZURE_TRUSTED_SIGNING_ACCOUNT`
- `AZURE_TRUSTED_SIGNING_PROFILE`

The service principal needs the Trusted Signing Certificate Profile Signer role on the Trusted Signing account. The account needs completed identity validation and a Public Trust certificate profile. When enabling signing, add `cargo install trusted-signing-cli --locked` to the workflow; a signed local build installs it the same way and sets the same environment variables.

## Install

Prebuilt installers are published on the [Releases page](https://github.com/sinyookkkk/deepseek-harness-desktop/releases). Building from source is only needed to produce your own installer or to refresh the seed runtime.

The per-user installer (`currentUser` mode) requires no elevation and registers an uninstall entry. It bundles the seed runtime and the Node, npm, npx, and pnpm toolchain. The WebView2 bootstrapper downloads the runtime on a machine that does not already have WebView2.

Uninstalling removes the installed application and its bundled resources. `$DSH_HOME` is not part of the installation and remains intact.

## Runtime selection and Import

Startup prefers the runtime recorded in `%LOCALAPPDATA%\ai.deepseek.harness.desktop-tauri\runtimes\current.json` and falls back to the bundled seed runtime when that record is absent or invalid. The seed is never modified.

**Import Runtime…** opens a file dialog and accepts a `deepseek-harness-sdk-runtime-win-x64.exe` whose sibling `-rg.exe` exists and whose `--version` reports a semantic version. A valid import copies both files to `runtimes/<version>/`, records that version as current, and offers a restart. The previous runtime directory stays in place. An invalid import leaves the selection unchanged. If the newly imported runtime fails its first start, the shell restores the previous runtime, or removes the record so the bundled seed is used. A successful first start marks the selection stable, so later failures are reported without changing it.

The bundled seed is refreshed by rebuilding with a newer `dist-exe` or a newer published wheel. Import is the update path for a dsh runtime the shell did not install.

## Toolchain pinning

The bundled toolchain is Node 24.22.3 with its npm and npx, plus pnpm 11.28.5. Both downloads are verified before extraction. The shell appends the bundled `resources/node` and `resources/pnpm` directories after the inherited `PATH`, so a user-installed Node keeps priority while the bundled toolchain fills the remaining entries. A `pnpm.cmd` shim runs pnpm through the bundled Node.

The agent shell inherits the sidecar environment through `childEnv`, and both Windows shell adapters are non-login (`pwsh -NoProfile`, `bash -c`), so the appended entries survive into agent shell commands.

## Configuration

The shell reads `%LOCALAPPDATA%\ai.deepseek.harness.desktop-tauri\config.toml`. Missing fields are optional; the file is created on first run.

```toml
workspace = 'C:\Users\you'
# dsh_home = 'C:\Users\you\.dsh'
# node_dir = 'C:\path\to\node'
# pnpm_dir = 'C:\path\to\pnpm'
```

`workspace` is the sidecar working directory. `dsh_home` is forwarded as `DSH_HOME`; omitting it uses the dsh default. `node_dir` and `pnpm_dir` override the bundled toolchain locations. The dedicated `desktop-tauri` profile is initialized from the shipped `web` template on first launch. Sidecar stderr is appended to `logs/sidecar.log` with token values redacted; stdout is parsed for the entry URL and never persisted.

## Known limitations

- Windows x64 only; the shell is unsigned unless Azure Trusted Signing credentials are configured, and is intended for self use.
- There is no automatic update feed, tray icon, account login, or multi-instance management. Import Runtime is the v1 runtime update mechanism.
- Restarting interrupts a running turn. Session logs stay durable, but the in-flight turn may be lost.
- The PyPI seed wheel can lag the current release; use Import Runtime for a locally built runtime.
- The `dsh web:` stdout line is a presentation contract. The shell waits up to 90 seconds, accepts only a loopback URL carrying a `token` parameter, and reports the stderr tail when startup fails.
- WebView2 is a system component. The bootstrapper needs network access on a machine that does not already have it.

## Measurements

- Installer (0.2.3-alpha.4): 103.9 MB (`DeepSeek Harness_0.2.3-alpha.4_x64-setup.exe`, 108,979,614 bytes).
- Installed footprint: 246.0 MB (257,930,686 bytes).

- Runtime update payload: 143.8 MB (`dsh.exe`, 150,744,064 bytes) plus 5.2 MB (`dsh-rg.exe`, 5,429,760 bytes); an import copies both into `runtimes/<version>/`.
- Seed runtime: 0.2.3-alpha.4 from the `runtime-v0.2.3-alpha.4` release asset; `--version` prints `0.2.3-alpha.4` and the URL line is `dsh web: http://127.0.0.1:<port>/?token=<token>`.
- Agent-shell PATH spike: `node --version`, `npm --version`, `npx --version`, and `pnpm --version` resolve from the bundled directories with no system Node on `PATH`; no installer-managed user PATH entry is needed.

## License

MIT. See [LICENSE](LICENSE).
