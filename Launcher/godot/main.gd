# Jedi Millennium start window.
# 1. Shows a picture from the player's own Jedi Academy (read from their
#    assets pk3 at run time; no game art is shipped).
# 2. First start only: removes Windows' "downloaded from the internet" mark
#    from our folder (so nobody has to tick "Unblock" on the zip) and hides
#    "Jedi Millennium.pck" (Godot only finds it next to this program, so it
#    can't move into the Data folder).
# 3. Starts "Jedi Millennium Data\Jedi Millennium Launcher.cmd", then closes.
extends Control

const CMD := "Jedi Millennium Data/Jedi Millennium Launcher.cmd"
const SHORTCUT_NAME := "Jedi Millennium"
const PICTURES := ["levelshots/yavin2", "levelshots/t1_sour", "levelshots/kor1"]
const STEAM_GUESSES := [
	"C:/Program Files (x86)/Steam/steamapps/common/Jedi Academy/GameData",
	"C:/Program Files/Steam/steamapps/common/Jedi Academy/GameData",
	"C:/Steam/steamapps/common/Jedi Academy/GameData",
	"D:/Steam/steamapps/common/Jedi Academy/GameData",
	"D:/SteamLibrary/steamapps/common/Jedi Academy/GameData",
]

var base_dir := ""
var status: Label

func _ready() -> void:
	base_dir = OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor") and not FileAccess.file_exists(base_dir.path_join(CMD)):
		base_dir = ProjectSettings.globalize_path("res://")   # running from the editor while testing
	_set_icon()
	_build_window()
	await get_tree().process_frame
	await get_tree().process_frame   # let the window draw before the slow parts
	_run()

func _build_window() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tex := _game_picture()
	print("JM picture: ", tex != null)
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(pic)
	var shade := ColorRect.new()   # darker band at the bottom so the text reads well
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -150
	add_child(shade)
	var title := Label.new()
	title.text = "JEDI MILLENNIUM"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	title.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	title.offset_top = -140
	title.offset_bottom = -60
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	status = Label.new()
	status.text = "Starting..."
	status.add_theme_font_size_override("font_size", 22)
	status.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status.offset_top = -56
	status.offset_bottom = -20
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(status)

# Window and taskbar icon: Jedi Academy's lightsaber icon, taken from the
# player's own private game copy (Game\jasp.exe) and saved as a picture once.
func _set_icon() -> void:
	var game := base_dir.path_join("Jedi Millennium Data/Game")
	var png := game.path_join("jm_icon.png")
	if not FileAccess.file_exists(png) and FileAccess.file_exists(game.path_join("jasp.exe")):
		var ps := "Add-Type -AssemblyName System.Drawing; $i = [System.Drawing.Icon]::ExtractAssociatedIcon('%s'); $b = $i.ToBitmap(); $b.Save('%s', [System.Drawing.Imaging.ImageFormat]::Png)" % [game.path_join("jasp.exe").replace("/", "\\").replace("'", "''"), png.replace("/", "\\").replace("'", "''")]
		OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-EncodedCommand", Marshalls.raw_to_base64(ps.to_utf16_buffer())])
	if FileAccess.file_exists(png):
		var img := Image.load_from_file(png)
		if img:
			DisplayServer.set_icon(img)
			print("JM icon set")

# A loading picture from the player's own game files, or null.
func _game_picture() -> Texture2D:
	var ja := ""
	var saved := base_dir.path_join("Jedi Millennium Data/Game/japath.txt")
	if FileAccess.file_exists(saved):
		ja = FileAccess.get_file_as_string(saved).strip_edges().replace("\\", "/")
	var places: Array = []
	if ja != "":
		places.append(ja)
	places.append_array(STEAM_GUESSES)
	for gd in places:
		for i in 4:
			var pk: String = gd.path_join("base/assets%d.pk3" % i)
			if not FileAccess.file_exists(pk):
				continue
			var img := _picture_from_pk3(pk)
			if img:
				return ImageTexture.create_from_image(img)
	return null

func _picture_from_pk3(pk: String) -> Image:
	var z := ZIPReader.new()
	if z.open(pk) != OK:
		return null
	var names := {}
	for f in z.get_files():
		names[f.to_lower()] = f
	for p in PICTURES:
		for ext in [".jpg", ".tga", ".png"]:
			if names.has(p + ext):
				var data := z.read_file(names[p + ext])
				var img := Image.new()
				var err := ERR_FILE_UNRECOGNIZED
				match ext:
					".jpg": err = img.load_jpg_from_buffer(data)
					".tga": err = img.load_tga_from_buffer(data)
					".png": err = img.load_png_from_buffer(data)
				if err == OK:
					z.close()
					return img
	z.close()
	return null

func _run() -> void:
	var cmd := base_dir.path_join(CMD)
	if not FileAccess.file_exists(cmd):
		status.text = "Can't find \"%s\". Please unzip the whole download again." % CMD.get_file()
		await get_tree().create_timer(6.0).timeout
		get_tree().quit(1)
		return
	var data_dir := base_dir.path_join("Jedi Millennium Data")
	var marker := data_dir.path_join("unblocked.ok")
	if not FileAccess.file_exists(marker):
		status.text = "Getting ready (first start)..."
		await get_tree().process_frame
		_unblock(base_dir, OS.get_executable_path().get_basename() + ".pck")
		DirAccess.make_dir_recursive_absolute(data_dir)
		var f := FileAccess.open(marker, FileAccess.WRITE)
		if f:
			f.store_line("1")
			f.close()
	# read by Mod\shortcut.txt: the Desktop shortcut opens this window, not the .cmd
	OS.set_environment("JM_ENTRY", OS.get_executable_path())
	OS.set_environment("JM_LNKNAME", SHORTCUT_NAME)
	print("JM unblock done, starting ", cmd)
	var pid := OS.create_process("cmd.exe", ["/c", cmd.replace("/", "\\")], true)
	print("JM pid: ", pid)
	status.text = "May the Force be with you!" if pid > 0 else "Windows didn't let Jedi Millennium start."
	await get_tree().create_timer(2.0 if pid > 0 else 8.0).timeout
	get_tree().quit()

# Removes the "downloaded from the internet" mark from every file in our folder
# (Windows' own Unblock-File, run by Windows' own PowerShell), and hides our
# .pck so the folder shows only "Jedi Millennium", the README and the Data folder.
func _unblock(dir: String, pck: String) -> void:
	var ps := "Get-ChildItem -LiteralPath '%s' -Recurse -File | Unblock-File -ErrorAction SilentlyContinue; try { $p = Get-Item -LiteralPath '%s' -ErrorAction Stop; $p.Attributes = $p.Attributes -bor [IO.FileAttributes]::Hidden } catch { }" % [dir.replace("/", "\\").replace("'", "''"), pck.replace("/", "\\").replace("'", "''")]
	var enc := Marshalls.raw_to_base64(ps.to_utf16_buffer())
	OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-EncodedCommand", enc])
