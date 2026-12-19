// Tests for launcher/fuzzy.js. The file is a QML ".pragma library" script, so we
// evaluate it in a fresh VM context instead of importing it as a module.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';

const src = readFileSync(new URL('../launcher/fuzzy.js', import.meta.url), 'utf8')
  .replace(/^\.pragma library\s*$/m, '');
const ctx = vm.createContext({});
vm.runInContext(src, ctx);
const { score, rank } = ctx;

const apps = [
  { name: 'Dateien', keywords: ['files', 'explorer', 'ordner'] },
  { name: 'Firefox', keywords: ['browser', 'web', 'internet'] },
  { name: 'LibreOffice Writer', keywords: ['word', 'text'] },
  { name: 'LibreOffice Calc', keywords: ['excel', 'tabelle'] },
  { name: 'Terminal', keywords: ['shell', 'konsole'] },
  { name: 'Einstellungen', keywords: ['settings'] },
];

test('no match returns -1', () => {
  assert.equal(score('xyz', 'Firefox'), -1);
});

test('prefix beats word start beats subsequence', () => {
  const prefix = score('wri', 'Writer');
  const word = score('wri', 'LibreOffice Writer');
  const sub = score('wri', 'Twitter Rider');
  assert.ok(prefix > word, `prefix ${prefix} > word ${word}`);
  assert.ok(word > sub, `word ${word} > sub ${sub}`);
  assert.ok(sub >= 0);
});

test('"fir" ranks Firefox first', () => {
  assert.equal(rank('fir', apps)[0].name, 'Firefox');
});

test('multi-token query "lo w" finds LibreOffice Writer first', () => {
  assert.equal(rank('lo w', apps)[0].name, 'LibreOffice Writer');
});

test('keywords match: "excel" finds Calc', () => {
  assert.equal(rank('excel', apps)[0].name, 'LibreOffice Calc');
});

test('case and umlaut insensitive', () => {
  assert.ok(score('DAT', 'Dateien') > 0);
  assert.ok(score('uber', 'Über Revival') > 0);
  assert.ok(score('über', 'Uber Revival') > 0);
});

test('empty query returns entries unchanged (pinned order), limited', () => {
  const r = rank('', apps, 3);
  assert.deepEqual(r.map(a => a.name), ['Dateien', 'Firefox', 'LibreOffice Writer']);
});

test('rank caps results at 8 by default and drops non-matches', () => {
  const many = Array.from({ length: 20 }, (_, i) => ({ name: 'App ' + i }));
  assert.equal(rank('app', many).length, 8);
  assert.equal(rank('zzz', many).length, 0);
});
