#+build !js
package adugo

import rl "vendor:raylib"
import "core:strings"
import "core:os"
import "core:fmt"
import "core:time"

Font  :: rl.Font
Music :: rl.Music
Sound :: rl.Sound

init_window :: proc(w, h: i32, title: cstring) {
	rl.SetTargetFPS(60)
	rl.SetConfigFlags({.WINDOW_RESIZABLE, .MSAA_4X_HINT})
	rl.InitWindow(w, h, title)
}

close_window        :: proc() { rl.CloseWindow() }
begin_drawing       :: proc() { rl.BeginDrawing() }
end_drawing         :: proc() { rl.EndDrawing() }
window_should_close :: proc() -> bool { return rl.WindowShouldClose() }

screen_width  :: proc() -> i32 { return rl.GetScreenWidth() }
screen_height :: proc() -> i32 { return rl.GetScreenHeight() }

clear_background :: proc(c: [4]u8) { rl.ClearBackground(transmute(rl.Color)c) }

draw_rect :: proc(pos, size: [2]f32, c: [4]u8) {
	rl.DrawRectangleRec({pos.x, pos.y, size.x, size.y}, transmute(rl.Color)c)
}
draw_rect_lines :: proc(pos, size: [2]f32, thickness: f32, c: [4]u8) {
	rl.DrawRectangleLinesEx({pos.x, pos.y, size.x, size.y}, thickness, transmute(rl.Color)c)
}
draw_triangle :: proc(a, b, c: [2]f32, col: [4]u8) {
	rl.DrawTriangle(a, b, c, transmute(rl.Color)col)
}
draw_circle :: proc(center: [2]f32, radius: f32, c: [4]u8) {
	rl.DrawCircleV(center, radius, transmute(rl.Color)c)
}
draw_ring :: proc(center: [2]f32, inner, outer: f32, c: [4]u8) {
	rl.DrawRing(center, inner, outer, 0, 360, 0, transmute(rl.Color)c)
}
draw_line :: proc(a, b: [2]f32, thickness: f32, c: [4]u8) {
	rl.DrawLineEx(a, b, thickness, transmute(rl.Color)c)
}

load_font :: proc(data: []byte, size: i32, glyphs: string) -> Font {
	text := strings.clone_to_cstring(glyphs, context.temp_allocator)
	count: i32
	cps := rl.LoadCodepoints(text, &count)
	defer rl.UnloadCodepoints(cps)
	return rl.LoadFontFromMemory(".ttf", rawptr(raw_data(data)), i32(len(data)), size, cps, count)
}
unload_font :: proc(f: Font) { rl.UnloadFont(f) }

draw_text :: proc(text: cstring, pos: [2]f32, size: f32, c: [4]u8, f: Font) {
	rl.DrawTextEx(f, text, pos, size, 0, transmute(rl.Color)c)
}
measure_text :: proc(f: Font, text: cstring, size: f32) -> [2]f32 {
	return rl.MeasureTextEx(f, text, size, 0)
}

init_audio  :: proc() { rl.InitAudioDevice() }
close_audio :: proc() { rl.CloseAudioDevice() }
load_music  :: proc(data: []byte) -> Music {
	return rl.LoadMusicStreamFromMemory(".wav", rawptr(raw_data(data)), i32(len(data)))
}
load_sound :: proc(data: []byte) -> Sound {
    wave := rl.LoadWaveFromMemory(".wav", rawptr(raw_data(data)), cast(i32) len(data))
    sound := rl.LoadSoundFromWave(wave)
    rl.UnloadWave(wave)
    return sound
}
unload_music :: proc(m: Music) { rl.UnloadMusicStream(m) }
unload_sound :: proc(s: Sound) { rl.UnloadSound(s) }
play_music   :: proc(m: Music) { rl.PlayMusicStream(m) }
play_sound   :: proc(s: Sound) { rl.PlaySound(s) }
update_music :: proc(m: Music) { rl.UpdateMusicStream(m) }
set_music_volume :: proc(volume: f32, m: Music) {
    rl.SetMusicVolume(m, clamp(volume, 0.0, 1.0))
}
set_sound_volume :: proc(volume: f32, s: Sound) {
    rl.SetSoundVolume(s, clamp(volume, 0.0, 1.0))
}

mouse_position :: proc() -> [2]f32 { return rl.GetMousePosition() }
mouse_down     :: proc() -> bool   { return rl.IsMouseButtonDown(.LEFT) }
mouse_up       :: proc() -> bool   { return rl.IsMouseButtonUp(.LEFT) }
mouse_pressed  :: proc() -> bool   { return rl.IsMouseButtonPressed(.LEFT) }
mute_pressed   :: proc() -> bool   { return rl.IsKeyPressed(.M) }

update_configs :: proc() {
    @static frame: int
    frame += 1
    if frame % 15 != 1 do return

    stats, err := os.stat(CONFIG_PATH, context.temp_allocator)
    if err != nil {
        fmt.printf("File Error: %q: %v\n", CONFIG_PATH, err)
        return
    }

    @static last_modification: time.Time
    if stats.modification_time != last_modification {
        last_modification = stats.modification_time

        buf, err := os.read_entire_file_from_path(CONFIG_PATH, context.temp_allocator)
        if err != nil {
            fmt.printf("File Error: %q: %v\n", CONFIG_PATH, err)
            return
        }

        text := string(buf)

        for line in strings.split_lines_iterator(&text) {
            without_comment := strings.truncate_to_rune(line, '#')
            fields := strings.fields(without_comment, context.temp_allocator)
            if len(fields) == 0 do continue
            if len(fields) != 2 {
                fmt.printf("Config Error: Configs should have 2 values separated by spaces: a name and a number.\n")
                fmt.printf("              Found %v: ", len(fields))
                for field in fields do fmt.printf("%v ", field)
                fmt.println()
                continue
            }

            key, value := fields[0], fields[1]
            set_config(key, value)
        }

        ui.value[.BGM_Slider] = config.bgm_volume * 0.01
        ui.value[.SFX_Slider] = config.sfx_volume * 0.01
        ui.value[.AI_Slider]  = clamp(f32(config.ai_sleep) / 2000, 0.0, 1.0)
        ui.depth = cast(i8) clamp(config.minimax_depth, 0, CPU_MAX_DEPTH)

        rl.SetMusicVolume(ui.assets.bgm,         clamp(ui.value[.BGM_Slider], 0.0, 1.0))
        rl.SetSoundVolume(ui.assets.sfx_capture, clamp(ui.value[.SFX_Slider], 0.0, 1.0))
        rl.SetSoundVolume(ui.assets.sfx_move,    clamp(ui.value[.SFX_Slider], 0.0, 1.0))

        players[0] = config.jaguar_player
        players[1] = config.dog_player

        fmt.printf("INFO: Configs updated from %q\n", CONFIG_PATH)
    }
}

