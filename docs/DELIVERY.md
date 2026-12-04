# Delivery checklist (every change)

1. Build the mod from the repo.
2. Test in the Linux/Xvfb harness; screenshot every UI change and look at it.
3. Rebuild the release folder and zip with the repo's dist script.
4. Copy both to `/mnt/user-data/outputs/...`, wait ~15 s, commit to the PC:
   - `C:\Users\marci\Desktop\<Mod>\` (folder)
   - `C:\Users\marci\Desktop\<Mod>-v1.0.zip`
5. Stage the delivered files back and compare md5 with the build.
6. Commit + push to the mod's repo (feature branch; merge after Marcin confirms).
7. Update `CHANGELOG.md`, and `DECISIONS.md` if something was decided.
8. Report: what changed, what was tested and how, what is untested.
