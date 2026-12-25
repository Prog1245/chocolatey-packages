# ProgDVB â€” Chocolatey packages

Chocolatey package sources for [ProgDVB](https://www.progdvb.com/progdvb.html),
published by the vendor (Prog).

| Package | Version | Edition | Architecture | Installer |
|---------|---------|---------|--------------|-----------|
| [`progdvb`](progdvb) | 7.80.5 | ProgDVB Free | x64 | `tools\ProgDVB7.80.5.x64.exe` |

## Layout

```
.
â”œâ”€ progdvb\
â”‚  â”œâ”€ progdvb.nuspec              package metadata (id, version, dependencies, ...)
â”‚  â””â”€ tools\
â”‚     â”œâ”€ ProgDVB7.80.5.x64.exe    official installer, embedded in the package
â”‚     â”œâ”€ chocolateyInstall.ps1    silent install + SHA256 self-check + WPF cleanup
â”‚     â”œâ”€ wpfskip.txt              legacy ProgTV2/WPF files removed after install
â”‚     â”œâ”€ LICENSE.txt              distribution permission + full EULA text
â”‚     â””â”€ VERIFICATION.txt         source, size and SHA256 of the binary
â”œâ”€ pack.ps1                       pack (choco) and optional push
â””â”€ .github\workflows\pack.yml     CI: packs on every push, publishes on version tags
```

## Building

```powershell
# from the repository root
.\pack.ps1
```

The script packs with `choco pack` when Chocolatey CLI is installed. If it is
not installed, the script downloads the official `chocolatey` package from the
community repository to `%TEMP%\chocolatey-pack` and runs `choco.exe` straight
from it (`pack` and `push` work without an installation). The result is
`progdvb.<version>.nupkg` in the repository root (or in `-OutputPath`).

Manual equivalent:

```powershell
choco pack .\progdvb\progdvb.nuspec --output-directory .
```

Plain `nuget.exe pack` cannot be used: the nuspec contains the
Chocolatey-specific `packageSourceUrl` element, which NuGet's schema
validation rejects.

## Local test

Run from an elevated PowerShell:

```powershell
choco install progdvb -s . -y
choco list --local-only progdvb
choco uninstall progdvb -y
```

What to check manually: the installer runs without windows or prompts,
shortcuts are created, the files from `wpfskip.txt` are absent from the
installation folder, `choco uninstall` removes the application through the
standard ProgDVB uninstaller (no `chocolateyUninstall.ps1` is needed because
the uninstaller is registered in Windows).

## Publishing

Either locally:

```powershell
# API key: https://community.chocolatey.org/account -> API Key
.\pack.ps1 -Push -ApiKey <API_KEY>
# or set CHOCO_API_KEY in the environment and just run: .\pack.ps1 -Push
```

or from CI: add the API key as the repository secret `CHOCO_API_KEY` and push a
tag `progdvb-v<version>` (for example `progdvb-v7.80.5`). The `pack` workflow
then builds the package and the `publish` job pushes it to
`https://push.chocolatey.org/`.

Every push and pull request also runs the `pack` job, which builds the package
and uploads it as the `nupkg` artifact.

## Package notes

- **Embedded binary.** The installer is shipped inside the package, with
  `LICENSE.txt` (vendor permission + EULA text) and `VERIFICATION.txt`
  (source, size, SHA256) as required for embedded binaries.
- **Checksums.** `chocolateyInstall.ps1` verifies the SHA256 of the embedded
  installer before running it; the same value is recorded in
  `VERIFICATION.txt`.
- **Silent install.** Inno Setup installer:
  `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-`, exit code `0`.
- **WPF cleanup.** The installer always installs the legacy ProgTV2/WPF
  components in silent mode. After installation `chocolateyInstall.ps1`
  removes the files listed in `tools\wpfskip.txt` (`ProgTV2.exe`,
  `OpenTK*.dll`, `Xamarin.Forms*.dll`, `System.ValueTuple.dll`), deletes the
  `ProgTV.lnk` shortcut and sets `InstallProgTV2=0` in `Installation.ini`.
- **64-bit only.** `chocolateyInstall.ps1` stops with a clear message on
  32-bit systems and when `--forcex86` is used. The 32-bit build is available
  on progdvb.com if a separate package is ever needed.
- **Dependency.** `dotnetfx [4.8,)` â€” ProgDVB needs .NET Framework 4.7.2 or
  newer.
- **License.** `licenseUrl` points to the published EULA:
  <https://www.progdvb.com/html/EULA_progdvb_freeware.html>.
- **Nuspec schema.** The package uses the `2013/05` nuspec schema; `nuget.exe`
  rejects `2015/06`, which is sometimes suggested in Chocolatey docs.
  Chocolatey CLI understands both.

## Updating the package

1. Put the new installer in `progdvb\tools\` and compute its hash:
   ```powershell
   Get-FileHash .\progdvb\tools\ProgDVB<version>.x64.exe -Algorithm SHA256
   ```
2. Update the version, file name, size and hash in:
   - `progdvb\progdvb.nuspec` (`version`, description if needed)
   - `progdvb\tools\chocolateyInstall.ps1` (file name and expected hash)
   - `progdvb\tools\VERIFICATION.txt` (file name, size, SHA256)
   - `progdvb\tools\LICENSE.txt` (installer file name)
   - `README.md` (package table)
3. Remove the old installer from `progdvb\tools\`; refresh `wpfskip.txt` if the
   exclusion list changed.
4. Pack: `.\pack.ps1`.
5. Commit, tag `progdvb-v<version>` and push (or push the package manually).

## Package source URL

<https://github.com/Prog1245/chocolatey-packages/tree/master/progdvb>
