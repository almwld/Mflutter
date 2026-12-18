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

const FRAGMENT_SHADERS: Record<SceneId, string> = {
  'particle-space': [
    '#version 300 es','precision highp float;layout(location=0) out vec4 outColor;',
    'float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}',
    'void main(){vec2 p=gl_FragCoord.xy;vec2 c=floor(p/11.0);float star=step(0.987,h(c));',
    'float neb=exp(-length((p-vec2(640.0,380.0))/vec2(270.0,190.0))*2.0);',
    'float dust=exp(-length((p-vec2(330.0,570.0))/vec2(190.0,100.0))*2.4);',
    'vec3 col=mix(vec3(0.003,0.008,0.025),vec3(0.018,0.045,0.12),clamp(p.y/900.0,0.0,1.0));',
    'col+=vec3(0.08,0.12,0.32)*neb+vec3(0.04,0.12,0.2)*dust;',
    'col+=vec3(0.66,0.82,1.0)*star*(0.45+0.55*h(c+vec2(19.0,7.0)));outColor=vec4(col,1.0);}'
  ].join('\n'),
  'knowledge-network': [
    '#version 300 es','precision highp float;layout(location=0) out vec4 outColor;',
    'float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}',
    'float seg(vec2 p,vec2 a,vec2 b){vec2 pa=p-a,ba=b-a;float t=clamp(dot(pa,ba)/max(dot(ba,ba),0.0001),0.0,1.0);return length(pa-ba*t);}',
    'void main(){vec2 p=gl_FragCoord.xy/48.0;vec2 c=floor(p),q=fract(p)-0.5;',
    'float node=1.0-smoothstep(0.055,0.095,length(q));float grid=1.0-smoothstep(0.008,0.025,min(abs(q.x),abs(q.y)));',
    'float links=max(1.0-smoothstep(0.012,0.035,seg(q,vec2(-0.5,-0.5),vec2(0.5,0.5))),1.0-smoothstep(0.012,0.035,seg(q,vec2(-0.5,0.5),vec2(0.5,-0.5))));',
    'float active=step(0.78,h(c));vec3 col=vec3(0.006,0.025,0.045)+vec3(0.015,0.13,0.17)*grid*0.45;',
    'col+=vec3(0.02,0.22,0.28)*links*active*0.7+vec3(0.12,0.75,0.82)*node*(0.35+active*0.65);outColor=vec4(col,1.0);}'
  ].join('\n'),
  'liquid-surface': [
    '#version 300 es','precision highp float;layout(location=0) out vec4 outColor;',
    'void main(){vec2 p=gl_FragCoord.xy*0.012;float a=sin(p.x*1.1+sin(p.y*0.55)*1.8);',
    'float b=sin(p.x*0.63-p.y*0.82+cos(p.x*0.3));float f=a*0.58+b*0.42;',
    'float ridge=1.0-smoothstep(0.025,0.12,abs(f-0.18));float glow=exp(-abs(f)*1.8);',
    'vec3 col=mix(vec3(0.004,0.025,0.055),vec3(0.015,0.28,0.34),0.22+glow*0.48);',
    'col+=vec3(0.08,0.52,0.62)*ridge*0.7+vec3(0.02,0.12,0.2)*(0.5+0.5*sin(p.y*0.15));outColor=vec4(col,1.0);}'
  ].join('\n'),
};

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

const WGSL_SHADERS: Record<SceneId, string> = {
  'particle-space': WGSL_SHADER,
  'knowledge-network': [
    'fn h(p:vec2<f32>)->f32{return fract(sin(dot(p,vec2<f32>(127.1,311.7)))*43758.5453);}',
    'fn seg(p:vec2<f32>,a:vec2<f32>,b:vec2<f32>)->f32{let pa=p-a;let ba=b-a;let t=clamp(dot(pa,ba)/max(dot(ba,ba),0.0001),0.0,1.0);return length(pa-ba*t);}',
    '@vertex fn vertexMain(@builtin(vertex_index)i:u32)->@builtin(position)vec4<f32>{var p=array<vec2<f32>,3>(vec2<f32>(-1.0,-1.0),vec2<f32>(3.0,-1.0),vec2<f32>(-1.0,3.0));return vec4<f32>(p[i],0.0,1.0);}',
    '@fragment fn fragmentMain(@builtin(position)z:vec4<f32>)->@location(0)vec4<f32>{let p=z.xy/48.0;let c=floor(p);let q=fract(p)-vec2<f32>(0.5,0.5);',
    'let node=1.0-smoothstep(0.055,0.095,length(q));let grid=1.0-smoothstep(0.008,0.025,min(abs(q.x),abs(q.y)));',
    'let a=1.0-smoothstep(0.012,0.035,seg(q,vec2<f32>(-0.5,-0.5),vec2<f32>(0.5,0.5)));let b=1.0-smoothstep(0.012,0.035,seg(q,vec2<f32>(-0.5,0.5),vec2<f32>(0.5,-0.5)));',
    'let active=select(0.0,1.0,h(c)>0.78);var col=vec3<f32>(0.006,0.025,0.045)+vec3<f32>(0.015,0.13,0.17)*grid*0.45;',
    'col+=vec3<f32>(0.02,0.22,0.28)*max(a,b)*active*0.7+vec3<f32>(0.12,0.75,0.82)*node*(0.35+active*0.65);return vec4<f32>(col,1.0);}'
  ].join('\n'),
  'liquid-surface': [
    '@vertex fn vertexMain(@builtin(vertex_index)i:u32)->@builtin(position)vec4<f32>{var p=array<vec2<f32>,3>(vec2<f32>(-1.0,-1.0),vec2<f32>(3.0,-1.0),vec2<f32>(-1.0,3.0));return vec4<f32>(p[i],0.0,1.0);}',
    '@fragment fn fragmentMain(@builtin(position)z:vec4<f32>)->@location(0)vec4<f32>{let p=z.xy*0.012;let a=sin(p.x*1.1+sin(p.y*0.55)*1.8);let b=sin(p.x*0.63-p.y*0.82+cos(p.x*0.3));',
    'let f=a*0.58+b*0.42;let ridge=1.0-smoothstep(0.025,0.12,abs(f-0.18));let glow=exp(-abs(f)*1.8);',
    'var col=mix(vec3<f32>(0.004,0.025,0.055),vec3<f32>(0.015,0.28,0.34),0.22+glow*0.48);',
    'col+=vec3<f32>(0.08,0.52,0.62)*ridge*0.7+vec3<f32>(0.02,0.12,0.2)*(0.5+0.5*sin(p.y*0.15));return vec4<f32>(col,1.0);}'
  ].join('\n'),
};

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
  private readonly models = new Map<SceneId, Model>();

  constructor({ device }: AnimationProps) {
    super();
    for (const scene of SCENES) {
      this.models.set(scene, new Model(device, {
        source: WGSL_SHADERS[scene],
        vs: VS_GLSL,
        fs: FRAGMENT_SHADERS[scene],
        topology: 'triangle-list',
        vertexCount: 3,
        shaderLayout: { attributes: [], bindings: [] },
        parameters: { depthFormat: 'depth24plus' },
      }));
    }
  }

  override onRender({ device }: AnimationProps): void {
    const renderPass = device.beginRenderPass({
      clearColor: [0.003, 0.008, 0.025, 1],
    });
    this.models.get(activeScene)?.draw(renderPass);
    renderPass.end();
    if (quality === 'low' || quality === 'powerSave') loop?.stop();
  }

  override onFinalize(): void {
    for (const model of this.models.values()) model.destroy();
    this.models.clear();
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

  document.getElementById('app')?.classList.add('scene-particles');
  loop?.start();
  send('gpu_ready');
}

window.LumaScene = {
  setScene(scene: string) {
    if (scene === 'particle-space' || scene === 'knowledge-network' || scene === 'liquid-surface') {
      activeScene = scene;
      const container = document.getElementById('app');
      container?.classList.remove('scene-particles', 'scene-knowledge', 'scene-liquid');
      container?.classList.add(
        scene === 'particle-space'
          ? 'scene-particles'
          : scene === 'knowledge-network'
              ? 'scene-knowledge'
              : 'scene-liquid',
      );
      const label = document.getElementById('scene-label');
      if (label) label.textContent = activeScene;
      send('scene_changed');
      loop?.start();
    }
  },
  setQuality(nextQuality: string) {
    if (['high', 'balanced', 'low', 'powerSave'].includes(nextQuality)) {
      quality = nextQuality;
      const container = document.getElementById('app');
      container?.classList.toggle('quality-low', quality === 'low');
      container?.classList.toggle('quality-power-save', quality === 'powerSave');
      const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      container?.classList.toggle('motion-reduced', reduceMotion);
      const canvas = document.querySelector('canvas');
      if (canvas instanceof HTMLCanvasElement) {
        canvas.style.animationPlayState =
          quality === 'powerSave' || reduceMotion ? 'paused' : 'running';
      }
      if (quality === 'powerSave' || reduceMotion || document.hidden) {
        loop?.stop();
      } else {
        loop?.start();
      }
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
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  if (document.hidden || quality === 'powerSave' || reduceMotion) {
    loop?.stop();
  } else {
    loop?.start();
  }
});

window.addEventListener('resize', () => send('viewport_resized'));

start().catch((error) => send('gpu_error', { message: String(error) }));
