#!/usr/bin/env python3
"""Fetch a pinned CC0 or CC-BY asset from an explicit HTTPS download URL."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, build_opener


def https(url):
    info = urlsplit(url)
    if info.scheme != 'https' or not info.hostname or info.username or info.password:
        raise ValueError('Use a direct HTTPS URL without credentials.')
    return url


class HttpsOnly(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return super().redirect_request(req, fp, code, msg, headers, https(newurl))


def fetch(url, path, expected):
    digest = hashlib.sha256()
    size = 0
    with build_opener(HttpsOnly()).open(https(url), timeout=30) as response, path.open('wb') as out:
        while chunk := response.read(128 * 1024):
            size += len(chunk)
            if size > 64 * 1024 * 1024:
                raise ValueError('Asset exceeds 64 MiB.')
            digest.update(chunk)
            out.write(chunk)
    if not size or digest.hexdigest() != expected:
        raise ValueError('Source SHA-256 does not match.')


def check_header(path, kind):
    with path.open('rb') as stream:
        header = stream.read(12)
    valid = {'glb': header.startswith(b'glTF\x02\x00\x00\x00') and len(header) == 12
                    and int.from_bytes(header[8:12], 'little') == path.stat().st_size,
             'png': header.startswith(b'\x89PNG\r\n\x1a\n'), 'jpg': header.startswith(b'\xff\xd8\xff'),
             'webp': header.startswith(b'RIFF') and header[8:12] == b'WEBP'}[kind]
    if not valid:
        raise ValueError(f'Invalid {kind.upper()} header.')
    if kind == 'glb':
        with path.open('rb') as stream:
            stream.seek(12)
            length = int.from_bytes(stream.read(4), 'little')
            if stream.read(4) != b'JSON' or length > path.stat().st_size - 20:
                raise ValueError('Invalid GLB JSON chunk.')
            gltf = json.loads(stream.read(length))
        if not isinstance(gltf, dict) or any(
            not isinstance(item, dict) or 'uri' in item
            for field in ('buffers', 'images') for item in (gltf.get(field) or [])
        ):
            raise ValueError('Use a self-contained GLB with embedded buffers and images.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('url')
    parser.add_argument('name')
    parser.add_argument('--kind', choices=('glb', 'obj', 'png', 'jpg', 'webp'), required=True)
    parser.add_argument('--license', choices=('CC0-1.0', 'CC-BY-4.0'), required=True)
    parser.add_argument('--author', required=True)
    parser.add_argument('--source-page', required=True)
    parser.add_argument('--sha256', required=True)
    parser.add_argument('--blender', default='blender')
    parser.add_argument('--out', type=Path, default=Path('assets/external'))
    args = parser.parse_args()
    try:
        if not re.fullmatch(r'[a-z0-9][a-z0-9_-]{0,63}', args.name) or not args.author.strip():
            raise ValueError('Use a safe ASCII asset name and a non-empty author.')
        if not re.fullmatch(r'[a-f0-9]{64}', args.sha256):
            raise ValueError('Provide a lowercase SHA-256.')
        https(args.source_page)
        args.out.mkdir(parents=True, exist_ok=True)
        target = args.out / args.name
        kind = 'glb' if args.kind == 'obj' else args.kind
        with tempfile.TemporaryDirectory(dir=args.out) as scratch:
            folder = Path(scratch)
            source = folder / f'source.{args.kind}'
            result = folder / f'{args.name}.{kind}'
            fetch(args.url, source, args.sha256)
            if args.kind == 'obj':
                with source.open(encoding='utf-8') as stream:
                    if any(line.split()[:1] in (['mtllib'], ['call'], ['csh']) for line in stream):
                        raise ValueError('Only geometry-only OBJ is supported.')
                script = Path(__file__).with_name('blender_gen') / 'convert_obj.py'
                subprocess.run([args.blender, '-b', '-t', '2', '--python-exit-code', '1',
                                '--python', str(script), '--', str(source), str(result)], check=True,
                               stdout=subprocess.DEVNULL)
            else:
                source.rename(result)
            check_header(result, kind)
            metadata = dict(file=result.name, author=args.author, license=args.license, source=args.source_page,
                            download=args.url, source_sha256=args.sha256,
                            modifications='Converted OBJ to GLB' if args.kind == 'obj' else 'None')
            target.mkdir()
            try:
                (target / 'attribution.json').write_text(json.dumps(metadata, indent=2) + '\n', encoding='utf-8')
                result.rename(target / result.name)
            except OSError:
                (target / 'attribution.json').unlink(missing_ok=True)
                target.rmdir()
                raise
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f'Asset download failed: {exc}\n')
    print(target / result.name)


if __name__ == '__main__':
    main()
