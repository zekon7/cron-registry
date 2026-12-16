#!/usr/bin/env python3
'''Static smoke checks for the registry contract source.'''

from pathlib import Path
import sys

REQUIRED_FRAGMENTS = (
    'function put(bytes32 key, string calldata value)',
    'function putMany(bytes32 key, string[] calldata values)',
    'function get(bytes32 key, uint64 version)',
    'function latest(bytes32 key)',
    'function versionCount(bytes32 key)',
    'function hasKey(bytes32 key)',
    'function pause()',
    'function unpause()',
    'function transferOwnership(address newOwner)',
    'error UnknownVersion(bytes32 key, uint64 version)',
    'event ValueStored(',
)

def main() -> int:
    root = Path(__file__).resolve().parents[1]
    source = (root / 'VersionedRegistry.sol').read_text(encoding='utf-8')
    missing = [fragment for fragment in REQUIRED_FRAGMENTS if fragment not in source]
    if missing:
        for fragment in missing:
            print(f'missing fragment: {fragment}', file=sys.stderr)
        return 1
    print('contract fragments present')
    return 0

if __name__ == '__main__':
    raise SystemExit(main())
