import hashlib
import io
import json
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import asset_downloader as downloader


def geometry(path):
    payload = path.read_bytes()
    length = int.from_bytes(payload[12:16], 'little')
    gltf = json.loads(payload[20:20+length])
    triangles = 0
    proxies = 0
    for node in gltf['nodes']:
        if node['name'].endswith('-colonly'):
            proxies += 1
            continue
        for primitive in gltf['meshes'][node['mesh']]['primitives']:
            assert {'NORMAL', 'TEXCOORD_0'} <= primitive['attributes'].keys()
            triangles += gltf['accessors'][primitive['indices']]['count'] // 3
    return triangles, proxies


class AssetsTest(unittest.TestCase):
    def test_kit_lods_reduce_triangles(self):
        items = sorted((ROOT / 'assets/models').glob('*/*_lod0.glb'))
        self.assertEqual(len(items), 8)
        for high in items:
            with self.subTest(asset=high.name):
                lods = [geometry(high.with_name(high.name.replace('_lod0', f'_lod{i}'))) for i in range(3)]
                self.assertGreater(lods[0][0], lods[1][0])
                self.assertGreater(lods[1][0], lods[2][0])
                self.assertEqual([level[1] for level in lods], [1, 0, 0])

    def test_downloader_writes_only_verified_assets_with_attribution(self):
        blob = b'\x89PNG\r\n\x1a\nfixture'
        digest = hashlib.sha256(blob).hexdigest()
        with tempfile.TemporaryDirectory() as folder:
            args = ['asset_downloader.py', 'https://example.org/art.png', 'sample', '--out', folder,
                    '--kind', 'png', '--license', 'CC-BY-4.0', '--author', 'Artist',
                    '--source-page', 'https://example.org/art', '--sha256']
            with patch('urllib.request.OpenerDirector.open', side_effect=lambda *a, **kw: io.BytesIO(blob)):
                with patch.object(sys, 'argv', args + ['0'*64]), patch.object(sys, 'stderr', io.StringIO()):
                    with self.assertRaises(SystemExit):
                        downloader.main()
                self.assertFalse((Path(folder) / 'sample').exists())
                with patch.object(sys, 'argv', args + [digest]), patch.object(sys, 'stdout', io.StringIO()):
                    downloader.main()
                self.assertEqual((Path(folder) / 'sample/sample.png').read_bytes(), blob)
                data = json.loads((Path(folder) / 'sample/attribution.json').read_text())
                self.assertEqual((data['author'], data['license'], data['source_sha256']), ('Artist', 'CC-BY-4.0', digest))

    def test_external_glb_is_rejected(self):
        chunk = b'{"buffers": [{"uri": "external.bin"}]}'
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / 'model.glb'
            path.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 20+len(chunk), len(chunk), b'JSON') + chunk)
            with self.assertRaises(ValueError):
                downloader.check_header(path, 'glb')


if __name__ == '__main__':
    unittest.main()
