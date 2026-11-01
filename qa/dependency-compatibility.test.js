import {test} from 'node:test';
import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
import {mkdtemp, mkdir, writeFile, readFile, access, rm} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import path from 'node:path';

const runtime = fileURLToPath(new URL('./.runtime/', import.meta.url));
for (const directory of ['billing-service', 'price-sync', 'qa']) {
  test(`${directory}: patched glob preserves rimraf async, sync and literal cleanup behavior`, async () => {
    assert.ok(Number(process.versions.node.split('.')[0]) >= 22);
    const require = createRequire(new URL(`../${directory}/package.json`, import.meta.url));
    const {rimraf, rimrafSync} = require('rimraf');
    await mkdir(runtime, {recursive: true});
    const fixture = await mkdtemp(path.join(runtime, 'dependency-compat-'));
    // Every recursive operation is confined to this generated disposable dir.
    const relative = path.relative(runtime, fixture);
    assert.ok(relative.startsWith('dependency-compat-') && !relative.includes(path.sep));
    try {
      await mkdir(path.join(fixture, 'nested'));
      for (const name of ['a.tmp', 'b.tmp', 'keep.txt', '[literal].txt', 'nested/c.tmp']) {
        await writeFile(path.join(fixture, name), name);
      }
      const options = {glob: {cwd: fixture, absolute: true}};
      assert.equal(await rimraf('*.tmp', options), true);
      await assert.rejects(access(path.join(fixture, 'a.tmp')));
      await assert.rejects(access(path.join(fixture, 'b.tmp')));
      assert.equal(await readFile(path.join(fixture, 'keep.txt'), 'utf8'), 'keep.txt');
      await access(path.join(fixture, 'nested/c.tmp'));
      assert.equal(rimrafSync('nested/*.tmp', options), true);
      await assert.rejects(access(path.join(fixture, 'nested/c.tmp')));
      assert.equal(await rimraf(path.join(fixture, '[literal].txt')), true);
      await assert.rejects(access(path.join(fixture, '[literal].txt')));
      await access(path.join(fixture, 'keep.txt'));
    } finally {
      // fixture was resolved and checked above; no caller-controlled paths.
      await rm(fixture, {recursive: true, force: true});
    }
  });
}
