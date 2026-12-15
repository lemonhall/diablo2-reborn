#!/usr/bin/env node
// Local voice bridge for DIABLO II · 重生
// - POST /stt  (audio/wav bytes) -> 16k mono PCM -> SenseVoice (sherpa-onnx) -> {ok,text}
// - POST /tts  {text,voice,rate} -> edge-tts (preferred) / Windows SAPI fallback -> {ok,path,backend}
// - GET  /health
// Runs on 127.0.0.1 only. No API keys here; ASR is fully local, TTS uses edge-tts if available.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import crypto from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
const argv = process.argv.slice(2);
function arg(name, def) {
  const i = argv.indexOf(`--${name}`);
  return i >= 0 && argv[i + 1] ? argv[i + 1] : def;
}
const HOST = '127.0.0.1';
const PORT = Number.parseInt(arg('port', process.env.MERC_VOICE_PORT || '8790'), 10);
const HOME = process.env.USERPROFILE || os.homedir();
const MODEL_ROOT = process.env.VOICE_MODEL_ROOT || path.join(HOME, '.dsh', 'speech-to-text', 'sensevoice', 'models');
const MODEL = path.join(MODEL_ROOT, 'sensevoice-onnx', 'model.int8.onnx');
const TOKENS = path.join(MODEL_ROOT, 'sensevoice-onnx', 'tokens.txt');
const FFMPEG = process.env.FFMPEG_PATH || 'ffmpeg';
const EDGE_TTS = process.env.VOICE_EDGE_TTS || (fs.existsSync('E:/dev-state/uv/bin/edge-tts.exe') ? 'E:/dev-state/uv/bin/edge-tts.exe' : 'edge-tts');
const TTS_DIR = process.env.VOICE_TTS_DIR || path.join(os.tmpdir(), 'diablo2_merc_tts');
const ADDON_CANDIDATES = [
  process.env.VOICE_SHERPA_ADDON,
  path.join(HOME, '.dsh', 'profiles', 'desktop', 'node_modules', 'dsh-ura-asr', 'node_modules', '@sherpa', 'sherpa-onnx-win-x64', 'sherpa-onnx.node'),
  'E:/development/ura-asr/node_modules/@sherpa/sherpa-onnx-win-x64/sherpa-onnx.node',
  path.join(process.cwd(), 'node_modules', '@sherpa', 'sherpa-onnx-win-x64', 'sherpa-onnx.node'),
].filter(Boolean);

let addon = null;
let recognizer = null;
let sttError = '';
for (const p of ADDON_CANDIDATES) {
  if (!fs.existsSync(p)) continue;
  try {
    addon = require(p);
    break;
  } catch (e) {
    sttError = String((e && e.message) || e);
  }
}
if (addon) {
  try {
    if (!fs.existsSync(MODEL) || !fs.existsSync(TOKENS)) throw new Error(`SenseVoice 模型不存在：${MODEL_ROOT}`);
    const config = {
      featConfig: { sampleRate: 16000, featureDim: 80 },
      modelConfig: {
        senseVoice: { model: MODEL, language: 'zh', useInverseTextNormalization: 1 },
        tokens: TOKENS,
        numThreads: 4,
        provider: 'cpu',
        debug: 0,
      },
    };
    recognizer = { handle: addon.createOfflineRecognizer(config), config };
  } catch (e2) {
    sttError = String((e2 && e2.message) || e2);
    recognizer = null;
  }
} else if (!sttError) {
  sttError = '找不到 sherpa-onnx 运行时（可设 VOICE_SHERPA_ADDON）';
}

function recognize(samples, language) {
  if (!recognizer) throw new Error(sttError || 'STT 未就绪');
  recognizer.config.modelConfig.senseVoice.language = language || 'zh';
  addon.offlineRecognizerSetConfig(recognizer.handle, recognizer.config);
  const stream = addon.createOfflineStream(recognizer.handle);
  addon.acceptWaveformOffline(stream, { sampleRate: 16000, samples });
  addon.decodeOfflineStream(recognizer.handle, stream);
  return String(JSON.parse(addon.getOfflineStreamResultAsJson(stream)).text || '').replace(/\s+/g, ' ').trim();
}

function transcribeWav(wavBuffer, language) {
  if (!recognizer) throw new Error(sttError || 'STT 未就绪');
  if (!wavBuffer || wavBuffer.length < 44) throw new Error('空的音频数据');
  const base = path.join(os.tmpdir(), `merc_voice_${process.pid}_${Date.now()}`);
  const wavPath = base + '.wav';
  const pcmPath = base + '.pcm';
  try {
    fs.writeFileSync(wavPath, wavBuffer);
    const r = spawnSync(FFMPEG, ['-y', '-hide_banner', '-loglevel', 'error', '-i', wavPath, '-ar', '16000', '-ac', '1', '-f', 's16le', pcmPath], { windowsHide: true, encoding: 'utf8' });
    if (r.status !== 0 || !fs.existsSync(pcmPath)) throw new Error(`ffmpeg 转换失败：${String(r.stderr || '').slice(0, 300)}`);
    const raw = fs.readFileSync(pcmPath);
    const n = Math.floor(raw.length / 2);
    if (n < 1600) return '';
    const samples = new Float32Array(n);
    let peak = 0;
    for (let i = 0; i < n; i += 1) {
      const v = raw.readInt16LE(i * 2);
      const av = v < 0 ? -v : v;
      if (av > peak) peak = av;
      samples[i] = v / 32768;
    }
    if (peak < 200) return '';
    return recognize(samples, language || 'zh');
  } finally {
    try { fs.unlinkSync(wavPath); } catch { /* ignore */ }
    try { fs.unlinkSync(pcmPath); } catch { /* ignore */ }
  }
}

function ttsEdge(text, voice, rate, outMp3) {
  const r = spawnSync(EDGE_TTS, ['--voice', voice, `--rate=${rate}`, '--text', text, '--write-media', outMp3], { windowsHide: true, encoding: 'utf8', timeout: 45000 });
  if (r.error) return false;
  try {
    return fs.existsSync(outMp3) && fs.statSync(outMp3).size > 800;
  } catch {
    return false;
  }
}

function ttsSapi(text, outMp3) {
  const base = path.join(os.tmpdir(), `merc_tts_${process.pid}_${Date.now()}`);
  const txtFile = base + '.txt';
  const wavFile = base + '.wav';
  const psFile = base + '.ps1';
  try {
    fs.writeFileSync(txtFile, text, 'utf8');
    const esc = (s) => s.replace(/'/g, "''");
    const script = `Add-Type -AssemblyName System.Speech; $t=[IO.File]::ReadAllText('${esc(txtFile)}',[Text.Encoding]::UTF8); $s=New-Object System.Speech.Synthesis.SpeechSynthesizer; try{$s.SelectVoice('Microsoft Huihui Desktop')}catch{}; $s.SetOutputToWaveFile('${esc(wavFile)}'); $s.Speak($t); $s.Dispose()`;
    fs.writeFileSync(psFile, '\ufeff' + script, 'utf8');
    spawnSync('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', psFile], { windowsHide: true, encoding: 'utf8', timeout: 45000 });
    if (!fs.existsSync(wavFile) || fs.statSync(wavFile).size < 800) return false;
    const r = spawnSync(FFMPEG, ['-y', '-hide_banner', '-loglevel', 'error', '-i', wavFile, '-codec:a', 'libmp3lame', '-qscale:a', '4', outMp3], { windowsHide: true, encoding: 'utf8' });
    return r.status === 0 && fs.existsSync(outMp3) && fs.statSync(outMp3).size > 800;
  } catch {
    return false;
  } finally {
    for (const f of [txtFile, wavFile, psFile]) { try { fs.unlinkSync(f); } catch { /* ignore */ } }
  }
}

function makeTts(text, voice, rate) {
  fs.mkdirSync(TTS_DIR, { recursive: true });
  const clean = String(text || '').replace(/\s+/g, ' ').trim().slice(0, 800);
  if (!clean) throw new Error('空文本');
  const hash = crypto.createHash('md5').update(`${voice}|${rate}|${clean}`).digest('hex');
  const out = path.join(TTS_DIR, hash + '.mp3');
  if (fs.existsSync(out) && fs.statSync(out).size > 800) return { path: out, backend: 'cache' };
  if (ttsEdge(clean, voice, rate, out)) return { path: out, backend: 'edge' };
  if (ttsSapi(clean, out)) return { path: out, backend: 'sapi' };
  throw new Error('TTS 失败：edge-tts 不可用且 SAPI 回退失败');
}

function sendJson(res, code, obj) {
  const body = JSON.stringify(obj);
  res.writeHead(code, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': Buffer.byteLength(body),
    'access-control-allow-origin': '*',
    'access-control-allow-headers': '*',
    'access-control-allow-methods': 'GET, POST, OPTIONS',
  });
  res.end(body);
}

function readBody(req, limit = 25 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on('data', (c) => {
      total += c.length;
      if (total > limit) {
        reject(new Error('请求体过大'));
        req.destroy();
        return;
      }
      chunks.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url || '/', `http://${HOST}:${PORT}`);
    if (req.method === 'OPTIONS') {
      res.writeHead(204, { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*', 'access-control-allow-methods': 'GET, POST, OPTIONS' });
      res.end();
      return;
    }
    if (req.method === 'GET' && url.pathname === '/health') {
      sendJson(res, 200, { ok: true, stt: Boolean(recognizer), stt_error: sttError, model: MODEL, tts_edge: fs.existsSync(EDGE_TTS) || EDGE_TTS === 'edge-tts', tts_dir: TTS_DIR });
      return;
    }
    if (req.method === 'POST' && url.pathname === '/stt') {
      const body = await readBody(req);
      const language = url.searchParams.get('language') || 'zh';
      const text = transcribeWav(body, language);
      sendJson(res, 200, { ok: true, text });
      return;
    }
    if (req.method === 'POST' && url.pathname === '/tts') {
      const raw = await readBody(req, 1024 * 1024);
      let body = {};
      try { body = JSON.parse(raw.toString('utf8') || '{}'); } catch { sendJson(res, 400, { ok: false, error: 'invalid_json' }); return; }
      const voice = String(body.voice || 'zh-CN-XiaoyiNeural');
      const rate = String(body.rate || '+8%');
      const out = makeTts(body.text, voice, rate);
      sendJson(res, 200, { ok: true, path: out.path, backend: out.backend });
      return;
    }
    sendJson(res, 404, { ok: false, error: 'not_found', path: url.pathname });
  } catch (e) {
    sendJson(res, 500, { ok: false, error: String((e && e.message) || e) });
  }
});

server.listen(PORT, HOST, () => {
  console.log(`[voice-bridge] listening on http://${HOST}:${PORT} stt=${Boolean(recognizer)} edge_tts=${EDGE_TTS}`);
});
