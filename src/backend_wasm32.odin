#+build js
package adugo

foreign import odin_env "odin_env"
import "core:time"

Font  :: struct {}
Sound :: distinct i32
Music :: distinct i32

@(default_calling_convention="contextless")
foreign odin_env {
	init_window       :: proc(w, h: i32, s: cstring) ---
	js_clear_background  :: proc(r, g, b, a: u32) ---
	js_draw_rect         :: proc(x, y, w, h: f32, r, g, b, a: u32) ---
	js_draw_rect_lines   :: proc(x, y, w, h, thickness: f32, r, g, b, a: u32) ---
	js_draw_triangle     :: proc(ax, ay, bx, by, cx, cy: f32, r, g, b, a: u32) ---
	js_draw_circle       :: proc(x, y, radius: f32, r, g, b, a: u32) ---
	js_draw_ring         :: proc(x, y, inner, outer: f32, r, g, b, a: u32) ---
	js_draw_line         :: proc(ax, ay, bx, by, thickness: f32, r, g, b, a: u32) ---
	js_draw_text         :: proc(text: cstring, x, y, size: f32, r, g, b, a: u32) ---
	js_measure_text      :: proc(text: cstring, size: f32) -> f32 ---
	js_load_font         :: proc(ptr: rawptr, len: i32) ---
	js_load_music        :: proc(ptr: rawptr, len: i32) ---
	js_load_sound        :: proc(ptr: rawptr, len: i32) -> i32 ---
	unload_sound         :: proc(s: Sound) ---
	js_unload_sound      :: proc(id: i32) ---
	js_play_music        :: proc() ---
	play_sound           :: proc(s: Sound) ---
	set_music_volume     :: proc(volume: f32, m: Music) ---
	set_sound_volume     :: proc(volume: f32, s: Sound) ---
	js_mouse_x           :: proc() -> f32 ---
	js_mouse_y           :: proc() -> f32 ---
	mouse_down           :: proc() -> bool ---
	mouse_up             :: proc() -> bool ---
	mouse_pressed        :: proc() -> bool ---
	mute_pressed         :: proc() -> bool ---
	screen_width         :: proc() -> i32 ---
	screen_height        :: proc() -> i32 ---
	time_now             :: proc() -> i64 ---
}

// init_window         :: proc(w, h: i32, _: cstring) { js_init_window(w, h) }
close_window        :: proc() {}
window_should_close :: proc() -> bool { return false }
begin_drawing       :: proc() {}
end_drawing         :: proc() {}

clear_background :: proc(c: [4]u8) { js_clear_background(u32(c.r), u32(c.g), u32(c.b), u32(c.a)) }

draw_rect :: proc(pos, size: [2]f32, c: [4]u8) {
	js_draw_rect(pos.x, pos.y, size.x, size.y, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

draw_rect_lines :: proc(pos, size: [2]f32, thickness: f32, c: [4]u8) {
	js_draw_rect_lines(pos.x, pos.y, size.x, size.y, thickness, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

draw_triangle :: proc(a, b, c: [2]f32, col: [4]u8) {
	js_draw_triangle(a.x, a.y, b.x, b.y, c.x, c.y, u32(col.r), u32(col.g), u32(col.b), u32(col.a))
}

draw_circle :: proc(center: [2]f32, radius: f32, c: [4]u8) {
	js_draw_circle(center.x, center.y, radius, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

draw_ring :: proc(center: [2]f32, inner, outer: f32, c: [4]u8) {
	js_draw_ring(center.x, center.y, inner, outer, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

draw_line :: proc(a, b: [2]f32, thickness: f32, c: [4]u8) {
	js_draw_line(a.x, a.y, b.x, b.y, thickness, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

load_font :: proc(data: []byte, _: i32, _: string) -> Font {
	js_load_font(raw_data(data), i32(len(data)))
	return {}
}

unload_font :: proc(_: Font) {}

draw_text :: proc(text: cstring, pos: [2]f32, size: f32, c: [4]u8, f: Font) {
	js_draw_text(text, pos.x, pos.y, size, u32(c.r), u32(c.g), u32(c.b), u32(c.a))
}

measure_text :: proc(text: cstring, size: f32, _: Font) -> [2]f32 {
	return {js_measure_text(text, size), size}
}
init_audio   :: proc() {}
close_audio  :: proc() {}

read_configs   :: proc() -> bool { return false }

load_music   :: proc(data: []byte) -> Music {
	js_load_music(raw_data(data), i32(len(data)))
	return 0
}
load_sound   :: proc(data: []byte) -> Sound {
	return Sound(js_load_sound(raw_data(data), i32(len(data))))
}
play_music     :: proc(_: Music) { js_play_music() }
unload_music   :: proc(_: Music) {}
update_music   :: proc(_: Music) {}
mouse_position :: proc() -> [2]f32 { return {js_mouse_x(), js_mouse_y()} }

ai_start  :: proc(job: ^AI_Job) { ai_proc(job) }
ai_finish :: proc() {}
ai_done   :: proc() -> bool { return true }
