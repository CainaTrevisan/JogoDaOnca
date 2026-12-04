let previous         = undefined;
let ctx              = undefined;
let audio_ctx        = undefined;
let wasm             = undefined;
let bgm              = undefined;
let music_gain       = undefined;
let last_key_pressed = undefined;
let music_started    = false;

let mouse_x = 0;
let mouse_y = 0;
let button_down    = false;
let button_pressed = false;

let next_sound_id = 1;
let music_volume = 1;
let sound_volume = 1;
const sounds = new Map();

const mem = () => wasm.instance.exports.memory.buffer;

function color_hex(r, g, b, a) {
  const h = (v) => v.toString(16).padStart(2, '0');
  return '#' + h(r) + h(g) + h(b) + h(a);
}

function cstring(ptr) {
  const bytes = new Uint8Array(mem());
  const end = bytes.indexOf(0, ptr);
  return new TextDecoder().decode(bytes.subarray(ptr, end === -1 ? bytes.length : end));
}

async function start_music() {
  if (music_started || !bgm) return;
  const ctx = audio_ctx;
  const src = audio_ctx.createBufferSource();
  music_gain = ctx.createGain();
  music_gain.gain.value = music_volume;
  src.buffer = bgm;
  src.loop = true;
  src.connect(music_gain);
  music_gain.connect(ctx.destination);
  await ctx.resume();
  src.start();
  music_started = true;
  document.removeEventListener("click", start_music);
}

function get_audio_context() {
  return audio_ctx ??= new AudioContext();
}

const imports = {
  "odin_env": {
    write: (fd, ptr, len) => {
      out[fd] += new TextDecoder().decode(new Uint8Array(mem(), ptr, len));
      let i;
      while ((i = out[fd].indexOf("\n")) >= 0) {
        (fd === 2 ? console.error : console.log)(out[fd].slice(0, i));
        out[fd] = out[fd].slice(i + 1);
      }
    },
    rand_bytes: () => {},

    init_window: (w, h) => {
      ctx.canvas.width  = w;
      ctx.canvas.height = h;
    },

    js_clear_background: (r, g, b, a) => {
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.fillRect(0, 0, ctx.canvas.width, ctx.canvas.height);
    },

    js_draw_rect: (x, y, w, h, r, g, b, a) => {
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.fillRect(x, y, w, h);
    },

    js_draw_rect_lines: (x, y, w, h, t, r, g, b, a) => {
      ctx.lineWidth = t;
      ctx.strokeStyle = color_hex(r, g, b, a);
      ctx.strokeRect(x + (t/2) + 1, y + (t/2)+1, w-t-1.5, h-t-1.5);
    },

    js_draw_triangle: (ax, ay, bx, by, cx, cy, r, g, b, a) => {
      ctx.beginPath();
      ctx.moveTo(ax, ay);
      ctx.lineTo(bx, by);
      ctx.lineTo(cx, cy);
      ctx.closePath();
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.fill();
    },

    js_draw_circle: (x, y, radius, r, g, b, a) => {
      ctx.beginPath();
      ctx.arc(x, y, radius, 0, 2 * Math.PI);
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.fill();
    },

    js_draw_ring: (x, y, inner, outer, r, g, b, a) => {
      ctx.beginPath();
      ctx.arc(x, y, outer, 0, 2 * Math.PI);
      ctx.moveTo(x + inner, y);
      ctx.arc(x, y, inner, 0, 2 * Math.PI);
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.fill("evenodd");
    },

    js_draw_line: (ax, ay, bx, by, thickness, r, g, b, a) => {
      ctx.beginPath();
      ctx.moveTo(ax, ay);
      ctx.lineTo(bx, by);
      ctx.lineWidth = thickness;
      ctx.strokeStyle = color_hex(r, g, b, a);
      ctx.stroke();
    },

    js_draw_text: (text_ptr, x, y, size, r, g, b, a) => {
      ctx.font = `${size}px CustomFont`;
      ctx.fillStyle = color_hex(r, g, b, a);
      ctx.textAlign = "left";
      ctx.textBaseline = "top";
      ctx.fillText(cstring(text_ptr), x, y);
    },

    js_measure_text: (text_ptr, size, res_ptr) => {
      ctx.font = `${size}px CustomFont`;
      return ctx.measureText(cstring(text_ptr)).width;
    },

    js_load_font: async (ptr, len) => {
      const bytes = new Uint8Array(mem(), ptr, len).slice();
      const font = new FontFace("CustomFont", bytes);
      await font.load();
      document.fonts.add(font);
    },

    js_load_music: async (ptr, len) => {
      const bytes = new Uint8Array(mem(), ptr, len).slice();
      audio_ctx = get_audio_context();
      bgm = await audio_ctx.decodeAudioData(bytes.buffer);
      document.addEventListener("click", start_music);
    },

    js_load_sound: (ptr, len) => {
      const bytes = new Uint8Array(mem(), ptr, len).slice();
      const id = next_sound_id++;
      get_audio_context().decodeAudioData(bytes.buffer)
        .then((buffer) => sounds.set(id, buffer))
        .catch((e) => console.error("sound decode failed", e));
      return id;
    },

    play_sound: async (id) => {
      const buffer = sounds.get(id);
      if (!buffer) return;

      const ctx = audio_ctx;
      if (ctx.state === "suspended") await ctx.resume();

      const source = ctx.createBufferSource();
      const gain = ctx.createGain();

      source.buffer = buffer;
      gain.gain.value = sound_volume;
      source.connect(gain);
      gain.connect(ctx.destination);
      source.start();
    },

    unload_sound: (id) => {
      sounds.delete(id);
    },

    set_music_volume: (vol) => {
      music_volume = vol;
      if (!music_gain) return;
      music_gain.gain.setTargetAtTime(
        music_volume,
        audio_ctx.currentTime,
        0.02
      );
    },

    set_sound_volume: (vol) => {
      sound_volume = vol;
    },

    screen_width: () => {
      return ctx.canvas.getBoundingClientRect().width;
    },

    screen_height: () => {
      return ctx.canvas.getBoundingClientRect().height;
    },

    time_now: () => BigInt(Date.now()),

    // Browsers need a user gesture before audio can start; the click listener handles it.
    js_play_music: () => {},

    js_mouse_x:    () => mouse_x,
    js_mouse_y:    () => mouse_y,
    mouse_down:    () => button_down,
    mouse_up:      () => !button_down,
    mouse_pressed: () => button_pressed,
    mute_pressed:  () => {
      const pressed = last_key_pressed === "m";
      last_key_pressed = undefined;
    },
  },
};

WebAssembly.instantiateStreaming(fetch('./adugo.wasm'), imports).
  then(async (w) => {
    wasm = w;
    ctx = document.getElementById("adugo").getContext("2d");
    console.log("Game instantiated", w);
    w.instance.exports.game_init();

    function next(timestamp) {
      previous = timestamp;
      w.instance.exports.game_next_frame();
      button_pressed = false;
      window.requestAnimationFrame(next);
    }

    const canvas = ctx.canvas;

    canvas.addEventListener("pointermove", (event) => {
      const rect = canvas.getBoundingClientRect();
      mouse_x = (event.clientX - rect.left) * (canvas.width  / rect.width);
      mouse_y = (event.clientY - rect.top)  * (canvas.height / rect.height);
    });

    canvas.addEventListener("pointerdown",   (e) => {
      if (e.button === 0) {
        button_pressed = true;
        button_down = true;
      }
    });

    window.addEventListener("pointercancel", (e) => {
      if (e.button === 0) {
        button_down = false;
      }
    });

    window.addEventListener("pointerup",     (e) => {
      if (e.button === 0) {
        button_down = false;
      }
    });

    window.addEventListener("keydown", (event) => {
      last_key_pressed = event.key;
    });

    function resizeCanvas() {
      const size   = canvas.getBoundingClientRect();
      const width  = Math.round(size.width);
      const height = Math.round(size.height);

      if (canvas.width !== width || canvas.height !== height) {
        canvas.width = width;
        canvas.height = height;
      }
    }
    new ResizeObserver(resizeCanvas).observe(canvas);
    resizeCanvas();

    window.requestAnimationFrame(next);
  });
