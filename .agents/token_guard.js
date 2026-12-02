const fs = require('fs');
const path = require('path');

const MAX_FULL_READ_LINES = 200;
const ALWAYS_SKIP_RE = /(^|[\\/])(\.dart_tool|build|\.git)([\\/]|$)|(^|[\\/])pubspec\.lock$/i;
const PLATFORM_DIR_RE = /(^|[\\/])(android|ios|windows|macos|linux|web)([\\/]|$)/i;
const PLATFORM_HINT_RE = /\b(android|ios|windows|macos|linux|web|gradle|manifest|plist|xcode|podfile|cmake|runner|platform|apk|ipa|msix)\b/i;
const TEXT_EXT_RE = /\.(dart|ya?ml|json|md|txt|xml|gradle|kts?|swift|m|h|cpp|cc|c|js|ts|jsx|tsx|html|css|scss|sh|ps1|bat|cmd|py|arb|lock)$/i;

function allow() {
  process.stdout.write('{"decision":"allow"}');
}

function deny(reason) {
  process.stdout.write(JSON.stringify({ decision: 'deny', reason }));
}

function getArg(args, ...keys) {
  for (const k of keys) {
    if (args[k] !== undefined && args[k] !== null && args[k] !== '') return args[k];
  }
  return undefined;
}

function countLinesUpTo(filePath, limit) {
  const fd = fs.openSync(filePath, 'r');
  try {
    const buf = Buffer.allocUnsafe(65536);
    let lines = 1;
    let bytesRead;
    while ((bytesRead = fs.readSync(fd, buf, 0, buf.length, null)) > 0) {
      for (let i = 0; i < bytesRead; i++) {
        if (buf[i] === 10 && ++lines > limit) return lines;
      }
    }
    return lines;
  } finally {
    fs.closeSync(fd);
  }
}

try {
  const input = JSON.parse(fs.readFileSync(0, 'utf8') || '{}');
  const args = (input.toolCall && input.toolCall.args) || {};
  const lastUserInput = String(input.lastUserInput || '');
  const rawPath = getArg(args, 'Path', 'path', 'AbsolutePath', 'absolutePath', 'TargetFile', 'targetFile');

  if (!rawPath) {
    allow();
    process.exit(0);
  }

  const normalized = path.normalize(rawPath);

  if (ALWAYS_SKIP_RE.test(normalized)) {
    const base = path.basename(normalized).toLowerCase();
    const mentioned =
      lastUserInput.toLowerCase().includes(base) ||
      /\b(dart_tool|pubspec\.lock|build output|build dir)\b/i.test(lastUserInput);
    if (!mentioned) {
      deny(`Token Guard: skip reading '${rawPath}' unless explicitly requested.`);
      process.exit(0);
    }
  }

  const platMatch = normalized.match(PLATFORM_DIR_RE);
  if (platMatch && !PLATFORM_HINT_RE.test(lastUserInput)) {
    deny(`Token Guard: skip platform folder '${platMatch[2]}/' unless task targets that platform.`);
    process.exit(0);
  }

  const startLine = getArg(args, 'StartLine', 'startLine');
  const endLine = getArg(args, 'EndLine', 'endLine');

  if (startLine === undefined && endLine === undefined && TEXT_EXT_RE.test(normalized)) {
    if (fs.existsSync(normalized) && fs.statSync(normalized).isFile()) {
      const lines = countLinesUpTo(normalized, MAX_FULL_READ_LINES);
      if (lines > MAX_FULL_READ_LINES) {
        deny(`Token Guard: '${path.basename(normalized)}' exceeds ${MAX_FULL_READ_LINES} lines. Locate with rg first, then pass StartLine/EndLine.`);
        process.exit(0);
      }
    }
  }

  allow();
} catch (_) {
  allow();
}
