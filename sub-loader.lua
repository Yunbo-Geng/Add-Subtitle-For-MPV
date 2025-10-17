local settings = {

  -- #### FUNCTIONALITY SETTINGS

  --navigation keybindings force override only while playlist is visible
  --if "no" then you can display the playlist by any of the navigation keys
  dynamic_binds = true,

  -- to bind multiple keys separate them by a space
  key_moveup = "UP",
  key_movedown = "DOWN",
  key_movepageup = "PGUP",
  key_movepagedown = "PGDWN",
  key_movebegin = "HOME",
  key_moveend = "END",
  key_selectfile = "RIGHT",
  key_unselectfile = "LEFT",
  key_playfile = "ENTER",
  key_removefile = "BS",
  key_closeplaylist = "ESC",


  --####  VISUAL SETTINGS


  --osd timeout on inactivity, with high value on this open_toggles is good to be true
  playlist_display_timeout = 5,

  --amount of entries to show before slicing. Optimal value depends on font/video size etc.
  showamount = 16,

  --font size scales by window, if false requires larger font and padding sizes
  scale_playlist_by_window=true,
  --playlist ass style overrides inside curly brackets, \keyvalue is one field, extra \ for escape in lua
  --example {\\fnUbuntu\\fs10\\b0\\bord1} equals: font=Ubuntu, size=10, bold=no, border=1
  --read http://docs.aegisub.org/3.2/ASS_Tags/ for reference of tags
  --undeclared tags will use default osd settings
  --these styles will be used for the whole playlist
  style_ass_tags = "{\\fn宋体\\fs10\\b0\\bord1}",
  --paddings from top left corner
  text_padding_x = 10,
  text_padding_y = 30,


  --slice long filenames, and how many chars to show
  slice_longfilenames = false,
  slice_longfilenames_amount = 70,
  --these styles will be used for the header
  playlist_header = "{\\fn黑体\\fs11\\b0\\bord1\\3c&H000000\\1c&Hffffff}",

  normal_file = "{\\b1\\i0\\3c&H000000\\1c&Hffffff}○ ",
  selected_file = "{\\b0\\i1\\3c&H008000\\1c&H00ffff}● ",
  selected_dir = "{\\b0\\i1\\3c&H008000\\1c&H00ffff}▶ ",
  normal_dir = "{\\b1\\i0\\3c&H000000\\1c&Hffffff}▷",


  -- what to show when playlist is truncated
  playlist_sliced_prefix = "▲",
  playlist_sliced_suffix = "▼"

}

function Set (t)
    local set = {}
    for _, v in pairs(t) do set[v] = true end
    return set
end

EXTENSIONS = Set {
    'ass', 'srt'
}
local tmp_path = 'C:/Program Files/mpv/tmp/sub-loader'


local cursor_dir = nil
local cursor_filename = nil
local playlist = {}
local utils = require 'mp.utils'
local dir_end_pos = 0
local playlist = {}
local pos = 0
local plen = 0
local assdraw = require("mp.assdraw")

table.filter = function(t, iter)
    for i = #t, 1, -1 do
        if not iter(t[i]) then
            table.remove(t, i)
        end
    end
end

function hash(str)
  local reasult = 1  
  for i=1,string.len(str),1 do
    reasult = (reasult * string.byte(str,i)) % 10007 + 1
  end
  return reasult
end

function add_sub(path)
  if not path then return end
  mp.commandv("sub-add", path)
end

function get_extension(path)
    match = string.match(path, "%.([^%.]+)$" )
    if match == nil then
        return "nomatch"
    else
        return match
    end
end

function refresh_globals()
  pos = 1
  playlist = {}

  local files = utils.readdir(cursor_dir, "files") 
  local dir = utils.readdir(cursor_dir, "dirs")
  if not files then
    files = {}
  end
  if not dir then
    dir = {}
  end

  table.filter(files, function(v,k)
        local ext = get_extension(v)
        if ext == nil then
            return false
        end
        return EXTENSIONS[string.lower(ext)]
    end)

  dir_end_pos = 0
  if #dir > 0 then
    for i=1,#dir,1 do
      playlist[i] = dir[i]
    end
    dir_end_pos = #dir
  end
  if #files > 0 then
    for i=dir_end_pos+1,dir_end_pos+#files,1 do
      playlist[i] = files[i-dir_end_pos]
    end
  end
  plen = #playlist
end

function parse_filename_by_index(index)
  local template = settings.normal_file

  if index == pos then
    if index <= dir_end_pos then
        template = settings.selected_dir
    else
      template = settings.selected_file
    end
  else
    if index <=dir_end_pos then
      template = settings.normal_dir
    else
      template = settings.normal_file
    end
  end
  return template..playlist[index]
end

function draw_playlist()
  local ass = assdraw.ass_new()
  ass:pos(settings.text_padding_x, settings.text_padding_y)
  ass:new_event()
  ass:append(settings.playlist_header.."Playing : "..cursor_filename.."\\N")
  ass:append(settings.style_ass_tags)
  
  local start = pos - math.floor(settings.showamount/2)
  local showall = false
  local showrest = false
  if start<1 then start=1 end
  if plen <= settings.showamount then
    start=1
    showall=true
  end
  if start > math.max(plen-settings.showamount-1, 1) then
    start=plen-settings.showamount
    showrest=true
  end
  if start > 1 and not showall then ass:append(settings.playlist_sliced_prefix.."\\N") end
  for index=start,start+settings.showamount,1 do
    if plen == 0 then
      ass:append("nil")
      break
    end
    

    ass:append(parse_filename_by_index(index).."\\N")
    if index == plen then break end
    if index == start+settings.showamount and not showall and not showrest then
      ass:append(settings.playlist_sliced_suffix)
    end
  end
  local w, h = mp.get_osd_size()
  if settings.scale_playlist_by_window then w,h = 0, 0 end
  mp.set_osd_ass(w, h, ass.text)
end

function moveup()
  if plen == 0 then return end
  if pos~=1 then
    pos = pos-1
  else
    pos = plen 
  end
  showpath()
end

function movedown()
  if plen == 0 then return end
  if pos ~= plen  then
    pos = pos + 1
  else
    pos = 1
  end
  showpath()
end

function movepageup()
  if plen == 0 or pos == 0 then return end
  pos = pos - settings.showamount
  if pos < 0 then pos = 1 end
  showpath()
end

function movepagedown()
  if plen == 0 or pos == plen then return end
  pos = pos + settings.showamount
  if pos >= plen then pos = plen end
  showpath()
end

function movebegin()
  if plen == 0 or pos == 1 then return end
  cursor = 1
  showpath()
end

function moveend()
  if plen == 0 or pos == plen then return end
  pos = plen
  showpath()
end

function unselectfile()
mp.commandv("print-text"," join path 1")
  cursor_dir = utils.join_path(cursor_dir, "..")
  playlist_visible = false
  showpath()
end

function playfile()
  if plen == 0 then return end
  if pos <= dir_end_pos then
    cursor_dir = utils.join_path(cursor_dir, playlist[pos])
    playlist_visible = false
    showpath(cursor_dir)
  else
    local ass_path = utils.join_path(cursor_dir, playlist[pos])
    add_sub(ass_path)
    local path = mp.get_property("path")
    local cache_name = tostring(hash(path))
    local f = io.open(utils.join_path(tmp_path,cache_name), "a+")
    local line = f:read()
    while line do
      if line == ass_path then 
        ass_path = nil
        break 
      end
      line = f:read()
    end
    if ass_path then
      f:write(ass_path)
      f:write("\n")
    end
    f:close()
    playlist_visible = false
    remove_keybinds()
  end
end

function bind_keys(keys, name, func, opts)
  if not keys then
    mp.add_forced_key_binding(keys, name, func, opts)
    return
  end
  local i = 1
  for key in keys:gmatch("[^%s]+") do
    local prefix = i == 1 and '' or i
    mp.add_forced_key_binding(key, name..prefix, func, opts)
    i = i + 1
  end
end

function unbind_keys(keys, name)
  if not keys then
    mp.remove_key_binding(name)
    return
  end
  local i = 1
  for key in keys:gmatch("[^%s]+") do
    local prefix = i == 1 and '' or i
    mp.remove_key_binding(name..prefix)
    i = i + 1
  end
end

function add_keybinds()
  bind_keys(settings.key_moveup, 'moveup', moveup, "repeatable")
  bind_keys(settings.key_movedown, 'movedown', movedown, "repeatable")
  bind_keys(settings.key_movepageup, 'movepageup', movepageup, "repeatable")
  bind_keys(settings.key_movepagedown, 'movepagedown', movepagedown, "repeatable")
  bind_keys(settings.key_movebegin, 'movebegin', movebegin, "repeatable")
  bind_keys(settings.key_moveend, 'moveend', moveend, "repeatable")
  bind_keys(settings.key_selectfile, 'selectfile', playfile)
  bind_keys(settings.key_unselectfile, 'unselectfile', unselectfile)
  bind_keys(settings.key_playfile, 'playfile', playfile)
  bind_keys(settings.key_closeplaylist, 'closeplaylist', remove_keybinds)
end

function remove_keybinds()
  keybindstimer:kill()
  keybindstimer = mp.add_periodic_timer(settings.playlist_display_timeout, remove_keybinds)
  keybindstimer:kill()
  mp.set_osd_ass(0, 0, "")
  playlist_visible = false
  unbind_keys(settings.key_moveup, 'moveup')
  unbind_keys(settings.key_movedown, 'movedown')
  unbind_keys(settings.key_movepageup, 'movepageup')
  unbind_keys(settings.key_movepagedown, 'movepagedown')
  unbind_keys(settings.key_movebegin, 'movebegin')
  unbind_keys(settings.key_moveend, 'moveend')
  unbind_keys(settings.key_selectfile, 'selectfile')
  unbind_keys(settings.key_unselectfile, 'unselectfile')
  unbind_keys(settings.key_playfile, 'playfile')
  unbind_keys(settings.key_closeplaylist, 'closeplaylist')
end

function showpath()
  if not playlist_visible then
    refresh_globals()
    playlist_visible = true
  end

  draw_playlist()
  keybindstimer:kill()
  keybindstimer:resume()
end

function showfilelist()
  local path = mp.get_property("path")
  local dir, filename = utils.split_path(path)
  cursor_dir = dir
  cursor_filename = filename
  add_keybinds()
  showpath()
end

function read_sub()
  local path = mp.get_property("path")
  file_info = utils.file_info(utils.join_path(tmp_path,tostring(hash(path))))
  if not file_info then return end
  local f = io.open(utils.join_path(tmp_path,tostring(hash(path))),"r")
  local line = f:read()
  
  while line do
    pcall(add_sub,line)
    line = f:read()
  end
  f:close()
end

keybindstimer = mp.add_periodic_timer(settings.playlist_display_timeout, remove_keybinds)
keybindstimer:kill()
mp.add_key_binding("Ctrl+L", "showpath", showfilelist)
mp.register_event("file-loaded", read_sub)
