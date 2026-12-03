#!/usr/bin/env node
// Google Play Developer API helper for the SahajPath Android app. No npm dependencies (Node 18+).
//
// Credentials: a Play service account JSON kept OUTSIDE the repo. Pass --key <path> or set
// PLAY_SERVICE_ACCOUNT_JSON. Never commit the key or paste its contents anywhere.
//
//   node tool/play/play.mjs check
//   node tool/play/play.mjs listing                       # store listing text + images from tool/play/listing/
//   node tool/play/play.mjs upload --aab build/app/outputs/bundle/release/app-release.aab \
//        [--track internal] [--status completed|draft] [--notes "What's new"]
//   node tool/play/play.mjs datasafety --csv tool/play/data-safety.csv
//
// See docs/play-store-release.md for the full release checklist.

import { createSign } from 'node:crypto';
import { readFileSync, existsSync, readdirSync } from 'node:fs';
import { join, dirname, extname } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const API = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications';
const UPLOAD = 'https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications';

const args = parseArgs(process.argv.slice(2));
const cmd = args._[0];
const pkg = args.package ?? 'com.sahajpathai.app';
const keyPath = args.key ?? process.env.PLAY_SERVICE_ACCOUNT_JSON;

function parseArgs(argv) {
  const out = { _: [] };
  for (let i = 0; i < argv.length; i++) {
    if (argv[i].startsWith('--')) out[argv[i].slice(2)] = argv[i + 1]?.startsWith('--') ? true : argv[++i] ?? true;
    else out._.push(argv[i]);
  }
  return out;
}

function fail(msg) {
  console.error(`\n✗ ${msg}`);
  process.exit(1);
}

async function accessToken() {
  if (!keyPath) fail('No service account key. Pass --key <path> or set PLAY_SERVICE_ACCOUNT_JSON.');
  const sa = JSON.parse(readFileSync(keyPath, 'utf8'));
  const now = Math.floor(Date.now() / 1000);
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const unsigned = `${b64({ alg: 'RS256', typ: 'JWT' })}.${b64({
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/androidpublisher',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  })}`;
  const sig = createSign('RSA-SHA256').update(unsigned).sign(sa.private_key).toString('base64url');
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${unsigned}.${sig}` }),
  });
  const body = await res.json();
  if (!res.ok) fail(`Token request failed: ${body.error_description ?? body.error}`);
  return { token: body.access_token, email: sa.client_email };
}

let auth;
async function call(method, url, { json, data, contentType } = {}) {
  auth ??= await accessToken();
  const headers = { authorization: `Bearer ${auth.token}` };
  let body;
  if (json !== undefined) { headers['content-type'] = 'application/json'; body = JSON.stringify(json); }
  if (data !== undefined) { headers['content-type'] = contentType ?? 'application/octet-stream'; body = data; }
  const res = await fetch(url, { method, headers, body });
  const text = await res.text();
  const parsed = text ? JSON.parse(text) : {};
  if (!res.ok) {
    const err = new Error(parsed.error?.message ?? `${res.status} ${res.statusText}`);
    err.status = res.status;
    throw err;
  }
  return parsed;
}

async function withEdit(fn) {
  const edit = await call('POST', `${API}/${pkg}/edits`, { json: {} });
  const base = `${API}/${pkg}/edits/${edit.id}`;
  const up = `${UPLOAD}/${pkg}/edits/${edit.id}`;
  try {
    await fn({ base, up });
    if (args['dry-run']) {
      await call('DELETE', base);
      console.log('Dry run: edit validated and discarded.');
    } else {
      await call('POST', `${base}:commit`);
      console.log('✓ Committed.');
    }
  } catch (e) {
    await call('DELETE', base).catch(() => {});
    throw e;
  }
}

async function check() {
  auth = await accessToken();
  console.log(`Service account: ${auth.email}`);
  console.log(`Package:         ${pkg}`);
  try {
    const edit = await call('POST', `${API}/${pkg}/edits`, { json: {} });
    const base = `${API}/${pkg}/edits/${edit.id}`;
    const tracks = await call('GET', `${base}/tracks`);
    const details = await call('GET', `${base}/details`);
    await call('DELETE', base);
    console.log('✓ API access works.');
    console.log(`  Default language: ${details.defaultLanguage ?? '-'}  Contact email: ${details.contactEmail ?? '-'}`);
    for (const t of tracks.tracks ?? []) {
      const r = (t.releases ?? []).map((x) => `${x.name ?? '?'} [${x.status}] vc=${(x.versionCodes ?? []).join(',')}`);
      console.log(`  Track ${t.track}: ${r.join(' | ') || '(empty)'}`);
    }
  } catch (e) {
    if (e.status === 404) {
      fail(`Package ${pkg} not found for this account. Either the app is not created in Play Console yet, ` +
        'or no build has been uploaded to it (the API cannot see a brand-new app until the first AAB is uploaded in the Console).');
    }
    if (e.status === 401 || e.status === 403) {
      fail(`Access denied: ${e.message}\nInvite ${auth.email} in Play Console → Users and permissions, ` +
        'with access to this app (release + store listing permissions), and make sure the ' +
        '"Google Play Android Developer API" is enabled in its Google Cloud project.');
    }
    throw e;
  }
}

const IMAGE_TYPES = ['icon', 'featureGraphic', 'phoneScreenshots', 'sevenInchScreenshots', 'tenInchScreenshots'];
const MIME = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg' };

async function listing() {
  const dir = args.dir ?? join(HERE, 'listing');
  const details = existsSync(join(dir, 'details.json')) ? JSON.parse(readFileSync(join(dir, 'details.json'), 'utf8')) : null;
  const langs = readdirSync(dir, { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name);
  const read = (lang, f) => { const p = join(dir, lang, f); return existsSync(p) ? readFileSync(p, 'utf8').trim() : undefined; };
  await withEdit(async ({ base, up }) => {
    if (details) {
      await call('PATCH', `${base}/details`, { json: details });
      console.log(`Details: ${JSON.stringify(details)}`);
    }
    for (const lang of langs) {
      const title = read(lang, 'title.txt');
      if (!title) continue;
      const shortDescription = read(lang, 'short_description.txt');
      const fullDescription = read(lang, 'full_description.txt');
      if (title.length > 30) fail(`${lang}: title is ${title.length} chars (max 30)`);
      if (shortDescription?.length > 80) fail(`${lang}: short description is ${shortDescription.length} chars (max 80)`);
      if (fullDescription?.length > 4000) fail(`${lang}: full description is ${fullDescription.length} chars (max 4000)`);
      await call('PUT', `${base}/listings/${lang}`, { json: { language: lang, title, shortDescription, fullDescription } });
      console.log(`Listing ${lang}: "${title}"`);
      for (const type of IMAGE_TYPES) {
        const imgDir = join(dir, lang, 'images', type);
        const single = ['icon', 'featureGraphic'].includes(type)
          && existsSync(join(dir, lang, 'images')) ? readdirSync(join(dir, lang, 'images')).find((f) => f.startsWith(`${type}.`)) : null;
        const files = single ? [join(dir, lang, 'images', single)]
          : existsSync(imgDir) ? readdirSync(imgDir).filter((f) => MIME[extname(f).toLowerCase()]).sort().map((f) => join(imgDir, f)) : [];
        if (!files.length) continue;
        await call('DELETE', `${base}/listings/${lang}/${type}`).catch(() => {});
        for (const f of files) {
          await call('POST', `${up}/listings/${lang}/${type}?uploadType=media`, { data: readFileSync(f), contentType: MIME[extname(f).toLowerCase()] });
        }
        console.log(`  ${type}: ${files.length} image(s)`);
      }
    }
  });
}

async function upload() {
  const aab = args.aab ?? 'build/app/outputs/bundle/release/app-release.aab';
  if (!existsSync(aab)) fail(`AAB not found: ${aab}. Build it first (see docs/play-store-release.md).`);
  const track = args.track ?? 'internal';
  let status = args.status ?? 'completed';
  await withEdit(async ({ base, up }) => {
    console.log(`Uploading ${aab} …`);
    const bundle = await call('POST', `${up}/bundles?uploadType=media`, { data: readFileSync(aab) });
    console.log(`  versionCode ${bundle.versionCode} (sha256 ${bundle.sha256?.slice(0, 12)}…)`);
    const release = (s) => ({
      track,
      releases: [{
        name: args.name ?? String(bundle.versionCode),
        versionCodes: [String(bundle.versionCode)],
        status: s,
        ...(args.notes ? { releaseNotes: [{ language: args.lang ?? 'en-IN', text: String(args.notes) }] } : {}),
      }],
    });
    try {
      await call('PUT', `${base}/tracks/${track}`, { json: release(status) });
    } catch (e) {
      // A Play app that has never been published only accepts draft releases.
      if (status !== 'draft' && /draft app/i.test(e.message)) {
        console.log('  App is still a draft in Play Console → creating the release as DRAFT.');
        console.log('  Roll it out from Play Console → Testing → Internal testing once App content is complete.');
        status = 'draft';
        await call('PUT', `${base}/tracks/${track}`, { json: release(status) });
      } else throw e;
    }
    console.log(`  Track ${track}: release ${bundle.versionCode} [${status}]`);
  });
}

async function datasafety() {
  const csv = args.csv ?? join(HERE, 'data-safety.csv');
  if (!existsSync(csv)) fail(`CSV not found: ${csv}`);
  await call('POST', `${API}/${pkg}/dataSafety`, { json: { safetyLabels: readFileSync(csv, 'utf8') } });
  console.log('✓ Data safety form updated.');
}

const commands = { check, listing, upload, datasafety };
if (!commands[cmd]) {
  console.log('Usage: node tool/play/play.mjs <check|listing|upload|datasafety> [--key path] [--package id] [--dry-run]');
  process.exit(cmd ? 1 : 0);
}
commands[cmd]().catch((e) => fail(e.message));
