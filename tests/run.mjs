// Runs every test, several at a time:  node tests/run.mjs            or only some:  node tests/run.mjs RA1 events
// To split the work over four computers:  node tests/run.mjs --share=1/4   (then 2/4, 3/4 and 4/4)
// Needs Lua 5.4. It looks for LUA (a path), then lua5.4 and lua, then the one inside VS Code's Lua extension.
import { spawn, spawnSync } from 'node:child_process';
import { existsSync, readdirSync } from 'node:fs';
import { availableParallelism, homedir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const tests = dirname(fileURLToPath(import.meta.url));
const root = dirname(tests);
const works = lua => spawnSync(lua, ['-v'], { encoding: 'utf8' }).stdout?.startsWith('Lua 5.4');
const inEditor = () => {
    const folder = join(homedir(), '.vscode', 'extensions');
    if (!existsSync(folder)) return;
    return readdirSync(folder).filter(f => f.startsWith('sumneko.lua-')).sort().reverse()
        .flatMap(f => ['lua-language-server.exe', 'lua-language-server'].map(e => join(folder, f, 'server', 'bin', e)))
        .find(existsSync);
};
const lua = process.env.LUA || ['lua5.4', 'lua'].find(works) || inEditor();
if (!lua) { console.error('Lua 5.4 was not found. Install it, or set LUA to its path.'); process.exit(1); }

const parts = [
    ...['RA1', 'RA2', 'RA3', 'RA4', 'RH1', 'RH2', 'RH3', 'RH4'].map(p => ['reputation', p]),
    ['events', 'events'], ['level60', 'Alliance'], ['level60', 'Horde'],
    ['leveling', 'start'], ...['class1', 'class2', 'class3'].map(p => ['leveling', p]),
    ...Array.from({ length: 25 }, (_, i) => ['leveling', String(i)]),
];
const wanted = process.argv.slice(2).filter(a => !a.startsWith('--share='));
const [, share, of] = (process.argv.find(a => a.startsWith('--share=')) ?? '--share=1/1').match(/=([1-9])\/([1-9])$/) ?? [];
if (!share || share > of) { console.error('Write the share as --share=1/4'); process.exit(1); }
const unknown = wanted.filter(w => !parts.some(p => p.includes(w)));
if (unknown.length) { console.error(`No such test: ${unknown.join(', ')}`); process.exit(1); }
const queue = parts.filter(p => !wanted.length || p.some(x => wanted.includes(x))).filter((_, i) => i % of === share - 1);
const total = queue.length;

const run = ([file, part]) => new Promise(done => {
    const began = Date.now();
    let text = '';
    const lost = e => { text += `\n${e.message}`; };
    const child = spawn(lua, [join(tests, `${file}.lua`), root, tests, part], { timeout: 300_000 });
    child.stdout.on('data', d => { text += d; });
    child.stderr.on('data', d => { text += d; });
    child.on('error', lost);
    child.on('close', code => {
        // The last line must say how many checks ran: a test that stops halfway has not passed.
        const checks = Number(text.trimEnd().match(/(\d+) checks, 0 failures$/)?.[1] ?? 0);
        const ok = code === 0 && checks > 0 && !/^FAIL/m.test(text);
        console.log(`${ok ? 'ok  ' : 'FAIL'} ${file} ${part}: ${checks || 'no'} checks, ${((Date.now() - began) / 1000).toFixed(1)} s`);
        if (!ok) console.log((text.match(/^(FAIL|.*(lua:|error)).*$/gm) ?? text.trimEnd().split('\n').slice(-8)).slice(0, 25).join('\n'));
        done([ok, checks]);
    });
});
const results = [];
await Promise.all(Array.from({ length: Math.min(8, availableParallelism()) }, async () => {
    while (queue.length) results.push(await run(queue.shift()));
}));
const failed = results.filter(r => !r[0]).length;
console.log(failed ? `${failed} of ${total} test parts failed.` : `All ${total} test parts passed, ${results.reduce((n, r) => n + r[1], 0)} checks.`);
process.exit(failed ? 1 : 0);
