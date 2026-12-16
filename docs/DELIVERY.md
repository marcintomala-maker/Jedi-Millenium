# Delivery checklist (every change)

1. Change the code in the repo (`Launcher/`, `Tools/`, later game data).
2. Rebuild the player folder: `Tools/make_dist.ps1` (writes
   `Desktop\Jedi Millennium`; `-Zip` also writes `Desktop\Jedi-Millennium.zip`).
3. Test on Marcin's PC with Smart App Control ON, the way a player starts it
   (the launcher or the Desktop shortcut). Look at every UI change (window
   capture or in-game `screenshot`; a screen capture of the fullscreen game
   shows a stale picture). Check the CodeIntegrity event log for blocks
   (events 3076/3077) when anything new runs.
4. Commit, push (GitHub Desktop), check with `git ls-remote`.
5. Update `CHANGELOG.md`, and `DECISIONS.md` if something was decided.
6. Report: what changed, what was tested and how, what is untested.
7. Delivering to Ania's or Marcin's PC: write the folder or zip with the
   bridge (device_commit_files) or as a download from the thread. The Godot
   build needs no "Unblock" step (its start window removes the mark); the
   `-NoGodot` build still does.
