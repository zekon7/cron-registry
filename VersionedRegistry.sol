// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract VersionedRegistry {
    struct Version {
        string value;
        uint64 storedAt;
    }

    mapping(bytes32 => uint64) private _latest;
    mapping(bytes32 => mapping(uint64 => Version)) private _versions;

    event ValueStored(bytes32 indexed key, uint64 indexed version, address indexed writer);
    error EmptyValue();

    function put(bytes32 key, string calldata value) external returns (uint64 version) {
        if (bytes(value).length == 0) revert EmptyValue();
        version = _latest[key] + 1;
        _latest[key] = version;
        _versions[key][version] = Version({value: value, storedAt: uint64(block.timestamp)});
        emit ValueStored(key, version, msg.sender);
    }

    function get(bytes32 key, uint64 version) external view returns (string memory) {
        return _versions[key][version].value;
    }

    function versionCount(bytes32 key) external view returns (uint64) {
        return _latest[key];
    }
}
