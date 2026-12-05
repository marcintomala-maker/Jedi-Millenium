# Smart App Control (SAC) and mods: research notes

Date: 2026-12-05. Web research only. Nothing was tested on Smoko Wirufka.
Labels: **[Fact]** = stated by the cited source. **[Inference]** = my reading, not stated anywhere. **[Unknown]** = could not find out.

## 1. What SAC checks

- **[Fact]** SAC checks *all* code loaded by the Windows loader and script engines (DLLs, scripts), not just the EXE you double-click. A signed EXE does not let unsigned DLLs through: "a signed stub installer that drops unsigned code won't pass." Source: Eric Lawrence (ex-Microsoft), [Smart App Control, Apr 2026](https://textslashplain.com/2026/04/28/smart-app-control/).
- **[Fact]** Order of checks: first Microsoft's cloud (Intelligent Security Graph). If the cloud says "safe", it runs. If the cloud has no confident answer, SAC checks for a valid signature. Unsigned or invalid signature = blocked. Source: [Microsoft SAC FAQ](https://support.microsoft.com/kb/5008908).
- **[Fact]** Signatures must chain to a root in Microsoft's Trusted Root Program. Self-signed certs or roots added by the user/admin do *not* count. Source: [Lawrence](https://textslashplain.com/2026/04/28/smart-app-control/).
- **[Fact]** No per-app exception or allow list exists. Options are: signed file, or SAC off. Source: [Microsoft SAC FAQ](https://support.microsoft.com/kb/5008908).
- **[Fact]** SAC can now be turned back on after being turned off (Windows 11 25H2 / Windows Security app update, April 2026), no reinstall needed. Sources: [Microsoft SAC FAQ](https://support.microsoft.com/kb/5008908), [Lawrence](https://textslashplain.com/2026/04/28/smart-app-control/).
- **[Fact]** When a DLL is blocked, the rest of the app may keep running and only that part fails. Source: [Microsoft: "SAC has blocked part of this app"](https://support.microsoft.com/en-US/Windows/Security/Threat-Malware-Protection/smart-app-control-has-blocked-part-of-this-app).

## 2. Real reports

- Battle.net: unsigned `Qt5Gui.dll` loaded by the signed `Battle.net.exe` was blocked (Oct 2023). [Blizzard forum](https://us.forums.blizzard.com/en/blizzard/t/unsigned-dlls-blocked-by-windows-smart-app-control/47391)
- Also Titanfall 2 DLLs, Grim Dawn, MSFS `CoherentGTCore.dll`, Anki `.pyd` files, Cubase DLLs: [EA forum](https://forums.ea.com/discussions/titanfall-franchise-discussion-en/titanfall-2-wont-launch-%E2%80%93-windows-11-smart-app-control-blocks-dlls-3077/13789799), [Crate forum](https://forums.crateentertainment.com/t/bug-report-grim-dawn-launch-blocked-by-windows-smart-app-control-0x11c7/154005), [MSFS forum](https://forums.flightsimulator.com/t/coherentgtcore-dll-blocked-by-smart-app-control/755051), [Anki forum](https://forums.ankiweb.net/t/anki-26-09-3-crashes-on-windows-11-smart-app-control-blocks-pyd-files/74155.md), [Steinberg forum](https://forums.steinberg.net/t/smart-app-control-blocks-cubase-15-dll-files/1043404.md).
- **Signed but still blocked:** a publisher who signs all EXE/DLL files reported blocks on 25H2 (Feb 2026); unresolved, one reply blames low cloud reputation. [Microsoft Q&A](https://learn.microsoft.com/en-us/answers/questions/5791210/application-signed-and-blocked-by-smart-app-contro)
- Power users mostly just turn SAC off. [ElevenForum thread](https://www.elevenforum.com/t/increasingly-aggressive-smart-app-control.43084/latest), [troublegrid guide](https://troublegrid.com/fix/smart-app-control-blocking-game-windows-11) ("no per-app allowlist you can edit").
- **[Unknown]** I found no report specifically about OpenJK and SAC, either way.

## 3. So how do "tons of mods" work?

- **[Inference]** Mostly they don't solve it. Mod communities (ReShade, script extenders, DLL loaders) ship unsigned DLLs, and their users run with SAC off. Many PCs never had SAC on: it starts in evaluation mode and Windows switches it off on PCs it thinks are poor candidates (Lawrence). Very popular files may also pass via cloud reputation because millions of people run the exact same file.
- **[Inference]** Data-only mods are not affected. Maps, models, sounds and scripts inside `.pk3` are read by the game as data, not loaded by the Windows loader, so SAC never sees them. JA's own `.qvm` game code is also run inside the engine, not by Windows. Exception: JA multiplayer mods that ship a `.dll` inside a pk3 (the game extracts and loads it) are code and would be checked.
- **[Fact]** OpenJK's Windows builds on GitHub (latest 29 Sep 2026) show no mention of code signing. [OpenJK releases](https://github.com/JACoders/OpenJK/releases). **[Inference]** They are unsigned and not popular enough to have cloud reputation, so with SAC ON they will probably be blocked. Must be tested on the real PC.
- **[Fact]** Compiling the code yourself doesn't help: locally built EXEs are blocked too. [Microsoft Tech Community](https://techcommunity.microsoft.com/discussions/windows-security/windows-security-smart-control-is-blocking-my-cpp-and-exe-files-and-how-to-fix-t/4561964)

## 4. Code signing options for an individual in Poland

| Option | Cost | Works for a private person in Poland? | Notes |
|---|---|---|---|
| **Certum Open Source Code Signing (cloud, SimplySign)** | €49 (shop price seen 2026-12-05) | **Yes**, issued to a natural person, for open-source projects | Polish CA. Cloud key + phone app, no USB token. Max 5,000 signatures/month. Validity period not shown on the page. [Certum shop](https://shop.certum.eu/open-source-code-signing-on-simplysign.html). **[Unknown]** I did not verify myself that Certum is in Microsoft's Trusted Root Program (I believe it is, but not checked). |
| Azure Artifact Signing (ex Trusted Signing) | ~$9.99/month | **No** for individuals (US/Canada only). Yes for EU *organizations*. | EU individual onboarding "will be made available", no date. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options), [GitHub issue #81](https://github.com/Azure/artifact-signing-action/issues/81) |
| SignPath Foundation (free for OSS) | Free | Maybe | Requires OSI license for all components, no proprietary parts, an already-released project with "verifiable reputation", and a team approval process. A launcher that uses the player's own game files is not addressed; would need to ask them. [SignPath terms](https://signpath.org/terms) |
| Commercial OV cert (DigiCert, Sectigo, ...) | $150-300/yr | Yes | Same reputation behaviour as Artifact Signing. [Microsoft Learn](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options) |
| EV cert | $400+/yr | Yes | No longer gives instant trust (since 2024). Not worth the extra. |
| Self-signed | Free | n/a | Does not count for SAC. |

## 5. Recommendation

1. **Keep content as data wherever possible** (pk3 / qvm / cfg). That part should not need signing at all. Test once to confirm.
2. **Every EXE and DLL we ship (launcher + OpenJK build) must be signed**, every file, not just the EXE. Cheapest realistic route for Marcin: **Certum Open Source Code Signing, €49**, applied for as a private person with the public GPL repo as proof. Ask Certum to confirm Microsoft-trusted chain before paying.
3. **Expect a risk even when signed:** a brand-new signature may still be blocked until it builds cloud reputation (one unresolved 2026 report). Plan a real test on Smoko Wirufka with SAC ON, and check Event Viewer > CodeIntegrity > Operational (events 3076/3077) if anything is blocked.
4. **Fallback for friends:** a plain-language note telling them SAC can be switched off and, since April 2026, back on again. Not ideal, but it is what most mod users do.
5. Optional, untested: submit signed files to Microsoft's Security Intelligence portal to speed up reputation (suggested in the Q&A thread, not confirmed by Microsoft for SAC).
