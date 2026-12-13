// Builds the web bundle into www/ (the folder Capacitor packs into the Android and iOS apps).
// Fails if any locale is out of sync with English, and stamps the version into the service worker cache name.
import {cpSync, rmSync, readFileSync, writeFileSync, existsSync, readdirSync} from 'node:fs';
import {spawnSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import path from 'node:path';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
const src = path.join(root, 'src'), out = path.join(root, 'www');
const {version} = JSON.parse(readFileSync(path.join(root, 'package.json'), 'utf8'));

const check = spawnSync(process.execPath, [path.join(root, 'scripts', 'check-locales.cjs')], {encoding: 'utf8'});
if (check.status) { process.stdout.write(check.stdout); console.error('Build stopped: fix the locale errors above.'); process.exit(1); }

rmSync(out, {recursive: true, force: true});
cpSync(src, out, {recursive: true});

const sw = path.join(out, 'sw.js');
const files = (function walk(d) { return readdirSync(d, {withFileTypes: true}).flatMap(e => e.isDirectory() ? walk(path.join(d, e.name)) : [path.join(d, e.name)]); })(out)
  .map(f => './' + path.relative(out, f).split(path.sep).join('/')).filter(f => f !== './sw.js');
if (existsSync(sw)) writeFileSync(sw, readFileSync(sw, 'utf8').replace('__VERSION__', version).replace('["__FILES__"]', JSON.stringify(['./', ...files])));
writeFileSync(path.join(out, 'version.json'), JSON.stringify({version, built: new Date().toISOString()}));
console.log(`Built Sanad ${version} into www/`);
