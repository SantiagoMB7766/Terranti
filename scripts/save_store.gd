extends RefCounted

const PATH = "user://saves/dynasty.json"
const MAX_BYTES = 8000000
static var last_error = ""
const SUFFIXES=["",".tmp",".bak",".bak2",".bak.tmp",".bak2.tmp"]

static func slot_path(slot: int, directory: String="user://saves") -> String:
	return directory.path_join("dynasty.json" if slot<=1 else "dynasty_%d.json" % clampi(slot,2,3))

static func exists_slot(slot: int) -> bool:
	return exists_path(slot_path(slot)) or exists_path(autosave_path(slot))

static func exists() -> bool:
	return exists_path(PATH)

static func exists_path(path: String) -> bool:
	for suffix in SUFFIXES:
		if FileAccess.file_exists(path+suffix):return true
	return false

static func _read_json(path: String):
	if not FileAccess.file_exists(path):return null
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>MAX_BYTES:return null
	var json=JSON.new()
	if json.parse(file.get_as_text())!=OK:return null
	return json.data

static func _valid_file(simulation, path: String) -> bool:
	return simulation.validate(_read_json(path))

static func _replace(source: String, destination: String) -> bool:
	# Windows may reject renaming onto an existing file. The caller must retain a valid copy elsewhere.
	var full=ProjectSettings.globalize_path(destination)
	if FileAccess.file_exists(destination) and DirAccess.remove_absolute(full)!=OK:return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(source),full)==OK

# Publish only a previously validated temporary file. Keep the current
# primary and its predecessor when possible, even after interrupted writes.
static func _publish_temp(simulation,path: String,full: String,live_valid: bool) -> bool:
	if live_valid:
		if _valid_file(simulation,path+".bak"):
			if DirAccess.copy_absolute(full+".bak",full+".bak2.tmp")!=OK or not _valid_file(simulation,path+".bak2.tmp") or not _replace(path+".bak2.tmp",path+".bak2"):
				last_error="No se pudo conservar la segunda copia.";return false
		if DirAccess.copy_absolute(full,full+".bak.tmp")!=OK or not _valid_file(simulation,path+".bak.tmp") or not _replace(path+".bak.tmp",path+".bak"):
			last_error="No se pudo conservar la copia anterior.";return false
	if not _replace(path+".tmp",path):
		last_error="No se pudo publicar el guardado. El archivo temporal y las copias siguen disponibles.";return false
	return true

static func save_state(simulation, path: String = PATH) -> bool:
	last_error=""
	if simulation.s.is_empty() or not simulation.validate(simulation.s):last_error="La partida no superó la validación.";return false
	var full=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(full.get_base_dir())!=OK:last_error="No se pudo crear la carpeta de guardados.";return false
	# A newer valid interrupted write must become the previous save, not
	# be overwritten by the next write. Avoid rereading the primary during
	# normal publication and release parsed snapshots before serialization.
	var live=_read_json(path)
	var live_valid=simulation.validate(live)
	var live_time=float(live.get("saved_at",0)) if live_valid else 0.0
	live=null
	var temporary=_read_json(path+".tmp")
	var recover=simulation.validate(temporary) and (not live_valid or float(temporary.get("saved_at",0))>live_time)
	temporary=null
	# Retain the established independent second-copy guarantee for a sole
	# recoverable file before any promotion or overwrite.
	if not live_valid and not _valid_file(simulation,path+".bak") and not _valid_file(simulation,path+".bak2"):
		for suffix in [".tmp",".bak.tmp",".bak2.tmp"]:
			if _valid_file(simulation,path+suffix):
				if DirAccess.copy_absolute(full+suffix,full+".bak2")!=OK or not _valid_file(simulation,path+".bak2"):
					last_error="No se pudo proteger el guardado recuperado.";return false
				break
	if recover:
		if not _publish_temp(simulation,path,full,live_valid):return false
		live_valid=true
	simulation.s.rng=str(simulation.rng.state)
	simulation.s.saved_at=Time.get_unix_time_from_system()
	var payload=JSON.stringify(simulation.s,"",true,true)
	if payload.to_utf8_buffer().size()>MAX_BYTES:last_error="El guardado supera el tamaño máximo.";return false
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file==null:last_error="No se pudo abrir el archivo temporal.";return false
	file.store_string(payload);file.flush()
	var write_error=file.get_error()
	file.close()
	if write_error!=OK or not _valid_file(simulation,path+".tmp"):last_error="No se pudo verificar el guardado temporal.";return false
	return _publish_temp(simulation,path,full,live_valid)

# Inspect the live file and an interrupted write first. Backups are only
# consulted when neither is usable. Equal timestamps preserve priority order.
static func _candidate(simulation, path: String) -> Dictionary:
	var best={}
	for group in [["",".tmp"],[".bak.tmp",".bak",".bak2.tmp",".bak2"]]:
		for suffix in group:
			var data=_read_json(path+suffix)
			if not simulation.validate(data):continue
			if best.is_empty() or float(data.get("saved_at",0))>float(best.data.get("saved_at",0)):
				best={"data":data,"path":path+suffix,"recovered":suffix!=""}
		if not best.is_empty():break
	return best

static func _restore_candidate(simulation, candidate: Dictionary) -> bool:
	last_error=""
	if candidate.is_empty() or not simulation.restore(candidate.data):
		last_error="No se encontró un guardado válido. No se ha modificado ningún archivo."
		return false
	if candidate.recovered:last_error="Se ha recuperado un guardado alternativo."
	return true

static func load_state(simulation, path: String = PATH) -> bool:
	return _restore_candidate(simulation,_candidate(simulation,path))

static func autosave_path(slot: int, directory: String="user://saves") -> String:
	return slot_path(slot,directory).trim_suffix(".json")+"_auto.json"

static func _slot_candidate(simulation, slot: int, directory: String) -> Dictionary:
	var manual=_candidate(simulation,slot_path(slot,directory))
	var auto=_candidate(simulation,autosave_path(slot,directory))
	if not auto.is_empty() and (manual.is_empty() or float(auto.data.get("saved_at",0))>float(manual.data.get("saved_at",0))):return auto
	return manual

static func load_slot(simulation, slot: int, directory: String="user://saves") -> bool:
	return _restore_candidate(simulation,_slot_candidate(simulation,slot,directory))

static func _summary(candidate: Dictionary) -> Dictionary:
	if candidate.is_empty():return {}
	var data=candidate.data
	return {"clan":str(data.clan),"month":int(data.month),"chapter":int(data.chapter),"saved_at":int(data.get("saved_at",0)),"recovered":candidate.recovered,"path":candidate.path}

static func summary(simulation, path: String) -> Dictionary:
	return _summary(_candidate(simulation,path))

static func slot_summary(simulation, slot: int, directory: String="user://saves") -> Dictionary:
	return _summary(_slot_candidate(simulation,slot,directory))

# An explicit backup selection must never silently open a different story.
static func file_summary(simulation, path: String) -> Dictionary:
	var data=_read_json(path)
	if not simulation.validate(data):return {}
	return _summary({"data":data,"path":path,"recovered":true})

static func load_file(simulation, path: String) -> bool:
	var data=_read_json(path)
	if not simulation.validate(data):return _restore_candidate(simulation,{})
	return _restore_candidate(simulation,{"data":data,"path":path,"recovered":true})

static func delete_slot(slot: int, directory: String="user://saves") -> bool:
	last_error=""
	if slot not in [1,2,3]:last_error="Ranura desconocida.";return false
	var stem="dynasty" if slot==1 else "dynasty_"+str(slot)
	for name in [stem+".json",stem+"_auto.json"]:
		for suffix in SUFFIXES:
			var path=directory.path_join(name+suffix)
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(path))!=OK:
				last_error="No se pudo borrar uno de los archivos de esta historia.";return false
	return true

# Destructive playtest resets are opt-in and never available in exported builds.
static func playtest_reset_requested(args: PackedStringArray,smoke: bool,editor: bool) -> bool:
	return editor and not smoke and "--reset-playtest" in args and "--keep-saves" not in args

# Only the three known slots are affected by an explicit playtest reset.
static func reset_playtest(directory: String="user://saves") -> bool:
	var failed=false
	for slot in [1,2,3]:
		if not delete_slot(slot,directory):failed=true
	if failed:last_error="No se pudieron borrar todos los guardados de prueba."
	return not failed

static func requested_reset(directory: String="user://saves",marker: String="user://slot1-reset-016.done") -> bool:
	# Santi explicitly requested deleting slot one. An independent marker prevents
	# another deletion if older game versions rewrite preferences.cfg afterwards.
	if FileAccess.file_exists(marker):return true
	var file=FileAccess.open(marker,FileAccess.WRITE)
	if file==null:last_error="No se pudo registrar el borrado solicitado.";return false
	# Record the consumed request first: an interrupted deletion must never erase
	# a newly created story on a later launch. Remaining old files can be deleted manually.
	file.store_string("Slot 1 reset requested once for alpha 0.16.\n");file.flush()
	var error=file.get_error();file.close()
	if error!=OK:last_error="No se pudo registrar el borrado solicitado.";return false
	return delete_slot(1,directory)
