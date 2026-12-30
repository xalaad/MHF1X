// Draws the game's models with WebGL: monsters, weapons and hunters. The files are written by scripts/models.py.

export type Colour = [number, number, number];

interface Header {
  scale: number;
  size: [number, number];
  /** Where each texture is in the picture: x, y, width, height. */
  sheets: [number, number, number, number][];
  low: number[];
  high: number[];
}

/** Where a model stands: x, y, z, and -1 if it is turned round. */
type Stand = [number, number, number, number];

interface Model extends Header {
  corners: WebGLVertexArrayObject;
  count: number;
  texture: WebGLTexture;
}

/** Models that stand beside the others on the same ground, at the same scale. */
export interface Company {
  paths: string[];
  /** In front of a monster, or to the left of a weapon. */
  at: "front" | "side";
}

export interface View {
  /** Angles in radians: around, and from above. */
  turn: number;
  tilt: number;
  zoom: number;
}

const MOST_SHEETS = 32;
const CORNER = 16; // bytes
const ROWS = 8;
const HERE: Stand = [0, 0, 0, 1];
const APART = 45;
const EASE = 350; // ms
const around = (models: Header[]) => ({
  low: [0, 1, 2].map((i) => Math.min(...models.map((m) => m.low[i]))), high: [0, 1, 2].map((i) => Math.max(...models.map((m) => m.high[i]))),
});

const VERTEX = `#version 300 es
in vec3 place; in vec3 normal; in float sheet; in vec2 spot; in float row;
uniform float scale; uniform vec4 stand; uniform vec3 middle; uniform vec3 fit; uniform vec4 angles; uniform vec4 sheets[${MOST_SHEETS}];
out vec3 side; out vec2 at; flat out vec4 frame; flat out float zone;
vec3 seen(vec3 p) {
  float across = p.x * angles.x + p.z * angles.y, deep = p.z * angles.x - p.x * angles.y;
  return vec3(across, p.y * angles.z - deep * angles.w, p.y * angles.w + deep * angles.z);
}
void main() {
  vec3 way = vec3(stand.w, 1, stand.w); // turned round, or not
  vec3 p = seen(place * scale * way + stand.xyz - middle) * fit;
  gl_Position = vec4(p.xy, -p.z, 1);
  side = seen(normal * way); at = spot * 2.0; frame = sheets[int(sheet)]; zone = row;
}`;

const FRAGMENT = `#version 300 es
precision highp float;
in vec3 side; in vec2 at; flat in vec4 frame; flat in float zone;
uniform sampler2D picture; uniform vec2 size; uniform bool painted; uniform vec3 paint[${ROWS}]; uniform float chosen; uniform bool asked;
out vec4 colour;
void main() {
  vec2 dot = clamp(fract(at) * frame.zw, vec2(0.5), frame.zw - 0.5) + frame.xy;
  vec4 look = texture(picture, dot / size);
  if (look.a < 0.4) discard;
  if (asked) { colour = vec4(zone / 255.0, 0, 0, 1); return; }
  vec3 n = normalize(side.z < 0.0 ? -side : side);
  vec3 c = look.rgb;
  if (painted) {
    float grey = dot3(c);
    vec3 p = paint[int(zone)];
    c = mix(c, p * (0.35 + 1.15 * grey), 0.88);
  }
  if (chosen > 0.0 && zone != chosen) c *= 0.3;
  colour = vec4(c * (0.62 + 0.85 * max(dot(n, vec3(-0.353, 0.756, 0.554)), 0.0)), 1);
}`.replace("vec2 dot =", "vec2 texel =").replace("dot / size", "texel / size").replace("dot3(c)", "dot(c, vec3(0.3, 0.59, 0.11))");

/** One canvas. Throws if the browser has no WebGL 2. */
export class Viewer {
  view: View = { turn: 0, tilt: 0, zoom: 1 };
  private gl: WebGL2RenderingContext;
  private program: WebGLProgram;
  private known = new Map<string, Promise<Model>>();
  private models: Model[] = [];
  private company: Model[] = [];
  private stand = HERE;
  private easing = 0;
  private paint: Float32Array | null = null;
  private chosen = 0;
  private middle = [0, 0, 0];
  private reach = [1, 1, 1]; // half the width when turned any way, half the height, half the depth
  private waiting = 0;
  private wanted = 0;

  constructor(private canvas: HTMLCanvasElement) {
    const gl = canvas.getContext("webgl2", { alpha: true, antialias: true, premultipliedAlpha: true });
    if (!gl) throw new Error("no WebGL 2");
    this.gl = gl;
    this.program = gl.createProgram()!;
    for (const [kind, code] of [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, FRAGMENT]] as const) {
      const shader = gl.createShader(kind)!;
      gl.shaderSource(shader, code);
      gl.compileShader(shader);
      gl.attachShader(this.program, shader);
    }
    gl.linkProgram(this.program);
    if (!gl.getProgramParameter(this.program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(this.program) ?? "shader");
    gl.enable(gl.DEPTH_TEST);
  }

  /** Shows these models together. bounds keeps the size while parts are exchanged. Resolves when they are drawn. */
  async show(paths: string[], bounds?: { low: number[]; high: number[] }, company?: Company) {
    const turn = ++this.wanted;
    const get = (path: string) => {
      if (!this.known.has(path)) this.known.set(path, this.load(path));
      return this.known.get(path)!;
    };
    const [models, others] = await Promise.all([Promise.all(paths.map(get)), Promise.all((company?.paths ?? []).map(get))]);
    if (turn !== this.wanted) return false;
    const again = this.models.length > 0 && models.every((m) => this.models.includes(m));
    this.models = models;
    this.company = others;
    let { low, high } = bounds ?? around(models);
    if (others.length) {
      const size = around(others);
      const front = company!.at === "front";
      this.stand = front ? [0, low[1] - size.low[1], high[2] + APART + size.high[2], -1] : [low[0] - APART - size.high[0], low[1] - size.low[1], 0, 1];
      const [, y, z] = this.stand;
      const [first, last] = front ? [[size.low[0], size.low[1] + y, z - size.high[2]], [size.high[0], size.high[1] + y, z - size.low[2]]]
        : [size.low.map((v, i) => v + this.stand[i]), size.high.map((v, i) => v + this.stand[i])];
      [low, high] = [low.map((v, i) => Math.min(v, first[i])), high.map((v, i) => Math.max(v, last[i]))];
    }
    const [x, y, z] = low.map((v, i) => (high[i] - v) / 2);
    this.aim(low.map((v, i) => (v + high[i]) / 2), [Math.max(x, 0.74 * Math.hypot(x, z)), y, Math.hypot(x, y, z)], again);
    return true;
  }

  /** Moves the eye there; slowly if the same model stays in sight. */
  private aim(middle: number[], reach: number[], slowly: boolean) {
    cancelAnimationFrame(this.easing);
    const from = [this.middle, this.reach];
    const start = performance.now();
    const step = (now: number) => {
      const part = slowly && !matchMedia("(prefers-reduced-motion: reduce)").matches ? Math.min(1, Math.max(0, now - start) / EASE) : 1;
      const done = 1 - (1 - part) ** 3;
      [this.middle, this.reach] = [middle, reach].map((to, k) => to.map((v, i) => from[k][i] + (v - from[k][i]) * done));
      this.draw();
      if (part < 1) this.easing = requestAnimationFrame(step);
    };
    step(start);
  }

  /** Colours for the rows of the hitzone table, or the natural look. chosen: only this row stays bright. */
  colour(rows: Map<number, Colour> | null, chosen: number | null) {
    this.paint = rows && new Float32Array(Array.from({ length: ROWS }, (_, row) => rows.get(row - 1) ?? [0.55, 0.55, 0.55]).flat());
    this.chosen = chosen === null ? 0 : chosen + 1;
    this.draw();
  }

  /** Draws in the next frame, however often it is called before. */
  draw() {
    this.waiting ||= requestAnimationFrame(() => {
      this.waiting = 0;
      this.render(false);
    });
  }

  /** The row of the hitzone table at this place of the canvas, or null. */
  rowAt(x: number, y: number): number | null {
    this.render(true);
    const dot = new Uint8Array(4);
    const { gl, canvas } = this;
    const box = canvas.getBoundingClientRect();
    gl.readPixels(((x - box.left) / box.width) * canvas.width, (1 - (y - box.top) / box.height) * canvas.height, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, dot);
    this.render(false);
    return dot[3] && dot[0] ? dot[0] - 1 : null;
  }

  close() {
    cancelAnimationFrame(this.waiting);
    cancelAnimationFrame(this.easing);
    this.wanted++;
    // Browsers only keep a few contexts. One on a canvas that stays in the page would be of no use afterwards.
    setTimeout(() => !this.canvas.isConnected && this.gl.getExtension("WEBGL_lose_context")?.loseContext());
  }

  private async load(path: string): Promise<Model> {
    const [data, picture] = await Promise.all([
      fetch(`${path}.bin`).then((r) => (r.ok ? r.arrayBuffer() : Promise.reject(new Error(`${r.status} ${path}`)))),
      fetch(`${path}.webp`).then((r) => r.blob()).then((blob) => createImageBitmap(blob, { premultiplyAlpha: "none", colorSpaceConversion: "none" })),
    ]);
    const { gl, program } = this;
    const length = new DataView(data).getUint32(0, true);
    const header = JSON.parse(new TextDecoder().decode(new Uint8Array(data, 4, length))) as Header;
    const corners = gl.createVertexArray()!;
    gl.bindVertexArray(corners);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    const content = new Uint8Array(data, 4 + length);
    gl.bufferData(gl.ARRAY_BUFFER, content, gl.STATIC_DRAW);
    for (const [name, size, type, normal, at] of [
      ["place", 3, gl.SHORT, false, 0], ["normal", 3, gl.BYTE, true, 6], ["sheet", 1, gl.UNSIGNED_BYTE, false, 9],
      ["spot", 2, gl.UNSIGNED_SHORT, true, 10], ["row", 1, gl.UNSIGNED_BYTE, false, 14],
    ] as const) {
      const slot = gl.getAttribLocation(program, name);
      if (slot < 0) continue;
      gl.enableVertexAttribArray(slot);
      gl.vertexAttribPointer(slot, size, type, normal, CORNER, at);
    }
    const texture = gl.createTexture()!;
    gl.bindTexture(gl.TEXTURE_2D, texture);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, picture);
    for (const [name, value] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR],
      [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]] as const) gl.texParameteri(gl.TEXTURE_2D, name, value);
    return { ...header, corners, count: content.length / CORNER, texture };
  }

  private render(asked: boolean) {
    const { gl, canvas, program } = this;
    const sharp = Math.min(devicePixelRatio, 2);
    const [width, height] = [Math.round(canvas.clientWidth * sharp), Math.round(canvas.clientHeight * sharp)];
    if (canvas.width !== width || canvas.height !== height) [canvas.width, canvas.height] = [width, height];
    gl.viewport(0, 0, width, height);
    gl.clearColor(0, 0, 0, 0);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    if (!this.models.length || !width || !height) return;
    const { turn, tilt, zoom } = this.view;
    const [x, y, deep] = this.reach;
    const size = (zoom * 0.94 * Math.min(width / x, height / (y * Math.cos(tilt) + x * 0.35 * Math.abs(Math.sin(tilt))))) / 2;
    const uniform = (name: string) => gl.getUniformLocation(program, name);
    gl.useProgram(program);
    gl.uniform3f(uniform("fit"), (2 * size) / width, (2 * size) / height, 0.9 / deep);
    gl.uniform4f(uniform("angles"), Math.cos(turn), Math.sin(turn), Math.cos(tilt), Math.sin(tilt));
    gl.uniform3fv(uniform("middle"), this.middle);
    gl.uniform1i(uniform("asked"), Number(asked));
    if (this.paint) gl.uniform3fv(uniform("paint"), this.paint);
    for (const model of asked ? this.models : [...this.models, ...this.company]) {
      const guest = !this.models.includes(model);
      gl.uniform1i(uniform("painted"), Number(Boolean(this.paint) && !guest));
      gl.uniform1f(uniform("chosen"), guest ? 0 : this.chosen);
      gl.uniform4fv(uniform("stand"), guest ? this.stand : HERE);
      gl.uniform1f(uniform("scale"), model.scale);
      gl.uniform2fv(uniform("size"), model.size);
      gl.uniform4fv(uniform("sheets"), model.sheets.flat());
      gl.bindTexture(gl.TEXTURE_2D, model.texture);
      gl.bindVertexArray(model.corners);
      gl.drawArrays(gl.TRIANGLES, 0, model.count);
    }
  }
}
