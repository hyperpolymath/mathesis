// SPDX-License-Identifier: MPL-2.0
// SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
//
// The pinned canon reader in a copy of the standards layout whose checker-image
// list (PROOF-POLICY §8.2) is the test's. The reader reads only the list beside
// it: no option or variable selects another, so a test that needs illustrative
// images on the list grades from such a copy, as deed_lint.js says. The copy is
// made from MATHESIS_STANDARDS after loadReader has checked the pinned digests,
// and its list holds the pinned list's entries plus the test's.

import {mkdtempSync, mkdirSync, copyFileSync, readFileSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {pathToFileURL} from 'node:url';
import {loadReader, READER, CHECKER_IMAGES} from '../../scripts/registry/claims-registry.mjs';

// `images` are [prover, image, checker] triples.
export async function readerWithList(images) {
  await loadReader();
  const std = process.env.MATHESIS_STANDARDS;
  const pinned = JSON.parse(readFileSync(path.join(std, CHECKER_IMAGES.path), 'utf8'));
  const list = {...pinned, images: [...pinned.images,
    ...images.map(([prover, image, checker]) => ({checker, evidence: 'test fixture', image, prover}))]};
  const dir = mkdtempSync(path.join(tmpdir(), 'mathesis-list-'));
  for (const rel of [READER.path, CHECKER_IMAGES.path]) mkdirSync(path.dirname(path.join(dir, rel)), {recursive: true});
  copyFileSync(path.join(std, READER.path), path.join(dir, READER.path));
  writeFileSync(path.join(dir, CHECKER_IMAGES.path), JSON.stringify(list) + '\n');
  const {readProofReceipt} = await import(pathToFileURL(path.join(dir, READER.path)).href);
  return readProofReceipt;
}
