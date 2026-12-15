import { luma } from '@luma.gl/core';
import { AnimationLoopTemplate, makeAnimationLoop, Model, type AnimationProps } from '@luma.gl/engine';
import { webgpuAdapter } from '@luma.gl/core/webgpu';
import { webgl2Adapter } from '@luma.gl/core/webgl';

type SceneId = 'particle-space' | 'knowledge-network' | 'liquid-surface';

declare global {
  interface Window {
    MudabbirLuma?: { postMessage: (message: string) => void };
    LumaScene?: {
      setScene: (scene: string) => void;
      setQuality: (quality: string) => void;
    };
  }
}

const VS_GLSL = `#version 300 es
const vec2 positions[3] = vec2[3](
  vec2(-1.0, -1.0),
  vec2(3.0, -1.0),
  vec2(-1.0, 3.0)
);
void main() {
  gl_Position = vec4(positions[gl_VertexID], 0.0, 1.0);
}`;

const FS_GLSL = `#version 300 es
precision highp float;
layout(location = 0) out vec4 outColor;

float hash(vec2 point) {
  return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void main() {
  vec2 point = gl_FragCoord.xy;
  vec2 cell = floor(point / 12.0);
  float starSeed = hash(cell);
  float star = step(0.988, starSeed);
  float twinkle = 0.55 + 0.45 * hash(cell + vec2(19.0, 7.0));
  float height = clamp(point.y / 900.0, 0.0, 1.0);
  vec3 color = mix(
    vec3(0.005, 0.012, 0.035),
    vec3(0.025, 0.065, 0.15),
    height
  );
  float nebula = exp(-length(
    (point - vec2(640.0, 380.0)) / vec2(260.0, 170.0)
  ) * 2.0);
  color += vec3(0.035, 0.055, 0.16) * nebula;
  color += vec3(0.65, 0.82, 1.0) * star * twinkle;
  outColor = vec4(color, 1.0);
}`;

const WGSL_SHADER = `
fn hash(point: vec2<f32>) -> f32 {
  return fract(sin(dot(point, vec2<f32>(127.1, 311.7))) * 43758.5453);
}

@vertex
fn vertexMain(@builtin(vertex_index) vertexIndex: u32) -> @builtin(position) vec4<f32> {
  var positions = array<vec2<f32>, 3>(
    vec2<f32>(-1.0, -1.0),
    vec2<f32>(3.0, -1.0),
    vec2<f32>(-1.0, 3.0)
  );
  return vec4<f32>(positions[vertexIndex], 0.0, 1.0);
}

@fragment
fn fragmentMain(@builtin(position) position: vec4<f32>) -> @location(0) vec4<f32> {
  let point = position.xy;
  let cell = floor(point / 12.0);
  let starSeed = hash(cell);
  let star = select(0.0, 1.0, starSeed > 0.988);
  let twinkle = 0.55 + 0.45 * hash(cell + vec2<f32>(19.0, 7.0));
  let height = clamp(point.y / 900.0, 0.0, 1.0);
  var color = mix(
    vec3<f32>(0.005, 0.012, 0.035),
    vec3<f32>(0.025, 0.065, 0.15),
    height
  );
  let nebula = exp(-length(
    (point - vec2<f32>(640.0, 380.0)) / vec2<f32>(260.0, 170.0)
  ) * 2.0);
  color += vec3<f32>(0.035, 0.055, 0.16) * nebula;
  color += vec3<f32>(0.65, 0.82, 1.0) * star * twinkle;
  return vec4<f32>(color, 1.0);
}`;

let activeScene: SceneId = 'particle-space';
let quality = 'balanced';
let loop: ReturnType<typeof makeAnimationLoop> | undefined;
let backend = 'unknown';

const palettes: Record<SceneId, [number, number, number, number]> = {
  'particle-space': [0.012, 0.025, 0.095, 1],
  'knowledge-network': [0.018, 0.055, 0.085, 1],
  'liquid-surface': [0.015, 0.075, 0.105, 1],
};

function send(type: string, payload: Record<string, unknown> = {}) {
  window.MudabbirLuma?.postMessage(JSON.stringify({
    type,
    scene: activeScene,
    backend,
    quality,
    ...payload,
  }));
}

class MudabbirAnimationLoop extends AnimationLoopTemplate {
  private readonly model: Model;

  constructor({ device }: AnimationProps) {
    super();
    this.model = new Model(device, {
      source: WGSL_SHADER,
      vs: VS_GLSL,
      fs: FS_GLSL,
      topology: 'triangle-list',
      vertexCount: 3,
      shaderLayout: { attributes: [], bindings: [] },
      parameters: { depthFormat: 'depth24plus' },
    });
  }

  override onRender({ device }: AnimationProps): void {
    const base = palettes[activeScene];
    const pulse = quality === 'high' ? Math.sin(performance.now() / 850) * 0.012 : 0;
    const renderPass = device.beginRenderPass({
      clearColor: [
        Math.max(0, base[0] + pulse),
        Math.max(0, base[1] + pulse),
        Math.max(0, base[2] + pulse),
        base[3],
      ],
    });
    this.model.draw(renderPass);
    renderPass.end();
    // Low/power-save scenes render one GPU frame; CSS compositor drift keeps
    // the scene alive without a continuous WebGL render loop.
    if (quality === 'low' || quality === 'powerSave') loop?.stop();
  }

  override onFinalize(): void {
    this.model.destroy();
  }
}

async function start() {
  const container = document.getElementById('app');
  if (!container) throw new Error('LUMA scene container is missing');

  const dimensions = () => ({
    width: Math.max(1, Math.floor(container.clientWidth * Math.min(devicePixelRatio, 1.5))),
    height: Math.max(1, Math.floor(container.clientHeight * Math.min(devicePixelRatio, 1.5))),
  });

  try {
    const size = dimensions();
    const device = await luma.createDevice({
      type: 'webgl',
      adapters: [webgl2Adapter],
      createCanvasContext: { container, ...size },
    });
    backend = 'webgl2';
    loop = makeAnimationLoop(MudabbirAnimationLoop, { device });
  } catch (webglError) {
    try {
      const size = dimensions();
      const device = await luma.createDevice({
        type: 'webgpu',
        adapters: [webgpuAdapter],
        createCanvasContext: { container, ...size },
      });
      backend = 'webgpu';
      loop = makeAnimationLoop(MudabbirAnimationLoop, { device });
    } catch (webgpuError) {
      send('gpu_error', {
        message: String(webglError),
        fallbackMessage: String(webgpuError),
      });
      throw webgpuError;
    }
  }

  loop?.start();
  send('gpu_ready');
}

window.LumaScene = {
  setScene(scene: string) {
    if (scene === 'particle-space' || scene === 'knowledge-network' || scene === 'liquid-surface') {
      activeScene = scene;
      const label = document.getElementById('scene-label');
      if (label) label.textContent = activeScene;
      send('scene_changed');
    }
  },
  setQuality(nextQuality: string) {
    if (['high', 'balanced', 'low', 'powerSave'].includes(nextQuality)) {
      quality = nextQuality;
      const canvas = document.querySelector('canvas');
      if (canvas instanceof HTMLCanvasElement) {
        canvas.style.animationPlayState =
          quality === 'powerSave' ? 'paused' : 'running';
      }
      if (quality === 'powerSave' || quality === 'low') loop?.stop();
      else loop?.start();
      send('quality_changed');
    }
  },
};

document.addEventListener('pointerdown', (event) => {
  send('pointer_down', {
    x: event.clientX / Math.max(1, window.innerWidth),
    y: event.clientY / Math.max(1, window.innerHeight),
  });
});

document.addEventListener('visibilitychange', () => {
  if (document.hidden) loop?.stop();
  else if (quality !== 'powerSave') loop?.start();
});

window.addEventListener('resize', () => send('viewport_resized'));

start().catch((error) => send('gpu_error', { message: String(error) }));
