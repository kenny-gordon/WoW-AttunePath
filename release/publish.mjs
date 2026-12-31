// Builds the zip for a release and sends it to CurseForge. Used by .github/workflows/release.yml.
//   node release/publish.mjs build v1.0.0-beta3    checks the tag, then writes the zip and its changelog to dist/
//   node release/publish.mjs upload v1.0.0-beta3   sends them; needs CF_API_TOKEN and CF_PROJECT_ID
import { execFileSync } from 'node:child_process';
import { appendFileSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';

const [command, tag] = process.argv.slice(2);
const stop = text => { console.error(`::error::${text}`); process.exit(1); };
if (!['build', 'upload'].includes(command) || !/^v\d+\.\d+\.\d+(-(alpha|beta)\d*)?$/.test(tag ?? '')) {
    stop('Usage: publish.mjs build|upload v1.2.3, v1.2.3-beta1 or v1.2.3-alpha1');
}
const version = tag.slice(1);
const type = version.match(/alpha|beta/)?.[0] ?? 'release';
const name = `AttunePath-${version}.zip`;

if (command === 'build') {
    const folders = readdirSync('.').filter(f => /^AttunePath(_\w+)?$/.test(f));
    for (const folder of folders) {
        const found = readFileSync(`${folder}/${folder}.toc`, 'utf8').match(/^## Version: *(.+?)\s*$/m)?.[1];
        if (found !== version) stop(`${folder}.toc says version ${found}, but the release is ${version}.`);
    }
    const log = readFileSync('AttunePath/CHANGELOG.md', 'utf8').replace(/\r\n/g, '\n');
    const part = log.split(/^## /m).find(p => p.split('\n')[0].trim() === version);
    const changes = part?.slice(part.indexOf('\n')).trim();
    if (!changes) stop(`AttunePath/CHANGELOG.md has no part called "${version}".`);
    mkdirSync('dist', { recursive: true });
    execFileSync('git', ['archive', '--format=zip', '-o', `dist/${name}`, 'HEAD', ...folders]);
    writeFileSync('dist/changelog.md', changes + '\n');
    console.log(`Built dist/${name} from ${folders.length} folders, as ${type}.`);
} else {
    const { CF_API_TOKEN: token, CF_PROJECT_ID: project, CF_URL: url = 'https://wow.curseforge.com' } = process.env;
    if (!token || !/^\d+$/.test(project ?? '')) stop('CF_API_TOKEN or CF_PROJECT_ID (a number) is missing.');
    const ask = async (path, options = {}) => {
        const answer = await fetch(url + path, { ...options, headers: { 'X-Api-Token': token } });
        const text = await answer.text();
        if (!answer.ok) stop(`CurseForge answered ${answer.status} to ${path}: ${text.slice(0, 500)}`);
        return JSON.parse(text);
    };
    // 16001 in the toc is game version 1.60.1.
    const number = Number(readFileSync('AttunePath/AttunePath.toc', 'utf8').match(/^## Interface: *(\d+)/m)[1]);
    const game = [Math.floor(number / 10000), Math.floor(number / 100) % 100, number % 100].join('.');
    const ids = (await ask('/api/game/versions')).filter(v => v.name === game).map(v => v.id);
    if (ids.length !== 1) stop(`Expected one CurseForge game version called ${game}, found ${ids.length}. Nothing was uploaded.`);
    const form = new FormData();
    form.append('metadata', JSON.stringify({
        displayName: `AttunePath ${version}`,
        changelog: readFileSync('dist/changelog.md', 'utf8'),
        changelogType: 'markdown',
        gameVersions: ids,
        releaseType: type,
    }));
    form.append('file', new Blob([readFileSync(`dist/${name}`)], { type: 'application/zip' }), name);
    const { id } = await ask(`/api/projects/${project}/upload-file`, { method: 'POST', body: form });
    if (!id) stop('CurseForge gave no file number. Look at your project there before trying again.');
    console.log(`Sent ${name} to CurseForge as ${type}, file ${id}.`);
    if (process.env.GITHUB_OUTPUT) appendFileSync(process.env.GITHUB_OUTPUT, `file=${id}\n`);
}
